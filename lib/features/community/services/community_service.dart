import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/community/models/community.dart';
import 'package:natal_iq/features/community/models/community_comment.dart';
import 'package:natal_iq/features/community/models/community_post.dart';
import 'package:natal_iq/features/community/services/cloudinary_service.dart';

/// Firestore-backed communities (join/leave, create), posts, 2-level comment
/// threads, and likes. Mirrors [AuthService]'s `users/{uid}` convention:
/// top-level collections, doc-per-entity, plain toJson/fromDoc models.
class CommunityService {
  CommunityService._();

  static FirebaseFirestore? _firestoreOverride;
  static FirebaseFirestore get _firestore => _firestoreOverride ?? FirebaseFirestore.instance;

  @visibleForTesting
  static void debugOverrideFirestore(FirebaseFirestore firestore) {
    _firestoreOverride = firestore;
  }

  static CollectionReference<Map<String, dynamic>> get _communities => _firestore.collection('communities');
  static CollectionReference<Map<String, dynamic>> get _posts => _firestore.collection('posts');

  // ---- Communities ----------------------------------------------------

  /// Creates the default "General" community the first time it's needed, so
  /// posts made before multi-community support (or without picking one)
  /// always have somewhere to live. Safe to call repeatedly.
  ///
  /// The General community is owned by the app, not by whoever happens to
  /// open Community first, so its creator is [kSystemCreatorUid].
  static Future<void> ensureGeneralCommunityExists() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    final ref = _communities.doc(kGeneralCommunityId);
    final doc = await ref.get();
    if (doc.exists) return;
    await ref.set({
      'name': 'General',
      'description': 'Open discussion for everyone — the original Natal IQ community.',
      'creatorUid': kSystemCreatorUid,
      'creatorName': 'Natal IQ',
      'memberCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// True when the signed-in user created [community] (and may manage its
  /// image). The app-owned General community never has a user creator, even
  /// if a legacy doc recorded the first visitor as its creator.
  static bool isCreator(Community community) {
    final uid = AuthService.instance.uid;
    if (uid == null || uid.isEmpty) return false;
    if (community.id == kGeneralCommunityId || community.creatorUid == kSystemCreatorUid) return false;
    return community.creatorUid == uid;
  }

  static Stream<List<Community>> watchCommunities() {
    return _communities
        .orderBy('memberCount', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Community.fromDoc).toList());
  }

  static Stream<Community?> watchCommunity(String communityId) {
    return _communities.doc(communityId).snapshots().map((d) => d.exists ? Community.fromDoc(d) : null);
  }

  static Future<String> createCommunity({required String name, required String description, Uint8List? image}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to create a community.');
    final community = Community(
      id: '',
      name: name.trim(),
      description: description.trim(),
      creatorUid: uid,
      creatorName: AuthService.instance.displayName,
      memberCount: 1,
      createdAt: DateTime.now(),
      imageUrl: image == null ? null : await CloudinaryService.uploadImage(image),
    );
    final doc = _communities.doc();
    final batch = _firestore.batch();
    batch.set(doc, community.toJson());
    batch.set(doc.collection('members').doc(uid), {'joinedAt': FieldValue.serverTimestamp()});
    await batch.commit();
    return doc.id;
  }

  /// Uploads [image] to Cloudinary and stores its URL on the community, or
  /// with null removes it. Only the creator sees this option in the UI.
  static Future<void> setCommunityImage(String communityId, Uint8List? image) async {
    final imageUrl = image == null ? null : await CloudinaryService.uploadImage(image);
    await _communities.doc(communityId).update({'imageUrl': imageUrl ?? FieldValue.delete()});
  }

  static Stream<bool> watchIsMember(String communityId) {
    final uid = AuthService.instance.uid;
    if (uid == null) return Stream.value(false);
    return _communities.doc(communityId).collection('members').doc(uid).snapshots().map((d) => d.exists);
  }

  /// Toggles the current user's membership in [communityId], keeping
  /// `memberCount` in sync. Returns the new membership state.
  static Future<bool> toggleMembership(String communityId) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to join a community.');
    final communityRef = _communities.doc(communityId);
    final memberRef = communityRef.collection('members').doc(uid);

    return _firestore.runTransaction<bool>((tx) async {
      final memberSnap = await tx.get(memberRef);
      if (memberSnap.exists) {
        tx.delete(memberRef);
        tx.update(communityRef, {'memberCount': FieldValue.increment(-1)});
        return false;
      } else {
        tx.set(memberRef, {'joinedAt': FieldValue.serverTimestamp()});
        tx.update(communityRef, {'memberCount': FieldValue.increment(1)});
        return true;
      }
    });
  }

  /// Leaves [communityId] if currently a member; a no-op otherwise.
  static Future<void> leaveCommunity(String communityId) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to leave a community.');
    final communityRef = _communities.doc(communityId);
    final memberRef = communityRef.collection('members').doc(uid);
    await _firestore.runTransaction<void>((tx) async {
      final memberSnap = await tx.get(memberRef);
      if (!memberSnap.exists) return;
      tx.delete(memberRef);
      tx.update(communityRef, {'memberCount': FieldValue.increment(-1)});
    });
  }

  // ---- Posts ------------------------------------------------------------

  /// The post, or null when it no longer exists or its author is blocked.
  static Stream<CommunityPost?> watchPost(String postId) {
    return _combineWithBlocked(
      _posts.doc(postId).snapshots().map((d) => d.exists ? CommunityPost.fromDoc(d) : null),
      (post, blocked) => post == null || blocked.contains(post.authorUid) ? null : post,
    );
  }

  /// All posts, optionally scoped to one community. Scoped queries need a
  /// Firestore composite index on (communityId asc, createdAt desc) — the
  /// first run will log a console link to create it.
  static Stream<List<CommunityPost>> watchPosts({String? communityId, int limit = 30}) {
    Query<Map<String, dynamic>> query = _posts;
    if (communityId != null) {
      query = query.where('communityId', isEqualTo: communityId);
    }
    final posts = query
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(CommunityPost.fromDoc).toList());
    return _combineWithBlocked(
      posts,
      (list, blocked) => blocked.isEmpty ? list : list.where((p) => !blocked.contains(p.authorUid)).toList(),
    );
  }

  static Future<String> createPost({required String communityId, required String body}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to post.');
    final onboarding = AuthService.instance.onboarding;
    final post = CommunityPost(
      id: '',
      communityId: communityId,
      authorUid: uid,
      authorName: AuthService.instance.displayName,
      body: body.trim(),
      week: onboarding?.currentWeek,
      createdAt: DateTime.now(),
      likeCount: 0,
      commentCount: 0,
    );
    final doc = await _posts.add(post.toJson());
    return doc.id;
  }

  /// Comments on [postId], oldest first, minus those by blocked members.
  static Stream<List<CommunityComment>> watchComments(String postId) {
    final comments = _posts
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map((d) => CommunityComment.fromDoc(d, postId)).toList());
    return _combineWithBlocked(
      comments,
      (list, blocked) => blocked.isEmpty ? list : list.where((c) => !blocked.contains(c.authorUid)).toList(),
    );
  }

  static Future<void> addComment({required String postId, required String body, String? parentCommentId}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to comment.');
    final comment = CommunityComment(
      id: '',
      postId: postId,
      authorUid: uid,
      authorName: AuthService.instance.displayName,
      body: body.trim(),
      createdAt: DateTime.now(),
      parentCommentId: parentCommentId,
    );
    final postRef = _posts.doc(postId);
    final batch = _firestore.batch();
    batch.set(postRef.collection('comments').doc(), comment.toJson());
    batch.update(postRef, {'commentCount': FieldValue.increment(1)});
    await batch.commit();
  }

  static Stream<bool> watchIsLiked(String postId) {
    final uid = AuthService.instance.uid;
    if (uid == null) return Stream.value(false);
    return _posts.doc(postId).collection('likes').doc(uid).snapshots().map((d) => d.exists);
  }

  /// Toggles the current user's like on [postId], keeping `likeCount` in
  /// sync. Returns the new liked state.
  static Future<bool> toggleLike(String postId) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to like a post.');
    final postRef = _posts.doc(postId);
    final likeRef = postRef.collection('likes').doc(uid);

    return _firestore.runTransaction<bool>((tx) async {
      final likeSnap = await tx.get(likeRef);
      if (likeSnap.exists) {
        tx.delete(likeRef);
        tx.update(postRef, {'likeCount': FieldValue.increment(-1)});
        return false;
      } else {
        tx.set(likeRef, {'createdAt': FieldValue.serverTimestamp()});
        tx.update(postRef, {'likeCount': FieldValue.increment(1)});
        return true;
      }
    });
  }

  // ---- Moderation: delete own content -------------------------------------

  /// Deletes [postId] together with its comments and likes. Only the post's
  /// author is offered this in the UI. Subcollections go first and the post
  /// doc last, so security rules can still look up the post's author while
  /// its comments/likes are being removed.
  static Future<void> deletePost(String postId) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to delete a post.');
    await _deletePostTree(_posts.doc(postId));
  }

  /// Deletes one of the current user's comments and decrements the post's
  /// `commentCount` in the same batch. Replies to a deleted comment stay
  /// (they belong to other people) and are shown under a placeholder.
  static Future<void> deleteComment({required String postId, required String commentId}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to delete a comment.');
    final postRef = _posts.doc(postId);
    final batch = _firestore.batch();
    batch.delete(postRef.collection('comments').doc(commentId));
    batch.update(postRef, {'commentCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  // ---- Moderation: reports ------------------------------------------------

  static String _reportedKey(String uid) => 'community.reported.v1.$uid';

  /// Whether the current user already reported this item from this device.
  static Future<bool> hasReported({required String type, required String targetId}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) return false;
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_reportedKey(uid)) ?? const []).contains('$type:$targetId');
  }

  /// Files a report in the create-only `reports` collection. Returns false
  /// (without writing) when this user already reported the same item.
  static Future<bool> reportContent({
    required String type, // 'post' | 'comment'
    required String targetId,
    required String postId,
    required String communityId,
    required String authorUid,
    required String reason,
  }) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to report.');
    if (await hasReported(type: type, targetId: targetId)) return false;
    await _firestore.collection('reports').add({
      'type': type,
      'targetId': targetId,
      'postId': postId,
      'communityId': communityId,
      'authorUid': authorUid,
      'reporterUid': uid,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_reportedKey(uid)) ?? <String>[];
    await prefs.setStringList(_reportedKey(uid), [...list, '$type:$targetId']);
    return true;
  }

  // ---- Moderation: blocking -----------------------------------------------

  static CollectionReference<Map<String, dynamic>> _blockedCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('blocked');

  static Future<void> blockUser({required String blockedUid, required String name}) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in to block someone.');
    if (blockedUid.isEmpty || blockedUid == uid) return;
    await _blockedCol(uid).doc(blockedUid).set({'createdAt': FieldValue.serverTimestamp(), 'name': name});
  }

  static Future<void> unblockUser(String blockedUid) async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in.');
    await _blockedCol(uid).doc(blockedUid).delete();
  }

  /// Members the current user has blocked, newest first.
  static Stream<List<BlockedUser>> watchBlockedUsers() {
    final uid = AuthService.instance.uid;
    if (uid == null) return Stream.value(const []);
    return _blockedCol(uid).snapshots().map((snap) {
      final list = snap.docs
          .map(
            (d) => BlockedUser(
              uid: d.id,
              name: d.data()['name'] as String? ?? 'Member',
              blockedAt: (d.data()['createdAt'] as Timestamp?)?.toDate(),
            ),
          )
          .toList();
      list.sort((a, b) => (b.blockedAt ?? DateTime.now()).compareTo(a.blockedAt ?? DateTime.now()));
      return list;
    });
  }

  /// UIDs the current user has blocked. Never errors: if the list can't be
  /// read it emits an empty set so feeds still load.
  static Stream<Set<String>> watchBlockedUids() {
    final uid = AuthService.instance.uid;
    if (uid == null) return Stream.value(const <String>{});
    return _blockedCol(uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet())
        .transform(
          StreamTransformer<Set<String>, Set<String>>.fromHandlers(
            handleError: (error, stack, sink) => sink.add(const <String>{}),
          ),
        );
  }

  /// Combines [source] with the blocked-uid stream; errors from [source]
  /// are forwarded so screens can show an error state.
  static Stream<T> _combineWithBlocked<S, T>(Stream<S> source, T Function(S value, Set<String> blocked) combine) {
    late StreamController<T> controller;
    StreamSubscription<S>? sourceSub;
    StreamSubscription<Set<String>>? blockedSub;
    S? latest;
    var hasLatest = false;
    Set<String>? blocked;

    void emit() {
      if (hasLatest && blocked != null) controller.add(combine(latest as S, blocked!));
    }

    controller = StreamController<T>(
      onListen: () {
        blockedSub = watchBlockedUids().listen((b) {
          blocked = b;
          emit();
        });
        sourceSub = source.listen((v) {
          latest = v;
          hasLatest = true;
          emit();
        }, onError: controller.addError);
      },
      onPause: () {
        sourceSub?.pause();
        blockedSub?.pause();
      },
      onResume: () {
        sourceSub?.resume();
        blockedSub?.resume();
      },
      onCancel: () async {
        await sourceSub?.cancel();
        await blockedSub?.cancel();
      },
    );
    return controller.stream;
  }

  // ---- Community guidelines -------------------------------------------------

  static String _guidelinesKey(String uid) => 'community.guidelinesAccepted.v1.$uid';

  /// Whether the current user accepted the community guidelines (cached in
  /// SharedPreferences, falling back to `users/{uid}.communityGuidelinesAcceptedAt`).
  static Future<bool> hasAcceptedGuidelines() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_guidelinesKey(uid)) == true) return true;
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final accepted = doc.data()?['communityGuidelinesAcceptedAt'] != null;
      if (accepted) await prefs.setBool(_guidelinesKey(uid), true);
      return accepted;
    } catch (_) {
      return false;
    }
  }

  static Future<void> acceptGuidelines() async {
    final uid = AuthService.instance.uid;
    if (uid == null) throw StateError('Must be logged in.');
    await _firestore.collection('users').doc(uid).set({
      'communityGuidelinesAcceptedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guidelinesKey(uid), true);
  }

  // ---- Account deletion -------------------------------------------------------

  /// Removes everything [uid] contributed to the community: their posts
  /// (with all comments/likes on them), their comments and likes on other
  /// posts (fixing `commentCount`/`likeCount`), their memberships (fixing
  /// `memberCount`), their block list and guidelines flag.
  ///
  /// Communities they created are deleted only when nobody else is a member
  /// and no one else's posts live there; otherwise the community is kept
  /// and its creator fields are anonymised.
  ///
  /// Uses only single-field queries (no extra indexes) by walking posts and
  /// communities page by page. Best effort per item; throws only if nothing
  /// could be reached at all.
  static Future<void> deleteAllUserContent(String uid) async {
    var succeeded = 0;
    Object? firstError;
    Future<void> attempt(Future<void> Function() op) async {
      try {
        await op();
        succeeded++;
      } catch (e) {
        firstError ??= e;
        debugPrint('deleteAllUserContent: $e');
      }
    }

    // 1. The user's own posts, with every comment/like on them.
    await attempt(() async {
      final own = await _posts.where('authorUid', isEqualTo: uid).get();
      for (final p in own.docs) {
        await attempt(() => _deletePostTree(p.reference));
      }
    });

    // 2. Their comments and likes on everyone else's posts.
    await attempt(() async {
      DocumentSnapshot<Map<String, dynamic>>? cursor;
      while (true) {
        Query<Map<String, dynamic>> q = _posts.orderBy(FieldPath.documentId).limit(100);
        if (cursor != null) q = q.startAfterDocument(cursor);
        final page = await q.get();
        if (page.docs.isEmpty) break;
        await Future.wait(page.docs.map((p) => attempt(() => _deleteUserActivityOnPost(p.reference, uid))));
        if (page.docs.length < 100) break;
        cursor = page.docs.last;
      }
    });

    // 3. Memberships and communities they created.
    await attempt(() async {
      final communities = await _communities.get();
      for (final c in communities.docs) {
        await attempt(() => _removeUserFromCommunity(c, uid));
      }
    });

    // 4. Block list.
    await attempt(() async {
      final writer = _BatchWriter(_firestore);
      final blocked = await _blockedCol(uid).get();
      for (final d in blocked.docs) {
        await writer.delete(d.reference);
      }
      await writer.flush();
    });

    // 5. Guidelines flag (server + local cache).
    await attempt(() async {
      await _firestore.collection('users').doc(uid).set({
        'communityGuidelinesAcceptedAt': FieldValue.delete(),
      }, SetOptions(merge: true));
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_guidelinesKey(uid));
      await prefs.remove(_reportedKey(uid));
    } catch (_) {}

    if (succeeded == 0 && firstError != null) {
      throw StateError("Couldn't reach community data to delete it: $firstError");
    }
  }

  static Future<void> _deletePostTree(DocumentReference<Map<String, dynamic>> postRef) async {
    final writer = _BatchWriter(_firestore);
    for (final sub in const ['comments', 'likes']) {
      final snap = await postRef.collection(sub).get();
      for (final d in snap.docs) {
        await writer.delete(d.reference);
      }
    }
    await writer.delete(postRef);
    await writer.flush();
  }

  static Future<void> _deleteUserActivityOnPost(DocumentReference<Map<String, dynamic>> postRef, String uid) async {
    final comments = await postRef.collection('comments').where('authorUid', isEqualTo: uid).get();
    final likeRef = postRef.collection('likes').doc(uid);
    final like = await likeRef.get();
    if (comments.docs.isEmpty && !like.exists) return;

    final writer = _BatchWriter(_firestore);
    for (final c in comments.docs) {
      await writer.delete(c.reference);
    }
    if (like.exists) await writer.delete(likeRef);
    await writer.update(postRef, {
      if (comments.docs.isNotEmpty) 'commentCount': FieldValue.increment(-comments.docs.length),
      if (like.exists) 'likeCount': FieldValue.increment(-1),
    });
    await writer.flush();
  }

  static Future<void> _removeUserFromCommunity(
    QueryDocumentSnapshot<Map<String, dynamic>> community,
    String uid,
  ) async {
    final ref = community.reference;
    final isCreator = community.id != kGeneralCommunityId && community.data()['creatorUid'] == uid;
    final memberRef = ref.collection('members').doc(uid);
    final member = await memberRef.get();

    if (isCreator) {
      final members = await ref.collection('members').limit(2).get();
      final hasOtherMembers = members.docs.any((d) => d.id != uid);
      final otherPosts = await _posts.where('communityId', isEqualTo: community.id).limit(1).get();
      if (!hasOtherMembers && otherPosts.docs.isEmpty) {
        final batch = _firestore.batch();
        for (final m in members.docs) {
          batch.delete(m.reference);
        }
        batch.delete(ref);
        await batch.commit();
        return;
      }
      final batch = _firestore.batch();
      if (member.exists) batch.delete(memberRef);
      batch.update(ref, {
        'creatorUid': FieldValue.delete(),
        'creatorName': 'Former member',
        if (member.exists) 'memberCount': FieldValue.increment(-1),
      });
      await batch.commit();
      return;
    }

    if (!member.exists) return;
    final batch = _firestore.batch();
    batch.delete(memberRef);
    batch.update(ref, {'memberCount': FieldValue.increment(-1)});
    await batch.commit();
  }
}

class BlockedUser {
  final String uid;
  final String name;
  final DateTime? blockedAt;
  const BlockedUser({required this.uid, required this.name, this.blockedAt});
}

/// Accumulates writes and commits them in batches below Firestore's
/// 500-operation limit.
class _BatchWriter {
  _BatchWriter(this._db) : _batch = _db.batch();

  static const _maxOps = 450;
  final FirebaseFirestore _db;
  WriteBatch _batch;
  int _ops = 0;

  Future<void> delete(DocumentReference ref) async {
    _batch.delete(ref);
    await _bump();
  }

  Future<void> update(DocumentReference ref, Map<String, dynamic> data) async {
    if (data.isEmpty) return;
    _batch.update(ref, data);
    await _bump();
  }

  Future<void> _bump() async {
    _ops++;
    if (_ops >= _maxOps) await flush();
  }

  Future<void> flush() async {
    if (_ops == 0) return;
    await _batch.commit();
    _batch = _db.batch();
    _ops = 0;
  }
}

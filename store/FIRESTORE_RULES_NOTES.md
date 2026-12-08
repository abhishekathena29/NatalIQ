# Firestore rules & indexes for the community/moderation features

`firestore.rules` is not in this repo. Rules are managed in the Firebase console.
Before release, make sure the deployed rules allow the following and nothing more.

## What the app now does

| Feature | Path | Operation |
|---|---|---|
| Report post/comment | `reports/{id}` | **create only** by any signed-in user; `reporterUid == auth.uid`; no read/update/delete from clients |
| Block / unblock | `users/{uid}/blocked/{blockedUid}` | read/write **only by owner** (`uid == auth.uid`) |
| Guidelines accepted | `users/{uid}.communityGuidelinesAcceptedAt` | owner write with merge (already covered by owner rule on `users/{uid}`) |
| Delete own post | `posts/{postId}` + `comments/*` + `likes/*` | post author may delete the post **and** every comment/like under it (subcollections are deleted first, the post doc last) |
| Delete own comment | `posts/{postId}/comments/{commentId}` + `commentCount -1` | comment author (or post author) may delete |
| Add comment | comment create + `commentCount +1` (one batch) | author must be `auth.uid` |
| Like / unlike | `posts/{postId}/likes/{uid}` + `likeCount ±1` | doc id must be `auth.uid` |
| Join / leave / create community | `communities/{id}/members/{uid}` + `memberCount ±1` | doc id must be `auth.uid` |
| General community | `communities/general` | created with `creatorUid: 'system'` |
| Account deletion | all of the above for the deleting user | uses only the operations above; communities created by the user are deleted only when they have no other members and no other posts, otherwise `creatorUid` is removed and `creatorName` set to "Former member" |

Counter updates from non-authors must be limited to changing **only** the counter field, by exactly ±1
(or −n for account deletion, which is the only multi-step decrement; allowing any negative integer step
on `commentCount` is acceptable).

## Suggested rules snippet

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function signedIn() { return request.auth != null; }
    function isMe(uid) { return signedIn() && request.auth.uid == uid; }
    function onlyChanged(fields) {
      return request.resource.data.diff(resource.data).affectedKeys().hasOnly(fields);
    }
    function step(field, lo, hi) {
      return request.resource.data[field] - resource.data[field] >= lo
          && request.resource.data[field] - resource.data[field] <= hi;
    }

    match /users/{uid} {
      allow read, write: if isMe(uid);
      match /blocked/{blockedUid} {
        allow read, write: if isMe(uid);
      }
    }

    match /reports/{reportId} {
      allow create: if signedIn()
        && request.resource.data.reporterUid == request.auth.uid
        && request.resource.data.type in ['post', 'comment']
        && request.resource.data.reason is string
        && request.resource.data.reason.size() <= 100;
      allow read, update, delete: if false;
    }

    match /communities/{communityId} {
      allow read: if signedIn();
      allow create: if signedIn()
        && (request.resource.data.creatorUid == request.auth.uid
            || (communityId == 'general' && request.resource.data.creatorUid == 'system'));
      // creator edits (image, anonymise on account deletion) …
      allow update: if signedIn() && resource.data.creatorUid == request.auth.uid
                    && communityId != 'general';
      // … or anyone adjusting memberCount by ±1
      allow update: if signedIn() && onlyChanged(['memberCount']) && step('memberCount', -1, 1);
      allow delete: if signedIn() && resource.data.creatorUid == request.auth.uid;

      match /members/{uid} {
        allow read: if signedIn();
        allow create, delete: if isMe(uid)
          || (request.method == 'delete'
              && get(/databases/$(database)/documents/communities/$(communityId)).data.creatorUid == request.auth.uid);
      }
    }

    match /posts/{postId} {
      allow read: if signedIn();
      allow create: if signedIn()
        && request.resource.data.authorUid == request.auth.uid
        && request.resource.data.body is string
        && request.resource.data.body.size() <= 2000
        && request.resource.data.likeCount == 0
        && request.resource.data.commentCount == 0;
      allow delete: if signedIn() && resource.data.authorUid == request.auth.uid;
      allow update: if signedIn() && (
        (onlyChanged(['likeCount']) && step('likeCount', -1, 1)) ||
        (onlyChanged(['commentCount']) && step('commentCount', -1000, 1))
      );

      function postAuthor() {
        return get(/databases/$(database)/documents/posts/$(postId)).data.authorUid;
      }

      match /comments/{commentId} {
        allow read: if signedIn();
        allow create: if signedIn()
          && request.resource.data.authorUid == request.auth.uid
          && request.resource.data.body is string
          && request.resource.data.body.size() <= 1000;
        allow delete: if signedIn()
          && (resource.data.authorUid == request.auth.uid || postAuthor() == request.auth.uid);
      }

      match /likes/{uid} {
        allow read: if signedIn();
        allow create: if isMe(uid);
        allow delete: if isMe(uid) || postAuthor() == request.auth.uid;
      }
    }
  }
}
```

Notes:
- The members `delete` by creator is used only when deleting an otherwise-empty community the user created.
- Account deletion walks `posts` (ordered by document id) and `communities` with plain queries, and
  `posts/{id}/comments where authorUid == uid` — all covered by automatic single-field indexes.

## Indexes

`firestore.indexes.json` (repo root) contains the only composite index the app needs:
`posts (communityId ASC, createdAt DESC)` for a community's feed. Deploy it with
`firebase deploy --only firestore:indexes` (requires adding `"firestore": {"indexes": "firestore.indexes.json"}`
to `firebase.json`, or create it in the console from the link Firestore logs on first use).

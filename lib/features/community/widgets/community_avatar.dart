import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/features/community/models/community.dart';

/// Upper bound on the picked image before it's uploaded to Cloudinary.
const _maxImageBytes = 2 * 1024 * 1024;

/// Lets the user pick a photo and returns its downscaled JPEG bytes, or null
/// if they cancelled. Throws [StateError] if it's still too large.
Future<Uint8List?> pickCommunityImage() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 70,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > _maxImageBytes) {
    throw StateError('That image is too large. Please choose a smaller one.');
  }
  return bytes;
}

/// The community's image if it has one, otherwise the tinted icon tile.
/// [imageBytes] is a local preview (e.g. before upload) and wins over
/// [imageUrl].
class CommunityAvatar extends StatelessWidget {
  final String communityId;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final double size;

  const CommunityAvatar({super.key, required this.communityId, this.imageUrl, this.imageBytes, this.size = 40});

  factory CommunityAvatar.of(Community community, {double size = 40}) =>
      CommunityAvatar(communityId: community.id, imageUrl: community.imageUrl, size: size);

  Widget _fallback() =>
      ToneIconTile(icon: LucideIcons.users, tone: toneForCommunity(communityId), size: size, iconSize: size * 0.45);

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (imageBytes != null) {
      image = Image.memory(imageBytes!, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true);
    } else if (imageUrl != null) {
      image = Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else {
      return _fallback();
    }
    return ClipRRect(borderRadius: BorderRadius.circular(AppRadius.lg), child: image);
  }
}

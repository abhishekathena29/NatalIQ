import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

/// Uploads community images to Cloudinary and returns their hosted URL.
///
/// Uses an *unsigned* upload preset so no API secret ships in the app. The
/// cloud name and preset live in Firestore (`config/cloudinary`, fields
/// `cloudName` and `uploadPreset`), matching how the Groq config is stored,
/// and are fetched once per session.
class CloudinaryService {
  CloudinaryService._();

  static const _folder = 'communities';

  static ({String cloudName, String uploadPreset})? _cachedConfig;

  static Future<({String cloudName, String uploadPreset})> _loadConfig() async {
    if (_cachedConfig != null) return _cachedConfig!;
    final doc = await FirebaseFirestore.instance.collection('config').doc('cloudinary').get();
    final data = doc.data();
    final cloudName = data?['cloudName'] as String?;
    final uploadPreset = data?['uploadPreset'] as String?;
    if (cloudName == null || cloudName.isEmpty || uploadPreset == null || uploadPreset.isEmpty) {
      throw StateError('Image uploads aren\'t set up yet.');
    }
    return _cachedConfig = (cloudName: cloudName, uploadPreset: uploadPreset);
  }

  /// Uploads [bytes] (a JPEG from the picker) and returns its `secure_url`.
  static Future<String> uploadImage(Uint8List bytes) async {
    final config = await _loadConfig();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/${config.cloudName}/image/upload'),
    )
      ..fields['upload_preset'] = config.uploadPreset
      ..fields['folder'] = _folder
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'community.jpg'));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode != 200) {
      throw http.ClientException('Cloudinary upload failed (${response.statusCode}): ${response.body}');
    }
    final url = (jsonDecode(response.body) as Map<String, dynamic>)['secure_url'] as String?;
    if (url == null) throw http.ClientException('Cloudinary response had no secure_url.');
    return url;
  }
}

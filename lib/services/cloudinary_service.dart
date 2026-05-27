import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  static String get _cloud => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static String get _preset => dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

  /// Returns {'url': '...', 'publicId': '...'} or null on failure.
  static Future<Map<String, String>?> uploadImage(
    File imageFile,
    String userId,
  ) async {
    final uri =
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloud/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _preset
      ..fields['folder'] = 'media_vault/$userId' // one folder per user
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode == 200) {
      final data = jsonDecode(body) as Map<String, dynamic>;
      return {
        'url': data['secure_url'] as String,
        'publicId': data['public_id'] as String,
      };
    }
    return null;
  }
}

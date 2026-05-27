import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class YouTubeService {
  static const _uploadEndpoint =
      'https://www.googleapis.com/upload/youtube/v3/videos'
      '?uploadType=resumable&part=snippet,status';

  static const List<String> scopes = [
    'email',
    'https://www.googleapis.com/auth/youtube.upload',
    'https://www.googleapis.com/auth/youtube.readonly',
  ];

  /// Uploads [videoFile] to the signed-in user's private YouTube channel.
  /// Returns {'videoId': '...', 'thumbnailUrl': '...'} or null on failure.
  static Future<Map<String, String>?> uploadVideo({
    required File videoFile,
    required String title,
    required String accessToken,
  }) async {
    if (accessToken.isEmpty) {
      throw Exception('No access token — user must sign in with YouTube scope.');
    }

    // ── Step 1: Initialise the resumable upload session ──
    final metadata = jsonEncode({
      'snippet': {
        'title': title,
        'description': 'Uploaded via Media Vault',
        'categoryId': '22',
      },
      'status': {
        'privacyStatus': 'private',
      },
    });

    final fileLength = await videoFile.length();

    final initRes = await http.post(
      Uri.parse(_uploadEndpoint),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Type': 'video/*',
        'X-Upload-Content-Length': '$fileLength',
      },
      body: metadata,
    );

    if (initRes.statusCode == 401) {
      throw Exception('YouTube access token expired — please sign in again.');
    }
    if (initRes.statusCode == 403) {
      throw Exception('YouTube permission denied — missing upload scope.');
    }
    if (initRes.statusCode != 200) {
      throw Exception('Failed to init upload: ${initRes.statusCode} ${initRes.body}');
    }

    final uploadUrl = initRes.headers['location'];
    if (uploadUrl == null) throw Exception('No upload URL returned by YouTube.');

    // ── Step 2: Upload the actual bytes ─────────────────
    final bytes = await videoFile.readAsBytes();

    final uploadRes = await http.put(
      Uri.parse(uploadUrl),
      headers: {
        'Content-Type': 'video/*',
        'Content-Length': '${bytes.length}',
      },
      body: bytes,
    );

    if (uploadRes.statusCode == 200 || uploadRes.statusCode == 201) {
      final data = jsonDecode(uploadRes.body) as Map<String, dynamic>;
      final videoId = data['id'] as String;
      return {
        'videoId': videoId,
        'thumbnailUrl': 'https://img.youtube.com/vi/$videoId/mqdefault.jpg',
      };
    }

    throw Exception('Upload failed: ${uploadRes.statusCode} ${uploadRes.body}');
  }

  static String watchUrl(String videoId) =>
      'https://www.youtube.com/watch?v=$videoId';
}
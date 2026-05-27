import 'package:cloud_firestore/cloud_firestore.dart';

enum MediaType { image, video }

class MediaItem {
  final String id;

  /// Images  → Cloudinary secure URL
  /// Videos  → YouTube thumbnail URL
  final String url;

  final String? publicId;   // Cloudinary public_id (images only)
  final String? youtubeId;  // YouTube video ID    (videos only)
  final String name;
  final MediaType type;
  final DateTime createdAt;

  const MediaItem({
    required this.id,
    required this.url,
    this.publicId,
    this.youtubeId,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  factory MediaItem.fromMap(Map<String, dynamic> m) => MediaItem(
        id: m['id'] as String,
        url: m['url'] as String,
        publicId: m['publicId'] as String?,
        youtubeId: m['youtubeId'] as String?,
        name: m['name'] as String,
        type: MediaType.values.byName(m['type'] as String),
        createdAt: (m['createdAt'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'url': url,
        'publicId': publicId,
        'youtubeId': youtubeId,
        'name': name,
        'type': type.name,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/media_item.dart';

class FirestoreService {
  static final _db = FirebaseFirestore.instance;

  // ── Collection helpers ──────────────────────────────────
  static CollectionReference<Map<String, dynamic>> _images(String uid) =>
      _db.collection('users').doc(uid).collection('images');

  static CollectionReference<Map<String, dynamic>> _videos(String uid) =>
      _db.collection('users').doc(uid).collection('videos');

  // ── Images ──────────────────────────────────────────────
  static Future<void> addImage(String uid, MediaItem item) =>
      _images(uid).doc(item.id).set(item.toMap());

  static Stream<List<MediaItem>> watchImages(String uid) =>
      _images(uid).orderBy('createdAt', descending: true).snapshots().map(
            (s) => s.docs.map((d) => MediaItem.fromMap(d.data())).toList(),
          );

  static Future<void> deleteImage(String uid, String itemId) =>
      _images(uid).doc(itemId).delete();

  // ── Videos ──────────────────────────────────────────────
  static Future<void> addVideo(String uid, MediaItem item) =>
      _videos(uid).doc(item.id).set(item.toMap());

  static Stream<List<MediaItem>> watchVideos(String uid) =>
      _videos(uid).orderBy('createdAt', descending: true).snapshots().map(
            (s) => s.docs.map((d) => MediaItem.fromMap(d.data())).toList(),
          );

  static Future<void> deleteVideo(String uid, String itemId) =>
      _videos(uid).doc(itemId).delete();
}

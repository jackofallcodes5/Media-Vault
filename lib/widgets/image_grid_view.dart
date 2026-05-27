import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/firestore_service.dart';
import '../models/media_item.dart';

class ImageGridView extends StatelessWidget {
  final String userId;
  const ImageGridView({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MediaItem>>(
      stream: FirestoreService.watchImages(userId),
      builder: (context, snapshot) {
        // ── Loading ──────────────────────────────────────
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final images = snapshot.data ?? [];

        // ── Empty state ──────────────────────────────────
        if (images.isEmpty) {
          return Center(
            child: Text(
              'No photos yet. Start uploading!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black.withOpacity(0.62),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          );
        }

        // ── Grid ─────────────────────────────────────────
        return GridView.builder(
          padding: const EdgeInsets.all(2),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 2,
            mainAxisSpacing: 2,
          ),
          itemCount: images.length,
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => _openFullscreen(context, images[i]),
            child: Hero(
              tag: images[i].id,
              child: CachedNetworkImage(
                imageUrl: images[i].url,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Colors.grey.shade800),
                errorWidget: (_, __, ___) =>
                    const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openFullscreen(BuildContext context, MediaItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: Hero(
              tag: item.id,
              child: InteractiveViewer(
                child: CachedNetworkImage(imageUrl: item.url),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

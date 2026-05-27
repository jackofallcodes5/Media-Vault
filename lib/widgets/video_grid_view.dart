import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firestore_service.dart';
import '../models/media_item.dart';

class VideoGridView extends StatelessWidget {
  final String userId;
  const VideoGridView({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MediaItem>>(
      stream: FirestoreService.watchVideos(userId),
      builder: (context, snapshot) {
        // ── Loading ──────────────────────────────────────
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final videos = snapshot.data ?? [];

        // ── Empty state ──────────────────────────────────
        if (videos.isEmpty) {
          return Center(
            child: Text(
              'No videos yet. Start uploading!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black.withOpacity(0.62),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          );
        }

        final sortedVideos = [...videos]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final grouped = <String, List<MediaItem>>{};
        final order = <String>[];

        for (final video in sortedVideos) {
          final label = _monthLabel(video.createdAt);
          if (!grouped.containsKey(label)) {
            grouped[label] = <MediaItem>[];
            order.add(label);
          }
          grouped[label]!.add(video);
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
          itemCount: order.length,
          itemBuilder: (context, index) {
            final label = order[index];
            final monthVideos = grouped[label] ?? const <MediaItem>[];

            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: monthVideos
                        .map(
                          (video) => GestureDetector(
                            onTap: () {
                              final id = video.youtubeId;
                              if (id != null && id.isNotEmpty) {
                                _openOnYouTube(id);
                              }
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: SizedBox(
                                width: 120,
                                height: 120,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CachedNetworkImage(
                                      imageUrl: video.url,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Container(
                                        color: Colors.grey.shade800,
                                      ),
                                      errorWidget: (_, __, ___) => Container(
                                        color: Colors.grey.shade800,
                                        child: const Icon(
                                          Icons.broken_image,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      color: Colors.black26,
                                      child: const Center(
                                        child: Icon(
                                          Icons.play_circle_fill_rounded,
                                          color: Colors.white,
                                          size: 38,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openOnYouTube(String videoId) async {
    // Try YouTube app first, fall back to browser
    final appUrl = Uri.parse('youtube://watch?v=$videoId');
    final webUrl = Uri.parse('https://www.youtube.com/watch?v=$videoId');

    if (await canLaunchUrl(appUrl)) {
      await launchUrl(appUrl);
    } else {
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }
}

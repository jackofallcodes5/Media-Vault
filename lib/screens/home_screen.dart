import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../services/auth_service.dart';
import '../services/cloudinary_service.dart';
import '../services/youtube_service.dart';
import '../services/firestore_service.dart';
import '../models/media_item.dart';
import '../widgets/image_grid_view.dart';
import '../widgets/video_grid_view.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _uploading = false;
  String _uploadStatus = '';
  final _picker = ImagePicker();

  User get _user => FirebaseAuth.instance.currentUser!;

  static const Color _pageBg = Color(0xFFF0F0F0);
  static const LinearGradient _headerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFFFC81A),
      Color(0xFFFF8A00),
      Color(0xFFFF3A00),
      Color(0xFFFF1100),
    ],
  );

  // ── Upload helpers ─────────────────────────────────────

  Future<void> _addImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (file == null) return;

    _setUploading(true, 'Uploading image…');
    try {
      final result = await CloudinaryService.uploadImage(
        File(file.path),
        _user.uid,
      );
      if (result != null) {
        final item = MediaItem(
          id: '${DateTime.now().millisecondsSinceEpoch}',
          url: result['url']!,
          publicId: result['publicId'],
          name: file.name,
          type: MediaType.image,
          createdAt: DateTime.now(),
        );
        await FirestoreService.addImage(_user.uid, item);
        _snack('Image uploaded ✓');
      } else {
        _snack('Upload failed — check Cloudinary config');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      _setUploading(false, '');
    }
  }

  Future<void> _addVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;

    _setUploading(true, 'Getting YouTube token…');
    try {
      final token = await AuthService.getYouTubeAccessToken();
      if (token == null) {
        _snack('Could not get YouTube access — please sign in again');
        return;
      }

      _setUploading(true, 'Uploading to YouTube…');
      final result = await YouTubeService.uploadVideo(
        videoFile: File(file.path),
        title: file.name,
        accessToken: token,
      );

      if (result != null) {
        final item = MediaItem(
          id: '${DateTime.now().millisecondsSinceEpoch}',
          url: result['thumbnailUrl']!,
          youtubeId: result['videoId'],
          name: file.name,
          type: MediaType.video,
          createdAt: DateTime.now(),
        );
        await FirestoreService.addVideo(_user.uid, item);
        _snack('Video uploaded ✓');
      } else {
        _snack('Video upload failed — check YouTube API config');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      _setUploading(false, '');
    }
  }

  // ── FAB bottom sheet ────────────────────────────────────

 void _showAddSheet() {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.image_rounded, color: Colors.blue),
              ),
              title: const Text(
                'Add Image',
                style: TextStyle(color: Colors.black),
              ),
              subtitle: const Text(
                'Upload to Cloudinary',
                style: TextStyle(color: Colors.black),
              ),
              onTap: () {
                Navigator.pop(context);
                _addImage();
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.videocam_rounded, color: Colors.red),
              ),
              title: const Text(
                'Add Video',
                style: TextStyle(color: Colors.black),
              ),
              subtitle: const Text(
                'Upload to YouTube (private)',
                style: TextStyle(color: Colors.black),
              ),
              onTap: () {
                Navigator.pop(context);
                _addVideo();
              },
            ),
          ],
        ),
      ),
    ),
  );
}

  // ── Logout ──────────────────────────────────────────────

  Future<void> _logout() async {
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showLogoutMenu(BuildContext btnCtx) {
    final box = btnCtx.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx,
        pos.dy + box.size.height + 4,
        pos.dx + box.size.width,
        0,
      ),
      items: [
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 10),
              Text('Logout'),
            ],
          ),
        ),
      ],
    ).then((value) async {
      if (value == 'logout') await _logout();
    });
  }

  // ── Helpers ─────────────────────────────────────────────

  void _setUploading(bool v, String msg) =>
      setState(() {
        _uploading = v;
        _uploadStatus = msg;
      });

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildHeaderTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final onColor = Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? onColor : onColor.withOpacity(0.55),
            fontSize: 18,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildTabUnderline(bool active) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: active ? 1 : 0,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 36),
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext ctx) {
    return GestureDetector(
      onTap: () => _showLogoutMenu(ctx),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.85), width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE91E63).withOpacity(0.55),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipOval(
          child: _user.photoURL != null
              ? Image.network(
                  _user.photoURL!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.person, color: Colors.black87),
                )
              : const Icon(Icons.person, color: Colors.black87),
        ),
      ),
    );
  }

  Widget _buildUploadOverlay() {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black54,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  _uploadStatus,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                height: 182,
                decoration: const BoxDecoration(gradient: _headerGradient),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'SNAPVIEW',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const Spacer(),
                            Builder(builder: _buildAvatar),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: _buildHeaderTab(
                                label: 'Photos',
                                active: _tab == 0,
                                onTap: () => setState(() => _tab = 0),
                              ),
                            ),
                            Expanded(
                              child: _buildHeaderTab(
                                label: 'Videos',
                                active: _tab == 1,
                                onTap: () => setState(() => _tab = 1),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _buildTabUnderline(_tab == 0)),
                            Expanded(child: _buildTabUnderline(_tab == 1)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 1.5,
                          color: Colors.white.withOpacity(0.50),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  color: _pageBg,
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      ImageGridView(userId: _user.uid),
                      VideoGridView(userId: _user.uid),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_uploading) _buildUploadOverlay(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _uploading ? null : _showAddSheet,
        backgroundColor: const Color(0xFFFF7A00),
        elevation: 10,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

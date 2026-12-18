import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../services/social_repository.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key, required this.user});

  final User user;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _caption = TextEditingController();
  PlatformFile? _video;
  bool _uploading = false;
  double _progress = 0;
  String? _errorMessage;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.size >= 100 * 1024 * 1024) {
        setState(() {
          _errorMessage = 'Choose a video smaller than 100 MB.';
          _video = null;
        });
        return;
      }
      if (file.bytes == null) {
        setState(() => _errorMessage = 'The selected video could not be read.');
        return;
      }
      setState(() {
        _video = file;
        _errorMessage = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message ?? error.code);
      }
    }
  }

  Future<void> _upload() async {
    final file = _video;
    if (file == null || file.bytes == null || _uploading) return;
    setState(() {
      _uploading = true;
      _progress = 0;
      _errorMessage = null;
    });

    final repository = SocialRepository.instance;
    final videoId = repository.videos.doc().id;
    final extension = file.extension?.toLowerCase() ?? 'mp4';
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('videos/${widget.user.uid}/$videoId.$extension');
    final contentType = _contentType(extension);
    var mediaStored = false;

    try {
      final task = storageRef.putData(
        file.bytes!,
        SettableMetadata(contentType: contentType),
      );
      await for (final snapshot in task.snapshotEvents) {
        if (mounted && snapshot.totalBytes > 0) {
          setState(() {
            _progress = snapshot.bytesTransferred / snapshot.totalBytes;
          });
        }
      }
      mediaStored = true;
      final videoUrl = await storageRef.getDownloadURL();
      final profile =
          (await repository.user(widget.user.uid).get()).data();
      if (profile == null) {
        throw StateError('Your profile could not be found. Sign out and back in.');
      }
      await repository.createVideo(
        videoId: videoId,
        ownerId: widget.user.uid,
        displayName: profile['displayName'] as String? ?? 'Creator',
        username: profile['username'] as String? ?? 'creator',
        videoUrl: videoUrl,
        caption: _caption.text,
        photoUrl: profile['photoUrl'] as String?,
      );
      if (mounted) {
        setState(() {
          _video = null;
          _caption.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your video is live.')),
        );
      }
    } on FirebaseException catch (error) {
      final cleanupError = await _removeUploadedMedia(storageRef, mediaStored);
      if (mounted) {
        setState(() {
          _errorMessage =
              '${error.message ?? error.code}${cleanupError == null ? '' : ' $cleanupError'}';
        });
      }
    } on StateError catch (error) {
      final cleanupError = await _removeUploadedMedia(storageRef, mediaStored);
      if (mounted) {
        setState(() {
          _errorMessage =
              '${error.message}${cleanupError == null ? '' : ' $cleanupError'}';
        });
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String _contentType(String extension) {
    return switch (extension) {
      'webm' => 'video/webm',
      'mov' => 'video/quicktime',
      'm4v' => 'video/x-m4v',
      'avi' => 'video/x-msvideo',
      _ => 'video/mp4',
    };
  }

  Future<String?> _removeUploadedMedia(Reference reference, bool isStored) async {
    if (!isStored) return null;
    try {
      await reference.delete();
      return null;
    } on FirebaseException catch (error) {
      return 'Uploaded media cleanup failed: ${error.message ?? error.code}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Share a moment',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'A quick clip, a small win, a whole new perspective.',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 30),
              InkWell(
                onTap: _uploading ? null : _pickVideo,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 300),
                  decoration: BoxDecoration(
                    color: panel,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _video == null ? const Color(0xFF3B3B45) : aqua,
                      width: _video == null ? 1 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: hotPink.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.video_call_outlined,
                          color: hotPink,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _video?.name ?? 'Choose a video to upload',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _video == null
                            ? 'MP4, MOV, or WebM · Up to 100 MB'
                            : '${(_video!.size / (1024 * 1024)).toStringAsFixed(1)} MB · Tap to change',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _caption,
                enabled: !_uploading,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Add a caption',
                  hintText: 'What is this moment about?',
                  alignLabelWithHint: true,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 4),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Color(0xFFFF7B8F)),
                ),
              ],
              if (_uploading) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress,
                  color: hotPink,
                  backgroundColor: const Color(0xFF34343D),
                ),
                const SizedBox(height: 8),
                Text(
                  'Uploading ${(100 * _progress).round()}%',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: _video == null || _uploading ? null : _upload,
                  style: FilledButton.styleFrom(
                    backgroundColor: hotPink,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _uploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(_uploading ? 'Uploading video' : 'Post video'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

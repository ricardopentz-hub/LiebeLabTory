import 'package:cloud_firestore/cloud_firestore.dart';

class VideoPost {
  const VideoPost({
    required this.id,
    required this.ownerId,
    required this.displayName,
    required this.username,
    required this.caption,
    required this.videoUrl,
    this.photoUrl,
  });

  final String id;
  final String ownerId;
  final String displayName;
  final String username;
  final String caption;
  final String videoUrl;
  final String? photoUrl;

  factory VideoPost.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return VideoPost(
      id: document.id,
      ownerId: data['ownerId'] as String? ?? '',
      displayName: data['displayName'] as String? ?? 'Creator',
      username: data['username'] as String? ?? 'creator',
      caption: data['caption'] as String? ?? '',
      videoUrl: data['videoUrl'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
    );
  }
}

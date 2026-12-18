import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SocialRepository {
  SocialRepository._();

  static final instance = SocialRepository._();

  final _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get videos =>
      _firestore.collection('videos');

  DocumentReference<Map<String, dynamic>> user(String uid) =>
      _firestore.collection('users').doc(uid);

  Stream<QuerySnapshot<Map<String, dynamic>>> get videoFeed =>
      videos.orderBy('createdAt', descending: true).limit(100).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> following(String uid) =>
      user(uid).collection('following').snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> likes(String videoId) =>
      videos.doc(videoId).collection('likes').snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> comments(String videoId) =>
      videos
          .doc(videoId)
          .collection('comments')
          .orderBy('createdAt')
          .snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> profile(String uid) =>
      user(uid).snapshots();

  Future<void> toggleLike({
    required String videoId,
    required String uid,
  }) async {
    final likeRef = videos.doc(videoId).collection('likes').doc(uid);
    final existing = await likeRef.get();
    if (existing.exists) {
      await likeRef.delete();
    } else {
      await likeRef.set({
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> toggleFollow({
    required String followerId,
    required String followedId,
    required bool isFollowing,
  }) async {
    final batch = _firestore.batch();
    final followingRef =
        user(followerId).collection('following').doc(followedId);
    final followerRef =
        user(followedId).collection('followers').doc(followerId);

    if (isFollowing) {
      batch.delete(followingRef);
      batch.delete(followerRef);
    } else {
      final data = {
        'uid': followedId,
        'createdAt': FieldValue.serverTimestamp(),
      };
      batch.set(followingRef, data);
      batch.set(followerRef, {
        'uid': followerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> addComment({
    required String videoId,
    required User author,
    required String text,
  }) async {
    final profileSnapshot = await user(author.uid).get();
    final profile = profileSnapshot.data() ?? const <String, dynamic>{};
    await videos.doc(videoId).collection('comments').add({
      'uid': author.uid,
      'displayName': profile['displayName'] as String? ?? 'Creator',
      'username': profile['username'] as String? ?? 'creator',
      'photoUrl': profile['photoUrl'] as String?,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> createVideo({
    required String videoId,
    required String ownerId,
    required String displayName,
    required String username,
    required String videoUrl,
    required String caption,
    String? photoUrl,
  }) =>
      videos.doc(videoId).set({
        'ownerId': ownerId,
        'displayName': displayName,
        'username': username,
        'photoUrl': photoUrl,
        'caption': caption.trim(),
        'videoUrl': videoUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../app.dart';
import '../services/social_repository.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.userId,
    required this.currentUser,
  });

  final String userId;
  final User currentUser;

  @override
  Widget build(BuildContext context) {
    final ownProfile = userId == currentUser.uid;
    final repository = SocialRepository.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: repository.profile(userId),
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return _ProfileState(
            message: 'Could not load this profile: ${profileSnapshot.error}',
          );
        }
        if (!profileSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: hotPink));
        }
        final profile = profileSnapshot.data!.data();
        if (profile == null) {
          return const _ProfileState(message: 'This profile is no longer available.');
        }

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          ownProfile ? 'Your profile' : 'Creator profile',
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        if (ownProfile)
                          IconButton(
                            tooltip: 'Sign out',
                            onPressed: () => FirebaseAuth.instance.signOut(),
                            icon: const Icon(Icons.logout_rounded),
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFF3A3540),
                      backgroundImage: profile['photoUrl'] is String
                          ? NetworkImage(profile['photoUrl'] as String)
                          : null,
                      child: profile['photoUrl'] is String
                          ? null
                          : Text(
                              (profile['displayName'] as String? ?? 'C')
                                  .characters
                                  .first
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 30,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      profile['displayName'] as String? ?? 'Creator',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@${profile['username'] as String? ?? 'creator'}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    if ((profile['bio'] as String? ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        profile['bio'] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ProfileCount(
                          label: 'Following',
                          collection: 'following',
                          userId: userId,
                        ),
                        const SizedBox(width: 34),
                        _ProfileCount(
                          label: 'Followers',
                          collection: 'followers',
                          userId: userId,
                        ),
                        const SizedBox(width: 34),
                        _VideoCount(userId: userId),
                      ],
                    ),
                    if (!ownProfile) ...[
                      const SizedBox(height: 20),
                      _FollowButton(
                        currentUser: currentUser,
                        followedId: userId,
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Divider(color: Color(0xFF33333C)),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Videos',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            _ProfileVideos(userId: userId),
          ],
        );
      },
    );
  }
}

class _ProfileCount extends StatelessWidget {
  const _ProfileCount({
    required this.label,
    required this.collection,
    required this.userId,
  });

  final String label;
  final String collection;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection(collection)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) => Column(
        children: [
          Text(
            '${snapshot.data?.docs.length ?? 0}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}

class _VideoCount extends StatelessWidget {
  const _VideoCount({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('videos')
        .where('ownerId', isEqualTo: userId)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) => Column(
        children: [
          Text(
            '${snapshot.data?.docs.length ?? 0}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          const SizedBox(height: 3),
          const Text(
            'Videos',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ProfileVideos extends StatelessWidget {
  const _ProfileVideos({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('videos')
        .where('ownerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: _ProfileState(message: 'Could not load videos: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator(color: hotPink)),
          );
        }
        final videos = snapshot.data!.docs;
        if (videos.isEmpty) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 38),
              child: Center(
                child: Text(
                  'No videos here yet.',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: videos.length,
            itemBuilder: (context, index) => _ProfileVideoTile(
              data: videos[index].data(),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileVideoTile extends StatefulWidget {
  const _ProfileVideoTile({required this.data});

  final Map<String, dynamic> data;

  @override
  State<_ProfileVideoTile> createState() => _ProfileVideoTileState();
}

class _ProfileVideoTileState extends State<_ProfileVideoTile> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialized;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.data['videoUrl'] as String? ?? ''),
    );
    _initialized = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openVideo(context),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF282830)),
            FutureBuilder<void>(
              future: _initialized,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done ||
                    snapshot.hasError) {
                  return const Center(
                    child: Icon(Icons.play_circle_outline, color: Colors.white70),
                  );
                }
                final size = _controller.value.size;
                return FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: VideoPlayer(_controller),
                  ),
                );
              },
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Text(
                widget.data['caption'] as String? ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const Positioned(
              top: 10,
              right: 10,
              child: Icon(Icons.play_arrow_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openVideo(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: panel,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: _controller.value.aspectRatio == 0
                    ? 9 / 16
                    : _controller.value.aspectRatio,
                child: FutureBuilder<void>(
                  future: _initialized,
                  builder: (context, snapshot) => snapshot.connectionState ==
                          ConnectionState.done
                      ? VideoPlayer(_controller)
                      : const Center(
                          child: CircularProgressIndicator(color: hotPink),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.data['caption'] as String? ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _controller.value.isPlaying
                          ? _controller.pause()
                          : _controller.play(),
                      icon: const Icon(Icons.play_arrow_rounded),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({
    required this.currentUser,
    required this.followedId,
  });

  final User currentUser;
  final String followedId;

  @override
  Widget build(BuildContext context) {
    final followingRef = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .collection('following')
        .doc(followedId);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: followingRef.snapshots(),
      builder: (context, snapshot) {
        final isFollowing = snapshot.data?.exists ?? false;
        return SizedBox(
          width: 190,
          child: FilledButton(
            onPressed: () async {
              try {
                await SocialRepository.instance.toggleFollow(
                  followerId: currentUser.uid,
                  followedId: followedId,
                  isFollowing: isFollowing,
                );
              } on FirebaseException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error.message ?? error.code)),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: isFollowing ? const Color(0xFF35353D) : hotPink,
            ),
            child: Text(isFollowing ? 'Following' : 'Follow'),
          ),
        );
      },
    );
  }
}

class _ProfileState extends StatelessWidget {
  const _ProfileState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

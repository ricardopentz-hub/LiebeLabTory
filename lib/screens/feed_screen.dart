import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../app.dart';
import '../models/video_post.dart';
import '../services/social_repository.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    this.followingOnly = false,
    this.isActive = true,
    this.onUpload,
    this.onProfileTap,
    this.onForYou,
    this.onFollowing,
  });

  final bool followingOnly;
  final bool isActive;
  final VoidCallback? onUpload;
  final ValueChanged<String>? onProfileTap;
  final VoidCallback? onForYou;
  final VoidCallback? onFollowing;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _pages = PageController();
  int _activePage = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FeedHeader(
          followingOnly: widget.followingOnly,
          onUpload: widget.onUpload,
          onForYou: widget.onForYou,
          onFollowing: widget.onFollowing,
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: widget.followingOnly
                    ? _followingFeed()
                    : _videoFeed(),
              ),
              if (MediaQuery.sizeOf(context).width >= 1120)
                const _CommunityPanel(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _followingFeed() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SocialRepository.instance.following(uid),
      builder: (context, followingSnapshot) {
        if (followingSnapshot.hasError) {
          return _FeedMessage(
            icon: Icons.error_outline_rounded,
            title: 'Could not load your following list',
            detail: followingSnapshot.error.toString(),
          );
        }
        if (!followingSnapshot.hasData) return const _FeedLoading();
        final followedIds = followingSnapshot.data!.docs
            .map((document) => document.id)
            .toSet();
        if (followedIds.isEmpty) {
          return _FeedMessage(
            icon: Icons.people_outline_rounded,
            title: 'Your feed starts with a follow',
            detail: 'Find a creator you like and their videos will show up here.',
            actionLabel: 'Explore For you',
            onAction: widget.onForYou,
          );
        }
        return _feedFromStream(followedIds: followedIds);
      },
    );
  }

  Widget _videoFeed() => _feedFromStream();

  Widget _feedFromStream({Set<String>? followedIds}) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SocialRepository.instance.videoFeed,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _FeedMessage(
            icon: Icons.cloud_off_rounded,
            title: 'The feed could not load',
            detail: snapshot.error.toString(),
          );
        }
        if (!snapshot.hasData) return const _FeedLoading();
        var posts = snapshot.data!.docs.map(VideoPost.fromDocument).toList();
        if (followedIds != null) {
          posts = posts.where((post) => followedIds.contains(post.ownerId)).toList();
        }
        if (posts.isEmpty) {
          return _FeedMessage(
            icon: Icons.video_library_outlined,
            title: followedIds == null ? 'The feed is wide open' : 'Nothing new yet',
            detail: followedIds == null
                ? 'Be the first to share a video with the community.'
                : 'Creators you follow have not posted a video yet.',
            actionLabel: followedIds == null ? 'Share your first video' : null,
            onAction: followedIds == null ? widget.onUpload : null,
          );
        }
        if (_activePage >= posts.length) _activePage = 0;
        return PageView.builder(
          controller: _pages,
          scrollDirection: Axis.vertical,
          onPageChanged: (index) => setState(() => _activePage = index),
          itemCount: posts.length,
          itemBuilder: (context, index) => _VideoPostCard(
            post: posts[index],
            active: widget.isActive && index == _activePage,
            onProfileTap: widget.onProfileTap,
          ),
        );
      },
    );
  }
}

class _FeedHeader extends StatelessWidget {
  const _FeedHeader({
    required this.followingOnly,
    this.onUpload,
    this.onForYou,
    this.onFollowing,
  });

  final bool followingOnly;
  final VoidCallback? onUpload;
  final VoidCallback? onForYou;
  final VoidCallback? onFollowing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            if (MediaQuery.sizeOf(context).width < 900)
              const Text(
                'loop',
                style: TextStyle(
                  color: aqua,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: -1,
                ),
              ),
            const Spacer(),
            _FeedTab(
              label: 'For you',
              selected: !followingOnly,
              onTap: onForYou,
            ),
            const SizedBox(width: 20),
            _FeedTab(
              label: 'Following',
              selected: followingOnly,
              onTap: onFollowing,
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Upload a video',
              onPressed: onUpload,
              icon: const Icon(Icons.add_box_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedTab extends StatelessWidget {
  const _FeedTab({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                color: selected ? Colors.white : Colors.white54,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 34 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: hotPink,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPostCard extends StatefulWidget {
  const _VideoPostCard({
    required this.post,
    required this.active,
    this.onProfileTap,
  });

  final VideoPost post;
  final bool active;
  final ValueChanged<String>? onProfileTap;

  @override
  State<_VideoPostCard> createState() => _VideoPostCardState();
}

class _VideoPostCardState extends State<_VideoPostCard> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialized;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.post.videoUrl));
    _initialized = _controller.initialize().then((_) async {
      await _controller.setLooping(true);
      await _controller.setVolume(0);
      if (widget.active) await _controller.play();
    });
  }

  @override
  void didUpdateWidget(covariant _VideoPostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active && _controller.value.isInitialized) {
      if (widget.active) {
        _controller.play();
      } else {
        _controller.pause();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleSound() async {
    if (!_controller.value.isInitialized) return;
    _muted = !_muted;
    await _controller.setVolume(_muted ? 0 : 1);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final currentUser = FirebaseAuth.instance.currentUser!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430, maxHeight: 690),
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () {
                    if (!_controller.value.isInitialized) return;
                    if (_controller.value.isPlaying) {
                      _controller.pause();
                    } else {
                      _controller.play();
                    }
                  },
                  child: Container(
                    color: const Color(0xFF25252C),
                    child: FutureBuilder<void>(
                      future: _initialized,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                              size: 42,
                            ),
                          );
                        }
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(color: hotPink),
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
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x55000000),
                        Colors.transparent,
                        Color(0xB8000000),
                      ],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  child: _MusicPill(username: post.username),
                ),
                Positioned(
                  right: 12,
                  bottom: 24,
                  child: _PostActions(
                    post: post,
                    currentUser: currentUser,
                    onProfileTap: widget.onProfileTap,
                    onSoundTap: _toggleSound,
                    muted: _muted,
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 78,
                  bottom: 22,
                  child: _PostDetails(
                    post: post,
                    onProfileTap: widget.onProfileTap,
                  ),
                ),
                if (!_controller.value.isPlaying &&
                    _controller.value.isInitialized)
                  const Center(
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white70,
                      size: 72,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MusicPill extends StatelessWidget {
  const _MusicPill({required this.username});

  final String username;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.graphic_eq_rounded, size: 16, color: aqua),
            const SizedBox(width: 7),
            Text(
              'original audio · @$username',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostDetails extends StatelessWidget {
  const _PostDetails({required this.post, this.onProfileTap});

  final VideoPost post;
  final ValueChanged<String>? onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => onProfileTap?.call(post.ownerId),
          child: Text(
            '@${post.username}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        if (post.caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            post.caption,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.35),
          ),
        ],
      ],
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({
    required this.post,
    required this.currentUser,
    required this.muted,
    required this.onSoundTap,
    this.onProfileTap,
  });

  final VideoPost post;
  final User currentUser;
  final bool muted;
  final VoidCallback onSoundTap;
  final ValueChanged<String>? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final repository = SocialRepository.instance;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ProfileAction(
          post: post,
          currentUser: currentUser,
          onProfileTap: onProfileTap,
        ),
        const SizedBox(height: 18),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: repository.likes(post.id),
          builder: (context, snapshot) {
            final liked = snapshot.data?.docs
                    .any((document) => document.id == currentUser.uid) ??
                false;
            final count = snapshot.data?.docs.length ?? 0;
            return _ActionButton(
              icon: liked ? Icons.favorite_rounded : Icons.favorite_border,
              label: _formatCount(count),
              color: liked ? hotPink : Colors.white,
              onTap: () => _runAction(
                context,
                () => repository.toggleLike(
                  videoId: post.id,
                  uid: currentUser.uid,
                ),
              ),
            );
          },
        ),
        _ActionButton(
          icon: Icons.mode_comment_outlined,
          label: 'Comment',
          onTap: () => _showComments(context, post, currentUser),
        ),
        _ActionButton(
          icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          label: muted ? 'Sound' : 'Mute',
          onTap: onSoundTap,
        ),
      ],
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.post,
    required this.currentUser,
    this.onProfileTap,
  });

  final VideoPost post;
  final User currentUser;
  final ValueChanged<String>? onProfileTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onProfileTap?.call(post.ownerId),
      child: SizedBox(
        width: 50,
        height: 62,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: const Color(0xFF464650),
              backgroundImage:
                  post.photoUrl == null ? null : NetworkImage(post.photoUrl!),
              child: post.photoUrl == null
                  ? Text(post.displayName.characters.first.toUpperCase())
                  : null,
            ),
            if (post.ownerId != currentUser.uid)
              Positioned(
                bottom: 0,
                child: _FollowChip(
                  currentUser: currentUser,
                  followedId: post.ownerId,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FollowChip extends StatelessWidget {
  const _FollowChip({
    required this.currentUser,
    required this.followedId,
  });

  final User currentUser;
  final String followedId;

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .collection('following')
        .doc(followedId);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ref.snapshots(),
      builder: (context, snapshot) {
        final isFollowing = snapshot.data?.exists ?? false;
        return GestureDetector(
          onTap: () => _runAction(
            context,
            () => SocialRepository.instance.toggleFollow(
              followerId: currentUser.uid,
              followedId: followedId,
              isFollowing: isFollowing,
            ),
          ),
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: hotPink,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFollowing ? Icons.check_rounded : Icons.add_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 58,
          child: Column(
            children: [
              Icon(icon, size: 29, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityPanel extends StatelessWidget {
  const _CommunityPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      margin: const EdgeInsets.fromLTRB(12, 12, 20, 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Make it yours',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text(
            'Follow creators to build a feed around what you love.',
            style: TextStyle(color: Colors.white60, height: 1.45, fontSize: 13),
          ),
          SizedBox(height: 18),
          Divider(color: Color(0xFF33333C)),
          SizedBox(height: 8),
          _CommunityTip(
            icon: Icons.favorite_border_rounded,
            text: 'Show love to a video',
          ),
          _CommunityTip(
            icon: Icons.mode_comment_outlined,
            text: 'Start a conversation',
          ),
          _CommunityTip(
            icon: Icons.video_call_outlined,
            text: 'Post your first moment',
          ),
          Spacer(),
          Text(
            'A good place for good people.',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _CommunityTip extends StatelessWidget {
  const _CommunityTip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, color: aqua, size: 19),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _FeedLoading extends StatelessWidget {
  const _FeedLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: hotPink));
  }
}

class _FeedMessage extends StatelessWidget {
  const _FeedMessage({
    required this.icon,
    required this.title,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: aqua),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, height: 1.5),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(backgroundColor: hotPink),
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showComments(
  BuildContext context,
  VideoPost post,
  User currentUser,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: panel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _CommentsSheet(post: post, currentUser: currentUser),
  );
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.post, required this.currentUser});

  final VideoPost post;
  final User currentUser;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _input = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_input.text.trim().isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await SocialRepository.instance.addComment(
        videoId: widget.post.id,
        author: widget.currentUser,
        text: _input.text,
      );
      _input.clear();
    } on FirebaseException catch (error) {
      if (mounted) _showError(context, error.message ?? error.code);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: 560,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Text(
                    'Comments',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFF33333C)),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: SocialRepository.instance.comments(widget.post.id),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text(snapshot.error.toString()));
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: hotPink),
                    );
                  }
                  final comments = snapshot.data!.docs;
                  if (comments.isEmpty) {
                    return const Center(
                      child: Text(
                        'Start the conversation.',
                        style: TextStyle(color: Colors.white60),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(18),
                    itemCount: comments.length,
                    itemBuilder: (context, index) {
                      final data = comments[index].data();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              child: Text(
                                (data['displayName'] as String? ?? 'C')
                                    .characters
                                    .first
                                    .toUpperCase(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['displayName'] as String? ?? 'Creator',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(data['text'] as String? ?? ''),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Add a comment...',
                        counterText: '',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    style: IconButton.styleFrom(backgroundColor: hotPink),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _runAction(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } on FirebaseException catch (error) {
    if (context.mounted) _showError(context, error.message ?? error.code);
  }
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

String _formatCount(int count) {
  if (count < 1000) return '$count';
  if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
  return '${(count / 1000000).toStringAsFixed(1)}M';
}

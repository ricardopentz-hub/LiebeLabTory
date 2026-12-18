import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/feed_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/upload_screen.dart';

const ink = Color(0xFF101014);
const panel = Color(0xFF19191F);
const hotPink = Color(0xFFFF3F68);
const aqua = Color(0xFF38E8DE);

class SocialVideoApp extends StatelessWidget {
  const SocialVideoApp({super.key, this.startupMessage});

  final String? startupMessage;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: hotPink,
      brightness: Brightness.dark,
      surface: panel,
    );

    return MaterialApp(
      title: 'Loop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: ink,
        appBarTheme: const AppBarTheme(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: panel,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF222229),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF33333D)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: hotPink, width: 1.5),
          ),
        ),
      ),
      home: startupMessage == null
          ? const _AuthGate()
          : _StartupNotice(message: startupMessage!),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupNotice(message: 'Authentication error: ${snapshot.error}');
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: hotPink)),
          );
        }
        final user = snapshot.data;
        return user == null
            ? const AuthScreen()
            : _UserProfileGate(user: user);
      },
    );
  }
}

class _UserProfileGate extends StatelessWidget {
  const _UserProfileGate({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupNotice(
            message: 'Your profile could not load: ${snapshot.error}',
          );
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: hotPink),
                  SizedBox(height: 14),
                  Text('Setting up your account...'),
                ],
              ),
            ),
          );
        }
        return AppShell(user: user);
      },
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.user});

  final User user;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  String? _profileUserId;

  void _select(int index) => setState(() {
        _selectedIndex = index;
        if (index == 3) _profileUserId = widget.user.uid;
      });

  void _openProfile(String uid) {
    setState(() {
      _profileUserId = uid;
      _selectedIndex = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedScreen(
        isActive: _selectedIndex == 0,
        onUpload: () => _select(2),
        onProfileTap: _openProfile,
        onForYou: () => _select(0),
        onFollowing: () => _select(1),
      ),
      FeedScreen(
        followingOnly: true,
        isActive: _selectedIndex == 1,
        onUpload: () => _select(2),
        onProfileTap: _openProfile,
        onForYou: () => _select(0),
        onFollowing: () => _select(1),
      ),
      UploadScreen(user: widget.user),
      ProfileScreen(
        userId: _profileUserId ?? widget.user.uid,
        currentUser: widget.user,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 900;
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (desktop)
                  _DesktopNavigation(
                    selectedIndex: _selectedIndex,
                    onSelect: _select,
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: desktop
              ? null
              : _MobileNavigation(
                  selectedIndex: _selectedIndex,
                  onSelect: _select,
                ),
        );
      },
    );
  }
}

class _DesktopNavigation extends StatelessWidget {
  const _DesktopNavigation({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 228,
      padding: const EdgeInsets.fromLTRB(22, 24, 16, 20),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: Color(0xFF292930))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Brand(),
          const SizedBox(height: 42),
          _NavButton(
            icon: Icons.home_rounded,
            label: 'For you',
            selected: selectedIndex == 0,
            onTap: () => onSelect(0),
          ),
          _NavButton(
            icon: Icons.people_alt_rounded,
            label: 'Following',
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
          const SizedBox(height: 10),
          _NavButton(
            icon: Icons.add_box_outlined,
            label: 'Upload video',
            selected: selectedIndex == 2,
            onTap: () => onSelect(2),
            accent: true,
          ),
          _NavButton(
            icon: Icons.account_circle_outlined,
            label: 'Profile',
            selected: selectedIndex == 3,
            onTap: () => onSelect(3),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF2A222E), Color(0xFF20252C)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.bolt_rounded, color: aqua),
                SizedBox(height: 8),
                Text(
                  'Your next moment starts here.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  'Share something real with the Loop community.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileNavigation extends StatelessWidget {
  const _MobileNavigation({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelect,
      backgroundColor: panel,
      indicatorColor: hotPink.withValues(alpha: 0.18),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_rounded), label: 'For you'),
        NavigationDestination(
          icon: Icon(Icons.people_alt_rounded),
          label: 'Following',
        ),
        NavigationDestination(
          icon: Icon(Icons.add_box_outlined),
          label: 'Upload',
        ),
        NavigationDestination(
          icon: Icon(Icons.account_circle_outlined),
          label: 'Profile',
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected || accent ? hotPink : Colors.white70;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        onTap: onTap,
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: selected,
        selectedTileColor: const Color(0xFF28232B),
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(
            color: selected || accent ? Colors.white : Colors.white70,
            fontWeight: selected || accent ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: hotPink,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
        ),
        const SizedBox(width: 10),
        const Text(
          'loop',
          style: TextStyle(
            fontSize: 27,
            letterSpacing: -1.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _StartupNotice extends StatelessWidget {
  const _StartupNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _Brand(),
                const SizedBox(height: 28),
                const Icon(Icons.cloud_off_rounded, size: 44, color: aqua),
                const SizedBox(height: 18),
                const Text(
                  'Connect your Firebase project',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Setup steps are in README.md',
                  style: TextStyle(color: aqua, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

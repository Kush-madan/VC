import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/firestore_repository.dart';
import 'firebase_options.dart';
import 'providers/opportunity_provider.dart';
import 'providers/user_provider.dart';
import 'providers/experience_provider.dart';
import 'providers/message_provider.dart';
import 'providers/hour_request_provider.dart';
import 'providers/nonprofit_provider.dart';
import 'services/connectivity_service.dart';
import 'widgets/offline_banner.dart';
import 'screens/home_screen.dart';
import 'screens/my_volunteer_screen.dart';
import 'screens/experiences_screen.dart';
import 'screens/inbox_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/cause_compass_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/local_welcome_screen.dart';
import 'screens/ai_team_screen.dart';
import 'screens/volunteer_ai_chat_screen.dart';
import 'providers/team_formation_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));

  FirestoreRepository? firestoreRepo;
  if (kUseFirebase) {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    firestoreRepo = FirestoreRepository();
  }

  // Pre-load persisted user state before the widget tree is built
  final userProvider = UserProvider();
  await userProvider.loadFromPrefs();
  runApp(VolunteerConnectApp(
      userProvider: userProvider, firestoreRepo: firestoreRepo));
}

class VolunteerConnectApp extends StatelessWidget {
  final UserProvider userProvider;
  final FirestoreRepository? firestoreRepo;
  const VolunteerConnectApp(
      {super.key, required this.userProvider, this.firestoreRepo});

  @override
  Widget build(BuildContext context) {
    final repo = firestoreRepo;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => OpportunityProvider(repo: repo)),
        ChangeNotifierProvider.value(value: userProvider),
        ChangeNotifierProvider(
            create: (_) => ExperienceProvider(repo: repo)),
        ChangeNotifierProvider(
            create: (_) => MessageProvider(repo: repo)),
        ChangeNotifierProvider(
            create: (_) => HourRequestProvider(repo: repo)),
        ChangeNotifierProvider(create: (_) => NonprofitProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
        ChangeNotifierProvider(create: (_) => TeamFormationProvider()),
        if (kUseFirebase && repo != null)
          Provider<FirestoreRepository>.value(value: repo),
        if (kUseFirebase) Provider(create: (_) => AuthRepository()),
      ],
      child: MaterialApp(
        title: 'Volunteer Connect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: kUseFirebase ? const _FirebaseAuthGate() : const _LocalGate(),
      ),
    );
  }
}

// ── Firebase auth gate ────────────────────────────────────────────────────────
class _FirebaseAuthGate extends StatelessWidget {
  const _FirebaseAuthGate();

  @override
  Widget build(BuildContext context) {
    final authRepo = context.read<AuthRepository>();
    return StreamBuilder(
      stream: authRepo.authStateChanges,
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        // Firebase user signed in — wire up Firestore-backed providers
        if (snapshot.hasData) {
          final fbUser = snapshot.data!;
          final email = fbUser.email ?? '';

          // Wire providers to this user's data (idempotent — safe to call on rebuild)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!ctx.mounted) return;
            final firestoreRepo =
                ctx.read<FirestoreRepository?>();
            if (firestoreRepo != null) {
              ctx.read<UserProvider>()
                  .setFirebaseUser(fbUser.uid, firestoreRepo,
                      email: fbUser.email ?? '');
              // Admin sees ALL hour requests; regular users see only their own
              final isAdmin = ctx.read<UserProvider>().isAdmin;
              if (isAdmin) {
                ctx.read<HourRequestProvider>().listenAll();
              } else {
                ctx.read<HourRequestProvider>().listenForUser(email);
              }
            }
            ctx.read<ExperienceProvider>().setCurrentUser(email);
            ctx.read<MessageProvider>().setUser(email);
          });

          return Consumer<UserProvider>(
            builder: (_, user, _) =>
                user.compassDone ? const MainShell() : const CauseCompassScreen(),
          );
        }

        // No Firebase user — show the same beautiful welcome screen
        return Consumer<UserProvider>(
          builder: (_, user, _) {
            if (!user.localAuthDone) return const LocalWelcomeScreen();
            if (user.isAdmin || user.compassDone) return const MainShell();
            return const CauseCompassScreen();
          },
        );
      },
    );
  }
}

// ── Local / demo auth gate ────────────────────────────────────────────────────
class _LocalGate extends StatelessWidget {
  const _LocalGate();

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (_, user, _) {
        if (!user.localAuthDone) return const LocalWelcomeScreen();
        // Admin bypasses cause compass — goes straight to regular shell
        // (which gains an extra Approvals tab when isAdmin is true)
        if (!user.compassDone && !user.isAdmin) return const CauseCompassScreen();
        return const MainShell();
      },
    );
  }
}

// ── Main shell ────────────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Screens that never need to be recreated each build — hoisted to avoid
  // unnecessary widget-tree diffing on every provider change.
  late final _profileScreen = ProfileScreen(
    onToggleOffline: () => context.read<ConnectivityService>().toggle(),
  );

  static const _staticScreens = [
    HomeScreen(),
    MyVolunteerScreen(),
    ExperiencesScreen(),
    InboxScreen(),
    AITeamScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // context.select limits rebuilds to only when the specific field changes.
    final unread =
        context.select<MessageProvider, int>((p) => p.unreadCount);
    final points = context.select<UserProvider, int>((u) => u.points);
    final isAdmin = context.select<UserProvider, bool>((u) => u.isAdmin);
    final pendingApprovals =
        context.select<HourRequestProvider, int>((p) => p.pendingCount);

    final titles = [
      'Explore',
      'My Hours',
      'Stories',
      'Messages',
      'AI Teams',
      'Profile',
      if (isAdmin) 'Admin Panel',
    ];

    final screens = [
      ..._staticScreens,
      _profileScreen,
      if (isAdmin) const AdminTabContent(),
    ];

    final safeIndex = _currentIndex.clamp(0, screens.length - 1);

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: _AppBar(
          title: titles[safeIndex],
          currentIndex: safeIndex,
          points: points,
          onNotifications: () => _showNotifications(context),
        ),
      ),
      body: OfflineBanner(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.03, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                  parent: animation, curve: Curves.easeOut)),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(safeIndex),
            child: screens[safeIndex],
          ),
        ),
      ),
      floatingActionButton: _AIChatFab(visible: safeIndex == 0),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _VCBottomNav(
        selectedIndex: safeIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        unreadCount: unread,
        isAdmin: isAdmin,
        pendingApprovals: pendingApprovals,
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Gradient header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2E1065), Color(0xFF5B21B6), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
              ),
              child: Row(children: [
                const Icon(Icons.notifications_rounded, color: Colors.white, size: 22),
                const SizedBox(width: AppTheme.sm),
                Text('Notifications', style: AppTheme.titleLarge.copyWith(color: Colors.white)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: const Text('4 new',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.lg),
              child: Column(
                children: [
                  _notifTile(
                    Icons.event_available_rounded,
                    'Food Bank Drive this Saturday',
                    '8 spots remaining — sign up now!',
                    AppTheme.warning,
                    onTap: () { Navigator.pop(context); setState(() => _currentIndex = 0); },
                  ),
                  _notifTile(
                    Icons.check_circle_rounded,
                    'Registration confirmed',
                    'You\'re signed up for Beach Cleanup on May 15',
                    AppTheme.primary,
                    onTap: () { Navigator.pop(context); setState(() => _currentIndex = 1); },
                  ),
                  _notifTile(
                    Icons.chat_bubble_rounded,
                    'New message from Sarah Chen',
                    'Food Bank Distribution Drive',
                    AppTheme.info,
                    onTap: () { Navigator.pop(context); setState(() => _currentIndex = 3); },
                  ),
                  _notifTile(
                    Icons.favorite_rounded,
                    'Your story got 5 new likes',
                    'The community loves your experience!',
                    AppTheme.rose,
                    onTap: () { Navigator.pop(context); setState(() => _currentIndex = 2); },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notifTile(IconData icon, String title, String subtitle, Color color,
      {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 8, offset: const Offset(0, 3),
                )],
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTheme.titleMedium),
                  Text(subtitle, style: AppTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textHint),
          ],
        ),
      ),
    );
  }
}

// ── Custom App Bar ────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final String title;
  final int currentIndex;
  final int points;
  final VoidCallback onNotifications;

  const _AppBar({
    required this.title,
    required this.currentIndex,
    required this.points,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surface,
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 18,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                      begin: const Offset(0, 0.2), end: Offset.zero)
                  .animate(anim),
              child: child,
            ),
          ),
          child: Text(
            title,
            key: ValueKey(title),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary, letterSpacing: -0.2,
            ),
          ),
        ),
        actions: [
          // Points pill
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.20)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events_rounded,
                    size: 14, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text('$points',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    )),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Bell button
          Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                onTap: onNotifications,
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.notifications_outlined,
                      size: 18, color: AppTheme.textPrimary),
                ),
              ),
              Positioned(
                top: 6, right: 6,
                child: Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.surface, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
        ],
      ),
    );
  }
}

// ── Custom Animated Bottom Navigation ─────────────────────────────────────────
class _VCBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final int unreadCount;
  final bool isAdmin;
  final int pendingApprovals;

  const _VCBottomNav({
    required this.selectedIndex,
    required this.onTap,
    required this.unreadCount,
    this.isAdmin = false,
    this.pendingApprovals = 0,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(icon: Icons.explore_outlined, activeIcon: Icons.explore, label: 'Explore'),
      _NavItem(icon: Icons.access_time_outlined, activeIcon: Icons.access_time_rounded, label: 'Hours'),
      _NavItem(icon: Icons.people_outline, activeIcon: Icons.people_rounded, label: 'Stories'),
      _NavItem(icon: Icons.chat_bubble_outline, activeIcon: Icons.chat_bubble_rounded, label: 'Messages', badge: unreadCount),
      _NavItem(icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome_rounded, label: 'AI Teams'),
      _NavItem(icon: Icons.person_outline, activeIcon: Icons.person_rounded, label: 'Profile'),
      if (isAdmin)
        _NavItem(
          icon: Icons.admin_panel_settings_outlined,
          activeIcon: Icons.admin_panel_settings_rounded,
          label: 'Admin',
          badge: pendingApprovals,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        border: Border(top: BorderSide(color: AppTheme.divider, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            children: List.generate(
              items.length,
              (i) => Expanded(
                child: _NavButton(
                  item: items[i],
                  isSelected: i == selectedIndex,
                  onTap: () => onTap(i),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon, activeIcon;
  final String label;
  final int badge;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge = 0,
  });
}

class _NavButton extends StatefulWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;
  const _NavButton(
      {required this.item, required this.isSelected, required this.onTap});

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _bounce = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 0.92), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(_NavButton old) {
    super.didUpdateWidget(old);
    if (widget.isSelected && !old.isSelected) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bounce,
            builder: (_, child) => Transform.scale(
              scale: selected ? _bounce.value : 1.0,
              child: child,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Active pill behind selected icon
                if (selected)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 52,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                  decoration: BoxDecoration(
                    color: selected ? Colors.transparent : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: widget.item.badge > 0
                      ? Badge(
                          label: Text('${widget.item.badge}',
                              style: const TextStyle(fontSize: 10)),
                          child: _NavIcon(item: widget.item, selected: selected),
                        )
                      : _NavIcon(item: widget.item, selected: selected),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? AppTheme.primary : AppTheme.textHint,
              letterSpacing: 0,
              height: 1.2,
            ),
            child: Text(widget.item.label),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  const _NavIcon({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: Icon(
        selected ? item.activeIcon : item.icon,
        key: ValueKey(selected),
        size: 22,
        color: selected ? AppTheme.primary : AppTheme.textHint,
      ),
    );
  }
}

// ── Volunteer Connect AI floating chat button ──────────────────────────────────

class _AIChatFab extends StatefulWidget {
  final bool visible;
  const _AIChatFab({required this.visible});

  @override
  State<_AIChatFab> createState() => _AIChatFabState();
}

class _AIChatFabState extends State<_AIChatFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);

    if (widget.visible) _ctrl.forward();
  }

  @override
  void didUpdateWidget(_AIChatFab old) {
    super.didUpdateWidget(old);
    if (widget.visible != old.visible) {
      widget.visible ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (_, anim, _) => FadeTransition(
                  opacity: anim,
                  child: const VolunteerAIChatScreen(),
                ),
                transitionDuration: const Duration(milliseconds: 350),
              ),
            );
          },
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.support_agent_rounded,
                    color: Colors.white, size: 26),
                // Online dot
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.primary, width: 1.5),
                    ),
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

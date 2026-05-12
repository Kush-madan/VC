import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/app_config.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/auth_repository.dart';
import '../providers/user_provider.dart';
import '../services/connectivity_service.dart';
import '../widgets/vc_blob_bg.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_button.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback? onToggleOffline;
  const ProfileScreen({super.key, this.onToggleOffline});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    return SingleChildScrollView(
      child: Column(
        children: [
          _ProfileHero(user: user),
          // Stats strip overlaps the hero with negative margin (matches design)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.md),
            child: Transform.translate(
              offset: const Offset(0, -28),
              child: VCCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  child: Row(children: [
                    _HeroStat(user.totalHours.toStringAsFixed(0), 'Hours'),
                    Container(width: 1, height: 32, color: AppTheme.divider),
                    _HeroStat(user.totalEvents.toString(), 'Events'),
                    Container(width: 1, height: 32, color: AppTheme.divider),
                    _HeroStat(user.points.toString(), 'Points'),
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.md, 0, AppTheme.md, AppTheme.md),
            child: Column(
              children: [
                _RankProgressCard(
                  rank: user.rank, rankIcon: user.rankIcon, points: user.points,
                  nextRank: user.nextRankName, nextRankPoints: user.nextRankPoints,
                  progress: user.rankProgress,
                ),
                const SizedBox(height: AppTheme.md),
                _StreakRow(streak: user.currentStreak),
                const SizedBox(height: AppTheme.lg),
                _PointsBreakdown(
                  hourPts: (user.totalHours * 15).toInt(),
                  eventPts: user.registeredIds.length * 20,
                  totalPts: user.points,
                ),
                const SizedBox(height: AppTheme.lg),
                _HoursChart(totalHours: user.totalHours),
                const SizedBox(height: AppTheme.lg),
                _BadgesSection(earned: user.earnedBadges, locked: user.lockedBadges),
                const SizedBox(height: AppTheme.lg),
                _ActionsSection(onToggleOffline: onToggleOffline),
                const SizedBox(height: AppTheme.md),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Full-bleed profile hero ───────────────────────────────────────────────────
class _ProfileHero extends StatelessWidget {
  final UserProvider user;
  const _ProfileHero({required this.user});

  @override
  Widget build(BuildContext context) {
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : 'V';

    return SizedBox(
      height: 230,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Same animated blob background as the login/welcome screen
          const VCBlobBg(),

          // Center-aligned profile content
          SafeArea(
            bottom: false,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar circle — centered
                Container(
                  width: 88, height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B5EFF), Color(0xFF8B8FFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: Colors.white, width: 3.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF5B5EFF).withValues(alpha: 0.50),
                        blurRadius: 24, spreadRadius: 2, offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 38, color: Colors.white, fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Name — centered
                Text(
                  user.name.isNotEmpty ? user.name : 'Volunteer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800,
                    color: Colors.white, letterSpacing: -0.5,
                    shadows: [
                      Shadow(
                        offset: const Offset(0, 2),
                        blurRadius: 8,
                        color: const Color(0xFF2E1065).withValues(alpha: 0.6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Rank + Level badge — centered
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(user.rankIcon, size: 13, color: Colors.white.withValues(alpha: 0.85)),
                          const SizedBox(width: 5),
                          Text(
                            user.rank,
                            style: const TextStyle(
                              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 7),
                            width: 3, height: 3,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white54,
                            ),
                          ),
                          Text(
                            'Lv. ${(user.points ~/ 100) + 1}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontSize: 11, fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatefulWidget {
  final String value, label;
  const _HeroStat(this.value, this.label);

  @override
  State<_HeroStat> createState() => _HeroStatState();
}

class _HeroStatState extends State<_HeroStat>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    final target = double.tryParse(widget.value) ?? 0.0;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _anim = Tween<double>(begin: 0, end: target).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    // Small delay so the animation plays after the profile page slides in
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void didUpdateWidget(_HeroStat old) {
    super.didUpdateWidget(old);
    // Re-animate if the value changes (e.g. after logging hours)
    final newTarget = double.tryParse(widget.value) ?? 0.0;
    final oldTarget = double.tryParse(old.value) ?? 0.0;
    if (newTarget != oldTarget) {
      _anim = Tween<double>(begin: oldTarget, end: newTarget).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
      );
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
    return Expanded(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) {
          final display = _anim.value.toStringAsFixed(0);
          return Column(children: [
            Text(
              display,
              style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary,
              ),
            ),
            Text(
              widget.label,
              style: const TextStyle(fontSize: 10.5, color: AppTheme.textHint),
            ),
          ]);
        },
      ),
    );
  }
}

// ── Rank progress card ────────────────────────────────────────────────────────
class _RankProgressCard extends StatelessWidget {
  final String rank, nextRank;
  final IconData rankIcon;
  final int points, nextRankPoints;
  final double progress;
  const _RankProgressCard({
    required this.rank, required this.rankIcon, required this.points,
    required this.nextRank, required this.nextRankPoints, required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final isMaxRank = rank == 'Legend';
    final gradColors = AppTheme.rankGradients[rank] ??
        [AppTheme.primary, AppTheme.primaryLight];

    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradColors, begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.coloredShadow(gradColors[0]),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(rankIcon, size: 30, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMaxRank ? 'Maximum Rank Achieved!' : 'Next: $nextRank',
                      style: const TextStyle(
                        color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      isMaxRank ? 'You have reached Legend status!' : '$points / $nextRankPoints points',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: AppTheme.glassDecoration(
                    color: Colors.white, opacity: 0.2, borderOpacity: 0.3, radius: 10),
                child: Text('$points pts', style: const TextStyle(
                  color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900,
                )),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress, minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isMaxRank
                    ? 'You are at the top!'
                    : '${nextRankPoints - points} pts to unlock $nextRank',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Streak row ────────────────────────────────────────────────────────────────
class _StreakRow extends StatelessWidget {
  final int streak;
  const _StreakRow({required this.streak});

  @override
  Widget build(BuildContext context) {
    final hasStreak = streak > 0;
    final streakIcon = !hasStreak ? Icons.bedtime_outlined : (streak >= 4 ? Icons.local_fire_department_outlined : Icons.bolt_rounded);
    final label = !hasStreak ? 'Log hours to start a streak!' : '$streak-week streak';
    final color = hasStreak ? AppTheme.warning : AppTheme.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: AppTheme.sm + 2),
      decoration: BoxDecoration(
        color: hasStreak ? AppTheme.warning.withValues(alpha: 0.08) : AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: hasStreak ? AppTheme.warning.withValues(alpha: 0.3) : AppTheme.divider,
        ),
      ),
      child: Row(
        children: [
          Icon(streakIcon, size: 24, color: color),
          const SizedBox(width: AppTheme.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.w700,
              )),
              if (hasStreak)
                Text('Keep it up — you\'re on a roll!', style: AppTheme.labelSmall),
            ],
          ),
          const Spacer(),
          if (hasStreak)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                border: Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
              ),
              child: Text('$streak wks', style: AppTheme.labelSmall.copyWith(
                color: AppTheme.accentDark, fontWeight: FontWeight.w800,
              )),
            ),
        ],
      ),
    );
  }
}

// ── Points breakdown — matches design (Volunteering, Streaks, Stories) ─────────
class _PointsBreakdown extends StatelessWidget {
  final int hourPts, eventPts, totalPts;
  const _PointsBreakdown({required this.hourPts, required this.eventPts, required this.totalPts});

  @override
  Widget build(BuildContext context) {
    final bonusPts = (totalPts - hourPts - eventPts).clamp(0, totalPts);
    final items = [
      ('Volunteering', hourPts, AppTheme.primary),
      ('Streaks', bonusPts, AppTheme.warning),
      ('Stories', eventPts, AppTheme.rose),
    ];

    return VCCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.stars_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: AppTheme.sm),
            Text('Points Breakdown', style: AppTheme.titleLarge),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: Text('$totalPts pts', style: const TextStyle(
                color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900,
              )),
            ),
          ]),
          const SizedBox(height: AppTheme.md),
          ...items.map((item) => _PointsBar(
            label: item.$1, pts: item.$2, total: totalPts, color: item.$3,
          )),
        ],
      ),
    );
  }
}

class _PointsBar extends StatelessWidget {
  final String label;
  final int pts, total;
  final Color color;
  const _PointsBar({required this.label, required this.pts, required this.total, required this.color});

  @override
  Widget build(BuildContext context) {
    final frac = total == 0 ? 0.0 : (pts / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppTheme.bodyMedium)),
              Text('+$pts', style: AppTheme.titleMedium.copyWith(color: color, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: frac, minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Badges section ────────────────────────────────────────────────────────────
class _BadgesSection extends StatelessWidget {
  final List<BadgeInfo> earned;
  final List<BadgeInfo> locked;
  const _BadgesSection({required this.earned, required this.locked});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: AppTheme.sm),
          Text('Badges', style: AppTheme.titleLarge),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Text('${earned.length} earned', style: AppTheme.labelSmall.copyWith(
              color: AppTheme.primary, fontWeight: FontWeight.w700,
            )),
          ),
        ]),
        const SizedBox(height: AppTheme.md),
        if (earned.isEmpty)
          VCCard(
            child: Row(children: [
              Icon(Icons.emoji_events_outlined, color: AppTheme.textHint, size: 30),
              const SizedBox(width: AppTheme.md),
              Expanded(child: Text(
                'Complete your first volunteer activity to earn badges!',
                style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
              )),
            ]),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: AppTheme.sm,
              mainAxisSpacing: AppTheme.sm,
              childAspectRatio: 1.1,
            ),
            itemCount: earned.length,
            itemBuilder: (_, i) => _BadgeCard(badge: earned[i], isLocked: false),
          ),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: AppTheme.lg),
          Row(children: [
            const Icon(Icons.lock_outline, color: AppTheme.textHint, size: 16),
            const SizedBox(width: 6),
            Text('Next to Unlock', style: AppTheme.titleMedium.copyWith(color: AppTheme.textSecondary)),
          ]),
          const SizedBox(height: AppTheme.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: AppTheme.sm,
              mainAxisSpacing: AppTheme.sm,
              childAspectRatio: 1.1,
            ),
            itemCount: locked.length,
            itemBuilder: (_, i) => _BadgeCard(badge: locked[i], isLocked: true),
          ),
        ],
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  final BadgeInfo badge;
  final bool isLocked;
  const _BadgeCard({required this.badge, required this.isLocked});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: badge.description,
      child: AnimatedOpacity(
        opacity: isLocked ? 0.45 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: AppTheme.sm + 2),
          decoration: BoxDecoration(
            gradient: isLocked
                ? const LinearGradient(colors: [Color(0xFFE0E0E0), Color(0xFFBDBDBD)])
                : LinearGradient(colors: badge.gradientColors),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: isLocked
                ? []
                : [BoxShadow(
                    color: badge.gradientColors.first.withValues(alpha: 0.3),
                    blurRadius: 8, offset: const Offset(0, 3),
                  )],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(isLocked ? Icons.lock_rounded : badge.icon, size: 20, color: Colors.white),
              const SizedBox(height: 4),
              Text(
                badge.name, textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700, fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Actions section ───────────────────────────────────────────────────────────
class _ActionsSection extends StatelessWidget {
  final VoidCallback? onToggleOffline;
  const _ActionsSection({this.onToggleOffline});

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityService>().isOnline;
    return Column(
      children: [
        VCButton(
          label: 'Edit Profile',
          icon: Icons.edit_outlined,
          variant: VCButtonVariant.outline,
          fullWidth: true,
          onPressed: () => _showEditDialog(context),
        ),
        const SizedBox(height: AppTheme.sm),
        // Data persistence indicator
        VCCard(
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF2DD4BF)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.save_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Data Saved Locally', style: AppTheme.titleMedium),
                    Text('Hours, registrations & profile persist across sessions.',
                        style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.successLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Text('ON', style: TextStyle(color: AppTheme.success, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.sm),
        VCCard(
          padding: EdgeInsets.zero,
          onTap: onToggleOffline,
          child: ListTile(
            leading: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: (isOnline ? AppTheme.success : AppTheme.error).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isOnline ? Icons.wifi : Icons.wifi_off_outlined,
                color: isOnline ? AppTheme.success : AppTheme.error,
                size: 20,
              ),
            ),
            title: Text(isOnline ? 'Online' : 'Offline Mode',
                style: AppTheme.titleMedium),
            subtitle: Text('Tap to simulate offline',
                style: AppTheme.bodyMedium),
            trailing: Switch(
              value: !isOnline,
              onChanged: (_) => onToggleOffline?.call(),
              activeThumbColor: AppTheme.error,
              activeTrackColor: AppTheme.error.withValues(alpha: 0.3),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.sm),
        VCButton(
          label: 'Sign Out',
          icon: Icons.logout_rounded,
          variant: VCButtonVariant.outline,
          fullWidth: true,
          onPressed: () => _confirmSignOut(context),
        ),
      ],
    );
  }

  void _showEditDialog(BuildContext context) {
    final user = context.read<UserProvider>();
    final nameCtrl = TextEditingController(text: user.name);
    final emailCtrl = TextEditingController(text: user.email);
    String? nameError, emailError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(children: [
              const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
              const SizedBox(width: AppTheme.sm),
              Text('Edit Profile', style: AppTheme.titleLarge.copyWith(color: Colors.white)),
            ]),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: nameError,
                ),
              ),
              const SizedBox(height: AppTheme.md),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: emailError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary, foregroundColor: Colors.white,
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final email = emailCtrl.text.trim();
                final emailValid = RegExp(
                    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$')
                    .hasMatch(email);
                setState(() {
                  nameError = name.length < 2 ? 'Name is too short' : null;
                  emailError = !emailValid ? 'Enter a valid email' : null;
                });
                if (nameError == null && emailError == null) {
                  context.read<UserProvider>().updateProfile(name, email);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out?'),
        content: const Text('Your data is saved locally and will be available when you sign back in with the same credentials.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error, foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              // Sign out from Firebase first so the auth stream clears
              if (kUseFirebase) {
                try {
                  await context.read<AuthRepository>().signOut();
                } catch (_) {}
              }
              // Clear local state (notifies listeners → navigates to welcome screen)
              if (context.mounted) {
                context.read<UserProvider>().signOut();
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

// ── Community Service Hours Chart ─────────────────────────────────────────────
class _HoursChart extends StatelessWidget {
  final double totalHours;
  const _HoursChart({required this.totalHours});

  @override
  Widget build(BuildContext context) {
    // Create sample data for the chart (weekly breakdown)
    final weeklyHours = [
      (day: 'Mon', hours: (totalHours * 0.15).toInt()),
      (day: 'Tue', hours: (totalHours * 0.12).toInt()),
      (day: 'Wed', hours: (totalHours * 0.18).toInt()),
      (day: 'Thu', hours: (totalHours * 0.14).toInt()),
      (day: 'Fri', hours: (totalHours * 0.22).toInt()),
      (day: 'Sat', hours: (totalHours * 0.11).toInt()),
      (day: 'Sun', hours: (totalHours * 0.08).toInt()),
    ];

    return VCCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: AppTheme.sm),
            Text('Community Service Insights', style: AppTheme.titleLarge),
          ]),
          const SizedBox(height: AppTheme.lg),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: [
                  for (int i = 0; i < weeklyHours.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: weeklyHours[i].hours.toDouble(),
                          color: _getColorForDay(i),
                          width: 12,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                ],
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          weeklyHours[value.toInt()].day,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}h',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawHorizontalLine: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: AppTheme.divider,
                      strokeWidth: 0.8,
                    );
                  },
                ),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppTheme.surface,
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.toInt()}h\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        children: [
                          TextSpan(
                            text: weeklyHours[groupIndex].day,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.lg),
          Row(
            children: [
              Expanded(
                child: _HoursStat(
                  value: totalHours.toStringAsFixed(1),
                  label: 'Total Hours',
                  icon: Icons.access_time_filled_rounded,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: AppTheme.md),
              Expanded(
                child: _HoursStat(
                  value: (totalHours ~/ 24).toString(),
                  label: 'Full Days',
                  icon: Icons.calendar_today_rounded,
                  color: AppTheme.warning,
                ),
              ),
              const SizedBox(width: AppTheme.md),
              Expanded(
                child: _HoursStat(
                  value: (totalHours / 7).toStringAsFixed(1),
                  label: 'Per Week Avg',
                  icon: Icons.trending_up_rounded,
                  color: AppTheme.rose,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getColorForDay(int index) {
    final colors = [
      AppTheme.primary,
      const Color(0xFF5B5EFF),
      const Color(0xFF8B8FFF),
      AppTheme.accentLight,
      AppTheme.warning,
      const Color(0xFFEC4899),
      AppTheme.rose,
    ];
    return colors[index % colors.length];
  }
}

class _HoursStat extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;

  const _HoursStat({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

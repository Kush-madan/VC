import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/volunteer_team.dart';
import '../models/team_member_role.dart';

/// Animated team card for the VolunteerSync AI feature.
///
/// Animations:
///   • Fade-in + slide-up entrance (stagger via [delay])
///   • Animated compatibility progress bar
///   • Role badge pulse on first appear
///   • Smooth expand / collapse for member list
class TeamCard extends StatefulWidget {
  final VolunteerTeam team;
  final Duration delay;

  const TeamCard({
    super.key,
    required this.team,
    this.delay = Duration.zero,
  });

  @override
  State<TeamCard> createState() => _TeamCardState();
}

class _TeamCardState extends State<TeamCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  late Animation<double> _progressBar;

  bool _expanded = false;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      ),
    );

    _progressBar = Tween<double>(
      begin: 0,
      end: widget.team.compatibilityScore / 100,
    ).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // Start after [delay] to stagger multiple cards
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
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
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTheme.md),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: AppTheme.divider.withValues(alpha: 0.8),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                _buildCompatibilityBar(),
                _buildReasoning(),
                _buildRoleBadges(),
                _buildExpandToggle(),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: _buildMemberList(),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 350),
                  sizeCurve: Curves.easeInOut,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header: team name + compatibility score ─────────────────────────────────

  Widget _buildHeader() {
    final score = widget.team.compatibilityScore;
    final scoreColor = _scoreColor(score);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.sm),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.08),
            AppTheme.primaryLight.withValues(alpha: 0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          // Team icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Icons.group_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: AppTheme.sm),
          // Team name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.team.teamName,
                  style: AppTheme.titleMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${widget.team.memberCount} members',
                  style: AppTheme.labelSmall,
                ),
              ],
            ),
          ),
          // Compatibility score pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scoreColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              border: Border.all(
                color: scoreColor.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 12, color: scoreColor),
                const SizedBox(width: 4),
                Text(
                  '$score%',
                  style: AppTheme.labelMedium.copyWith(
                    color: scoreColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Animated progress bar ───────────────────────────────────────────────────

  Widget _buildCompatibilityBar() {
    final score = widget.team.compatibilityScore;
    final scoreColor = _scoreColor(score);
    final label = _scoreLabel(score);

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Compatibility',
                style: AppTheme.labelSmall.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                label,
                style: AppTheme.labelSmall.copyWith(
                  color: scoreColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            child: Container(
              height: 6,
              color: scoreColor.withValues(alpha: 0.12),
              child: AnimatedBuilder(
                animation: _progressBar,
                builder: (_, __) => FractionallySizedBox(
                  widthFactor: _progressBar.value,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scoreColor.withValues(alpha: 0.7), scoreColor],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── AI Reasoning ────────────────────────────────────────────────────────────

  Widget _buildReasoning() {
    if (widget.team.generatedReasoning.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.sm),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline_rounded,
                size: 14, color: AppTheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                widget.team.generatedReasoning,
                style: AppTheme.bodyMedium.copyWith(fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Role badges ─────────────────────────────────────────────────────────────

  Widget _buildRoleBadges() {
    final roles = widget.team.members
        .map((m) => m.role)
        .toSet()
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: roles.map((role) => _RoleBadge(role: role)).toList(),
      ),
    );
  }

  // ── Expand toggle ───────────────────────────────────────────────────────────

  Widget _buildExpandToggle() {
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.sm),
        child: Row(
          children: [
            Text(
              _expanded ? 'Hide Members' : 'View Members',
              style: AppTheme.labelMedium.copyWith(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Member list ─────────────────────────────────────────────────────────────

  Widget _buildMemberList() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.md, 0, AppTheme.md, AppTheme.md),
      child: Column(
        children: [
          const Divider(height: 1, thickness: 0.8),
          const SizedBox(height: AppTheme.sm),
          ...widget.team.members.map((m) => _MemberRow(member: m)),
        ],
      ),
    );
  }

  // ── Score helpers ───────────────────────────────────────────────────────────

  static Color _scoreColor(int score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 75) return AppTheme.primary;
    if (score >= 60) return AppTheme.warning;
    return AppTheme.error;
  }

  static String _scoreLabel(int score) {
    if (score >= 90) return 'Exceptional';
    if (score >= 75) return 'Excellent';
    if (score >= 60) return 'Good';
    if (score >= 45) return 'Fair';
    return 'Developing';
  }
}

// ── Role badge chip ───────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  final TeamMemberRole role;

  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(role.emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            role.label,
            style: AppTheme.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  static Color _roleColor(TeamMemberRole role) {
    switch (role) {
      case TeamMemberRole.leader:
        return AppTheme.warning;
      case TeamMemberRole.communicator:
        return AppTheme.info;
      case TeamMemberRole.technical:
        return AppTheme.success;
      case TeamMemberRole.coordinator:
        return AppTheme.rose;
    }
  }
}

// ── Member row ────────────────────────────────────────────────────────────────

class _MemberRow extends StatelessWidget {
  final TeamMember member;

  const _MemberRow({required this.member});

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor(member.role);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: roleColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: roleColor.withValues(alpha: 0.30),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                member.role.emoji,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.sm),
          // Name + role
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: AppTheme.titleMedium.copyWith(fontSize: 13)),
                Text(
                  member.role.label,
                  style: AppTheme.labelSmall.copyWith(
                    color: roleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // Hours badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Text(
              '${member.hours.toInt()}h',
              style: AppTheme.labelSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _roleColor(TeamMemberRole role) {
    switch (role) {
      case TeamMemberRole.leader:
        return AppTheme.warning;
      case TeamMemberRole.communicator:
        return AppTheme.info;
      case TeamMemberRole.technical:
        return AppTheme.success;
      case TeamMemberRole.coordinator:
        return AppTheme.rose;
    }
  }
}

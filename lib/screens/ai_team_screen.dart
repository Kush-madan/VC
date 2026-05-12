import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/opportunity_provider.dart';
import '../providers/team_formation_provider.dart';
import '../providers/user_provider.dart';
import '../services/team_formation_service.dart';
import '../models/opportunity.dart';
import '../widgets/team_card.dart';
import '../widgets/vc_button.dart';
import '../widgets/vc_empty_state.dart';

/// AITeamScreen — VolunteerSync AI
///
/// Allows organisers and volunteers to:
///   1. Select an event / opportunity
///   2. Generate AI-balanced volunteer teams with a single tap
///   3. View animated team cards with role badges + compatibility scores
///   4. Regenerate teams for a fresh AI allocation
class AITeamScreen extends StatelessWidget {
  const AITeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _AITeamView();
  }
}

class _AITeamView extends StatefulWidget {
  const _AITeamView();

  @override
  State<_AITeamView> createState() => _AITeamViewState();
}

class _AITeamViewState extends State<_AITeamView>
    with SingleTickerProviderStateMixin {
  late AnimationController _headerCtrl;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();
    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _headerFade = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverHeader(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.md, 0, AppTheme.md, AppTheme.xl),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: AppTheme.md),
                _EventSelector(headerFade: _headerFade),
                const SizedBox(height: AppTheme.md),
                const _GenerateSection(),
                const SizedBox(height: AppTheme.lg),
                const _TeamResultsSection(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverHeader() {
    return SliverToBoxAdapter(
      child: FadeTransition(
        opacity: _headerFade,
        child: SlideTransition(
          position: _headerSlide,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF2B3A8C),
                  Color(0xFF5B5EFF),
                  Color(0xFF8B8FFF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              AppTheme.md,
              MediaQuery.of(context).padding.top + AppTheme.md,
              AppTheme.md,
              AppTheme.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon + label row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: AppTheme.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        'POWERED BY GROQ AI',
                        style: AppTheme.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.sm),
                Text(
                  'VolunteerSync AI',
                  style: AppTheme.displayLarge.copyWith(
                    color: Colors.white,
                    fontSize: 26,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Intelligently assign registered volunteers into\nTeam Alpha using Llama AI.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.80),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppTheme.md),
                // Feature pills
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: const [
                    _FeaturePill(icon: Icons.balance_rounded, label: 'Team Alpha'),
                    _FeaturePill(icon: Icons.star_rounded, label: 'Role Assignment'),
                    _FeaturePill(icon: Icons.percent_rounded, label: 'Compatibility Score'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Event selector ────────────────────────────────────────────────────────────

class _EventSelector extends StatelessWidget {
  final Animation<double> headerFade;

  const _EventSelector({required this.headerFade});

  @override
  Widget build(BuildContext context) {
    final opportunities =
        context.watch<OpportunityProvider>().opportunities.take(20).toList();
    final provider = context.watch<TeamFormationProvider>();

    return FadeTransition(
      opacity: headerFade,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select Event', style: AppTheme.titleMedium),
          const SizedBox(height: AppTheme.sm),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.divider),
              boxShadow: AppTheme.shadowSm,
            ),
            child: DropdownButtonFormField<Opportunity>(
              value: opportunities.where((o) => o.id == provider.selectedEventId).isEmpty
                  ? null
                  : opportunities.firstWhere((o) => o.id == provider.selectedEventId),
              decoration: const InputDecoration(
                prefixIcon:
                    Icon(Icons.event_rounded, size: 20, color: AppTheme.primary),
                hintText: 'Choose an opportunity / event',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: 14),
              ),
              dropdownColor: AppTheme.cardBg,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.primary),
              items: opportunities.map((opp) {
                return DropdownMenuItem<Opportunity>(
                  value: opp,
                  child: Text(
                    opp.title,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (opp) {
                if (opp != null) {
                  context
                      .read<TeamFormationProvider>()
                      .selectEvent(opp.id, opp.title);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Generate / regenerate section ─────────────────────────────────────────────

class _GenerateSection extends StatelessWidget {
  const _GenerateSection();

  /// Returns the registered volunteers for the selected event.
  /// Real registrations (users who tapped "Register" in the app) take priority.
  /// Falls back to a deterministic demo subset when no one has registered yet.
  List<Map<String, dynamic>> _volunteersForEvent(
    BuildContext context,
    String eventId,
  ) {
    return context.read<UserProvider>().getVolunteersForEvent(eventId);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeamFormationProvider>();
    final canGenerate = provider.selectedEventId.isNotEmpty && !provider.isLoading;

    // Show how many volunteers are registered when an event is selected
    final hasEvent = provider.selectedEventId.isNotEmpty;
    final userProv = context.read<UserProvider>();
    final volunteers = hasEvent
        ? userProv.getVolunteersForEvent(provider.selectedEventId)
        : <Map<String, dynamic>>[];
    // "Demo" label shown when no real registrations exist for this event
    final isDemo = hasEvent && !userProv.hasRealRegistrations(provider.selectedEventId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Registered volunteer count chip
        if (hasEvent && volunteers.isNotEmpty) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.20)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.people_rounded, size: 13, color: AppTheme.primary),
                    const SizedBox(width: 5),
                    Text(
                      '${volunteers.length} volunteer${volunteers.length == 1 ? '' : 's'} registered',
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (isDemo) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.textHint.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Text(
                    'Demo',
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textHint,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTheme.sm),
        ],
        // Primary action button
        VCButton(
          label: provider.hasTeams ? 'Regenerate Team Alpha' : 'Generate AI Team',
          icon: provider.hasTeams
              ? Icons.refresh_rounded
              : Icons.auto_awesome_rounded,
          loading: provider.isLoading,
          fullWidth: true,
          onPressed: canGenerate
              ? () {
                  final vols = _volunteersForEvent(context, provider.selectedEventId);
                  if (provider.hasTeams) {
                    context.read<TeamFormationProvider>().regenerateTeams(
                      registeredVolunteers: vols,
                    );
                  } else {
                    context.read<TeamFormationProvider>().generateTeams(
                      registeredVolunteers: vols,
                    );
                  }
                }
              : null,
        ),
        // Loading state pill
        if (provider.isLoading) ...[
          const SizedBox(height: AppTheme.md),
          _AnalyzingBanner(message: provider.statusMessage),
        ],
        // Error state
        if (provider.hasError) ...[
          const SizedBox(height: AppTheme.sm),
          _ErrorBanner(message: provider.errorMessage),
        ],
      ],
    );
  }
}

// ── Analysing banner (animated) ───────────────────────────────────────────────

class _AnalyzingBanner extends StatefulWidget {
  final String message;
  const _AnalyzingBanner({required this.message});

  @override
  State<_AnalyzingBanner> createState() => _AnalyzingBannerState();
}

class _AnalyzingBannerState extends State<_AnalyzingBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _glow = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, child) => Opacity(opacity: _glow.value, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.md, vertical: AppTheme.sm),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primary.withValues(alpha: 0.08),
              AppTheme.primaryLight.withValues(alpha: 0.04),
            ],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.20)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppTheme.primary),
              ),
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: Text(
                widget.message,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Icon(Icons.auto_awesome_rounded,
                size: 16, color: AppTheme.primary.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              size: 18, color: AppTheme.error),
          const SizedBox(width: AppTheme.sm),
          Expanded(
            child: Text(
              message,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.error,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Team results section ───────────────────────────────────────────────────────

class _TeamResultsSection extends StatelessWidget {
  const _TeamResultsSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeamFormationProvider>();

    // ── Idle: no event selected ──────────────────────────────────────────────
    if (provider.status == TeamFormationStatus.idle &&
        !provider.hasTeams) {
      return VCEmptyState(
        icon: Icons.groups_2_rounded,
        title: 'No Teams Yet',
        subtitle:
            'Select an event and tap "Generate AI Team" to intelligently assign registered volunteers into Team Alpha.',
        actionLabel: null,
        onAction: null,
      );
    }

    // ── Still loading ────────────────────────────────────────────────────────
    if (provider.isLoading && !provider.hasTeams) {
      return const _LoadingPlaceholders();
    }

    // ── Error without any teams ──────────────────────────────────────────────
    if (provider.hasError && !provider.hasTeams) {
      return VCEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Generation Failed',
        subtitle: provider.errorMessage,
        actionLabel: 'Try Again',
        onAction: () => context.read<TeamFormationProvider>().generateTeams(),
      );
    }

    // ── Teams ready ──────────────────────────────────────────────────────────
    if (provider.hasTeams) {
      final teams = provider.teams;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResultsHeader(provider, context),
          const SizedBox(height: AppTheme.md),
          // Staggered team cards
          ...List.generate(teams.length, (i) {
            return TeamCard(
              key: ValueKey('${provider.selectedEventId}_${teams[i].teamName}_$i'),
              team: teams[i],
              delay: Duration(milliseconds: i * 120),
            );
          }),
          const SizedBox(height: AppTheme.md),
          _buildFooterNote(),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildResultsHeader(
      TeamFormationProvider provider, BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.success.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(
                color: AppTheme.success.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 13, color: AppTheme.success),
              const SizedBox(width: 4),
              Text(
                'Team Alpha Generated',
                style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.success,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          provider.selectedEventName,
          style: AppTheme.labelSmall.copyWith(
            color: AppTheme.textSecondary,
            fontStyle: FontStyle.italic,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ],
    );
  }

  Widget _buildFooterNote() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded,
              size: 14, color: AppTheme.textHint),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Team Alpha is AI-generated from registered volunteers only. Organisers can reassign roles as needed.',
              style: AppTheme.labelSmall.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Skeleton loading placeholders ─────────────────────────────────────────────

class _LoadingPlaceholders extends StatefulWidget {
  const _LoadingPlaceholders();

  @override
  State<_LoadingPlaceholders> createState() => _LoadingPlaceholdersState();
}

class _LoadingPlaceholdersState extends State<_LoadingPlaceholders>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmer;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _shimmerAnim = Tween<double>(begin: 0.3, end: 0.7)
        .animate(CurvedAnimation(parent: _shimmer, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _shimmerAnim,
          builder: (_, __) => Opacity(
            opacity: _shimmerAnim.value.clamp(0.15, 0.9),
            child: _SkeletonCard(),
          ),
        ),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      height: 120,
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.divider, width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Rect(w: 44, h: 44, r: 12),
                const SizedBox(width: AppTheme.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Rect(w: 120, h: 14, r: 6),
                      const SizedBox(height: 6),
                      _Rect(w: 70, h: 10, r: 5),
                    ],
                  ),
                ),
                _Rect(w: 50, h: 26, r: 13),
              ],
            ),
            const SizedBox(height: AppTheme.sm),
            _Rect(w: double.infinity, h: 6, r: 3),
            const SizedBox(height: AppTheme.sm),
            Row(
              children: [
                _Rect(w: 60, h: 22, r: 11),
                const SizedBox(width: 6),
                _Rect(w: 80, h: 22, r: 11),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Rect extends StatelessWidget {
  final double w, h, r;
  const _Rect({required this.w, required this.h, required this.r});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppTheme.divider,
        borderRadius: BorderRadius.circular(r),
      ),
    );
  }
}

// ── Feature pill ───────────────────────────────────────────────────────────────

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

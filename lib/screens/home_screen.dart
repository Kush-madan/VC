import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../core/match_score_engine.dart';
import '../providers/opportunity_provider.dart';
import '../providers/user_provider.dart';
import '../models/opportunity.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_empty_state.dart';
import 'opportunity_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _OpportunityList();
  }
}

// ── Greeting header ───────────────────────────────────────────────────────────
class _GreetingHeader extends StatelessWidget {
  final String name, rank;
  final int points;
  final double totalHours;
  final int totalEvents;

  const _GreetingHeader({
    required this.name,
    required this.rank,
    required this.points,
    required this.totalHours,
    required this.totalEvents,
  });

  @override
  Widget build(BuildContext context) {
    final greeting = _getGreeting();
    final displayName = name.isNotEmpty ? name.split(' ').first : 'there';

    return Container(
      margin: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E1065), Color(0xFF5B21B6), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.shadowMd,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Stack(
          children: [
            Positioned(
              right: -20, top: -20,
              child: Container(
                width: 110, height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Positioned(
              right: 50, bottom: -30,
              child: Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Greeting + rank pill row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.75),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800,
                                color: Colors.white, letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: AppTheme.glassDecoration(
                          color: Colors.white, opacity: 0.18,
                          borderOpacity: 0.30, radius: 20,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(rank, style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            )),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.md),
                  // 3 separate stat boxes — matches design exactly
                  Row(
                    children: [
                      _StatBox(value: totalHours.toStringAsFixed(0), label: 'Hours', icon: Icons.access_time_rounded),
                      const SizedBox(width: AppTheme.sm),
                      _StatBox(value: '$totalEvents', label: 'Events', icon: Icons.event_rounded),
                      const SizedBox(width: AppTheme.sm),
                      _StatBox(value: '$points', label: 'Points', icon: Icons.star_rounded),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getGreeting() => 'Hello there,';
}

/// Individual stat box in the greeting card — matches design exactly
class _StatBox extends StatelessWidget {
  final String value, label;
  final IconData icon;
  const _StatBox({required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: AppTheme.glassDecoration(
          color: Colors.white, opacity: 0.15,
          borderOpacity: 0.25, radius: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.80)),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10, color: Colors.white.withValues(alpha: 0.65),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────
class _SearchFilterBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.read<OpportunityProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.sm),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          boxShadow: AppTheme.shadowSm,
        ),
        child: TextField(
          onChanged: provider.setSearch,
          decoration: InputDecoration(
            hintText: 'Search events, orgs, or categories...',
            prefixIcon: ShaderMask(
              shaderCallback: (b) => AppTheme.primaryGradient.createShader(b),
              child: const Icon(Icons.search, color: Colors.white),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ── Category chips ────────────────────────────────────────────────────────────
class _CategoryChips extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OpportunityProvider>();
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.md),
        children: provider.categories.map((cat) {
          final selected = provider.selectedCategory == cat;
          final emoji = AppTheme.categoryEmoji(cat);
          final catColor = AppTheme.categoryColor(cat);
          final gradColors = AppTheme.categoryGrad(cat);

          return Padding(
            padding: const EdgeInsets.only(right: AppTheme.sm),
            child: GestureDetector(
              onTap: () => provider.setCategory(cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: cat == 'All'
                              ? [AppTheme.primary, AppTheme.primaryLight]
                              : gradColors,
                        )
                      : null,
                  color: selected ? null : Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: selected ? Colors.transparent : AppTheme.divider,
                  ),
                  boxShadow: selected
                      ? [BoxShadow(
                          color: (cat == 'All' ? AppTheme.primary : catColor)
                              .withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 5),
                    Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Matched-for-You banner ────────────────────────────────────────────────────
class _MatchedForYouBanner extends StatelessWidget {
  final List<String> tags;
  final double totalHours;
  final int totalEvents;
  const _MatchedForYouBanner({required this.tags, required this.totalHours, required this.totalEvents});

  @override
  Widget build(BuildContext context) {
    final all = context.watch<OpportunityProvider>().opportunities;

    final bool isPersonalised = tags.isNotEmpty;
    final List<Opportunity> matched;

    if (isPersonalised) {
      matched = all.where((o) => tags.contains(o.category) && !o.isFull).take(3).toList();
    } else {
      // No compass tags yet — show random non-full events as suggestions
      final available = all.where((o) => !o.isFull).toList()..shuffle();
      matched = available.take(3).toList();
    }

    if (matched.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.xs),
          child: Row(
            children: [
              Container(
                width: 4, height: 16,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              const Icon(Icons.explore_rounded, size: 14, color: AppTheme.primary),
              const SizedBox(width: 4),
              Text('Matched for You', style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
              const Spacer(),
              Text(
                isPersonalised ? 'Based on Cause Compass' : 'Explore & discover',
                style: AppTheme.labelSmall,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppTheme.md, 0, AppTheme.md, AppTheme.xs),
            children: matched
                .map((opp) => _MatchChip(opp: opp, tags: tags, totalHours: totalHours, totalEvents: totalEvents))
                .toList(),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _MatchChip extends StatelessWidget {
  final Opportunity opp;
  final List<String> tags;
  final double totalHours;
  final int totalEvents;
  const _MatchChip({required this.opp, required this.tags, required this.totalHours, required this.totalEvents});

  @override
  Widget build(BuildContext context) {
    final score = tags.isEmpty ? 0 : MatchScoreEngine.compute(opp, tags, totalHours: totalHours, totalEvents: totalEvents);
    final gradColors = AppTheme.categoryGrad(opp.category);
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => OpportunityDetailScreen(opportunityId: opp.id))),
      child: Container(
        width: 210,
        margin: const EdgeInsets.only(right: AppTheme.sm),
        padding: const EdgeInsets.all(AppTheme.sm),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            gradColors[0].withValues(alpha: 0.10),
            gradColors[1].withValues(alpha: 0.04),
          ]),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: gradColors[0].withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: gradColors[0].withValues(alpha: 0.08),
              blurRadius: 10, offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: gradColors),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_categoryIcon(opp.category), size: 16, color: Colors.white),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                child: Text(
                  opp.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(fontSize: 12),
                ),
              ),
            ]),
            const SizedBox(height: 4),
            Text(
              opp.organization,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodyMedium.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 4),
            if (score > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: MatchScoreEngine.scoreColor(score).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text('$score% match', style: AppTheme.labelSmall.copyWith(
                  color: MatchScoreEngine.scoreColor(score), fontWeight: FontWeight.bold,
                )),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: gradColors[0].withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(opp.category, style: AppTheme.labelSmall.copyWith(
                  color: gradColors[0], fontWeight: FontWeight.w600,
                )),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Opportunity list with featured section ────────────────────────────────────
class _OpportunityList extends StatefulWidget {
  @override
  State<_OpportunityList> createState() => _OpportunityListState();
}

class _OpportunityListState extends State<_OpportunityList>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opportunities = context.watch<OpportunityProvider>().opportunities;
    final user = context.watch<UserProvider>();
    final featured = context
        .watch<OpportunityProvider>()
        .opportunities
        .where((o) => o.featured && !o.isFull)
        .take(4)
        .toList();

    return LayoutBuilder(builder: (ctx, constraints) {
      final isWide = constraints.maxWidth >= 600;

      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _GreetingHeader(
              name: user.name,
              rank: user.rank,
              points: user.points,
              totalHours: user.totalHours,
              totalEvents: user.totalEvents,
            ),
          ),
          SliverToBoxAdapter(child: _SearchFilterBar()),
          SliverToBoxAdapter(child: _CategoryChips()),
          SliverToBoxAdapter(
            child: _MatchedForYouBanner(
              tags: user.compassTags,
              totalHours: user.totalHours,
              totalEvents: user.totalEvents,
            ),
          ),
          if (opportunities.isEmpty)
            SliverFillRemaining(
              child: VCEmptyState(
                icon: Icons.search_off_rounded,
                title: 'No opportunities found',
                subtitle: 'Try a different search or clear the category filter.',
                actionLabel: 'Clear filters',
                onAction: () {
                  context.read<OpportunityProvider>().setSearch('');
                  context.read<OpportunityProvider>().setCategory('All');
                },
              ),
            ),
          if (opportunities.isNotEmpty && featured.isNotEmpty)
            SliverToBoxAdapter(child: _FeaturedSection(opportunities: featured)),
          if (opportunities.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.xs),
                child: Row(
                  children: [
                    Container(
                      width: 4, height: 18,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: AppTheme.sm),
                    Text('All Opportunities', style: AppTheme.titleLarge.copyWith(color: AppTheme.primary)),
                    const Spacer(),
                    Text('${opportunities.length} events', style: AppTheme.labelSmall),
                  ],
                ),
              ),
            ),
          if (opportunities.isNotEmpty)
            if (isWide)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.xs, AppTheme.md, AppTheme.md),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppTheme.md,
                    mainAxisSpacing: AppTheme.md,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: opportunities.length,
                  itemBuilder: (_, i) => _AnimatedCard(
                    index: i,
                    controller: _ctrl,
                    child: _OpportunityCard(opportunity: opportunities[i], compassTags: user.compassTags, totalHours: user.totalHours, totalEvents: user.totalEvents),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.xs, AppTheme.md, AppTheme.md),
                sliver: SliverList.builder(
                  itemCount: opportunities.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTheme.md),
                    child: _AnimatedCard(
                      index: i,
                      controller: _ctrl,
                      child: _OpportunityCard(opportunity: opportunities[i], compassTags: user.compassTags, totalHours: user.totalHours, totalEvents: user.totalEvents),
                    ),
                  ),
                ),
              ),
        ],
      );
    });
  }
}

class _AnimatedCard extends StatelessWidget {
  final int index;
  final AnimationController controller;
  final Widget child;
  const _AnimatedCard({required this.index, required this.controller, required this.child});

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.08).clamp(0.0, 0.6);
    final end = (start + 0.4).clamp(0.0, 1.0);
    final fade = CurvedAnimation(parent: controller, curve: Interval(start, end, curve: Curves.easeOut));
    final slide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(fade);
    return FadeTransition(opacity: fade, child: SlideTransition(position: slide, child: child));
  }
}

// ── Featured section ──────────────────────────────────────────────────────────
class _FeaturedSection extends StatelessWidget {
  final List<Opportunity> opportunities;
  const _FeaturedSection({required this.opportunities});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.sm),
          child: Row(
            children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  gradient: AppTheme.roseGradient,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              const Icon(Icons.bolt_rounded, size: 16, color: AppTheme.rose),
              const SizedBox(width: 4),
              Text('Featured Events', style: AppTheme.titleLarge.copyWith(color: AppTheme.primaryDark)),
              const Spacer(),
              Text('${opportunities.length} highlighted', style: AppTheme.labelSmall),
            ],
          ),
        ),
        SizedBox(
          height: 195,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppTheme.md, 0, AppTheme.md, AppTheme.sm),
            itemCount: opportunities.length,
            itemBuilder: (_, i) => _FeaturedCard(opportunity: opportunities[i]),
          ),
        ),
      ],
    );
  }
}

IconData _categoryIcon(String category) {
  return switch (category.toLowerCase()) {
    'food' || 'hunger' || 'food & hunger' => Icons.restaurant_outlined,
    'environment' || 'nature' => Icons.eco_outlined,
    'education' || 'tutoring' => Icons.school_outlined,
    'health' || 'medical' || 'healthcare' => Icons.favorite_outline,
    'animals' || 'wildlife' => Icons.pets_outlined,
    'arts' || 'culture' || 'arts & culture' => Icons.palette_outlined,
    'community' || 'social' => Icons.people_outline,
    'disaster' || 'relief' => Icons.warning_amber_outlined,
    'elderly' || 'seniors' => Icons.elderly_outlined,
    'children' || 'youth' => Icons.child_care_outlined,
    'sports' || 'recreation' => Icons.sports_outlined,
    _ => Icons.volunteer_activism_outlined,
  };
}

class _FeaturedCard extends StatelessWidget {
  final Opportunity opportunity;
  const _FeaturedCard({required this.opportunity});

  @override
  Widget build(BuildContext context) {
    final gradColors = AppTheme.categoryGrad(opportunity.category);
    final dateStr = DateFormat('EEE, MMM d').format(opportunity.date);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, _) => OpportunityDetailScreen(opportunityId: opportunity.id),
          transitionsBuilder: (_, anim, _, child) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: child,
            ),
          ),
        ),
      ),
      child: Container(
        width: 230,
        margin: const EdgeInsets.only(right: AppTheme.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [gradColors[0], gradColors[1]],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          boxShadow: AppTheme.coloredShadow(gradColors[0], alpha: 0.35),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -18, top: -18,
              child: Container(
                width: 90, height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: 25, bottom: -22,
              child: Container(
                width: 65, height: 65,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(_categoryIcon(opportunity.category), size: 34, color: Colors.white),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        ),
                        child: const Text('Featured',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    opportunity.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800,
                      color: Colors.white, letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    opportunity.organization,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12, color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: AppTheme.sm),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 11, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 4),
                      Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.75))),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        ),
                        child: Text(
                          opportunity.isFull ? 'Full' : '${opportunity.availableSpots} spots',
                          style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800,
                            color: opportunity.isFull ? AppTheme.error : gradColors[0],
                          ),
                        ),
                      ),
                    ],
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

// ── Single opportunity card ───────────────────────────────────────────────────
class _OpportunityCard extends StatelessWidget {
  final Opportunity opportunity;
  final List<String> compassTags;
  final double totalHours;
  final int totalEvents;
  const _OpportunityCard({required this.opportunity, required this.compassTags, this.totalHours = 0, this.totalEvents = 0});

  @override
  Widget build(BuildContext context) {
    final isRegistered = context.watch<UserProvider>().isRegistered(opportunity.id);
    final score = compassTags.isEmpty ? 0 : MatchScoreEngine.compute(opportunity, compassTags, totalHours: totalHours, totalEvents: totalEvents);
    final dateStr = DateFormat('EEE, MMM d • h:mm a').format(opportunity.date);
    final gradColors = AppTheme.categoryGrad(opportunity.category);
    final diffColor = AppTheme.difficultyColor(opportunity.difficulty);
    final spotsLeft = opportunity.availableSpots;
    final isUrgent = !opportunity.isFull && spotsLeft <= 5;

    return VCCard(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, _) => OpportunityDetailScreen(opportunityId: opportunity.id),
          transitionsBuilder: (_, anim, _, child) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: child,
            ),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 84,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  gradColors[0].withValues(alpha: 0.18),
                  gradColors[1].withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusMd)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: AppTheme.sm),
            child: Row(
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: gradColors[0].withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: gradColors[0].withValues(alpha: 0.2)),
                  ),
                  child: Center(child: Icon(_categoryIcon(opportunity.category), size: 28, color: gradColors[0])),
                ),
                const SizedBox(width: AppTheme.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(children: [
                        _CategoryBadge(label: opportunity.category, gradient: gradColors),
                        const SizedBox(width: 6),
                        _DifficultyDot(label: opportunity.difficulty, color: diffColor),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        if (opportunity.isFull)
                          _SmallBadge('FULL', AppTheme.error)
                        else if (isUrgent)
                          _SmallBadge('$spotsLeft left', AppTheme.rose)
                        else if (opportunity.featured)
                          _SmallBadge('Featured', AppTheme.accent),
                      ]),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (isRegistered)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_circle, color: AppTheme.success, size: 20),
                      ),
                    if (score > 0 && compassTags.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: MatchScoreEngine.scoreColor(score).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        ),
                        child: Text('$score%', style: AppTheme.labelSmall.copyWith(
                          color: MatchScoreEngine.scoreColor(score), fontWeight: FontWeight.bold,
                        )),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTheme.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(opportunity.title, style: AppTheme.titleMedium.copyWith(letterSpacing: -0.2),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(opportunity.organization,
                    style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: AppTheme.sm),
                _InfoRow(Icons.calendar_today, dateStr),
                const SizedBox(height: 3),
                _InfoRow(Icons.location_on_outlined, opportunity.location),
                const SizedBox(height: 3),
                _InfoRow(Icons.people_outline,
                    opportunity.isFull ? 'Fully booked' : '${opportunity.availableSpots} spots left'),
                const SizedBox(height: 3),
                _InfoRow(Icons.timer_outlined, '${opportunity.hoursCommitment}h commitment  •  +${opportunity.pointsReward} pts'),
                const SizedBox(height: AppTheme.sm),
                if (!opportunity.isFull && !isRegistered)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: gradColors),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        boxShadow: [
                          BoxShadow(
                            color: gradColors[0].withValues(alpha: 0.3),
                            blurRadius: 8, offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('View & Apply', style: TextStyle(
                            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700,
                          )),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward, color: Colors.white, size: 13),
                        ],
                      ),
                    ),
                  )
                else if (isRegistered)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle, color: AppTheme.success, size: 13),
                          SizedBox(width: 4),
                          Text('Registered', style: TextStyle(
                            color: AppTheme.success, fontSize: 11, fontWeight: FontWeight.w700,
                          )),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _SmallBadge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: AppTheme.labelSmall.copyWith(
        color: color, fontWeight: FontWeight.w700, fontSize: 9,
      )),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String label;
  final List<Color> gradient;
  const _CategoryBadge({required this.label, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm, vertical: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Text(label, style: AppTheme.labelSmall.copyWith(
        color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10,
      )),
    );
  }
}

class _DifficultyDot extends StatelessWidget {
  final String label;
  final Color color;
  const _DifficultyDot({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 3),
        Text(label, style: AppTheme.labelSmall.copyWith(
          color: color, fontWeight: FontWeight.w600, fontSize: 10,
        )),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppTheme.textHint),
        const SizedBox(width: 5),
        Expanded(child: Text(text, style: AppTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

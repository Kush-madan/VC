import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme/app_theme.dart';
import '../providers/user_provider.dart';
import '../providers/opportunity_provider.dart';
import '../providers/hour_request_provider.dart';
import '../models/opportunity.dart';
import '../models/volunteer_hour.dart';
import '../models/hour_request.dart';
import '../services/ai_service.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_empty_state.dart';
import '../widgets/hours_chart.dart';
import 'opportunity_detail_screen.dart';

class MyVolunteerScreen extends StatelessWidget {
  const MyVolunteerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatsRow(
            totalHours: user.totalHours,
            totalEvents: user.totalEvents,
            points: user.points,
          ),
          const SizedBox(height: AppTheme.md),
          _RankMiniCard(
            rank: user.rank,
            rankIcon: user.rankIcon,
            points: user.points,
            nextRank: user.nextRankName,
            progress: user.rankProgress,
            pointsToNext: user.nextRankPoints - user.points,
          ),
          const SizedBox(height: AppTheme.lg),
          VCCard(child: HoursBarChart(hours: user.volunteerHours.toList())),
          const SizedBox(height: AppTheme.lg),
          _RegisteredEventsSection(),
          const SizedBox(height: AppTheme.lg),
          _MySubmissionsSection(),
          const SizedBox(height: AppTheme.lg),
          _HoursLogSection(),
          const SizedBox(height: AppTheme.lg),
          _LogHoursButton(),
          const SizedBox(height: AppTheme.md),
        ],
      ),
    );
  }
}

// ── Stats row ─────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final double totalHours;
  final int totalEvents, points;

  const _StatsRow({
    required this.totalHours,
    required this.totalEvents,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.access_time_rounded,
            label: 'Hours\nGiven',
            value: totalHours.toStringAsFixed(1),
            colors: [const Color(0xFF4527A0), const Color(0xFF7C4DFF)],
          ),
        ),
        const SizedBox(width: AppTheme.sm),
        Expanded(
          child: _StatCard(
            icon: Icons.event_available,
            label: 'Events\nDone',
            value: '$totalEvents',
            colors: [const Color(0xFF0D47A1), const Color(0xFF1976D2)],
          ),
        ),
        const SizedBox(width: AppTheme.sm),
        Expanded(
          child: _StatCard(
            icon: Icons.stars_rounded,
            label: 'Points\nEarned',
            value: '$points',
            colors: [const Color(0xFFE65100), const Color(0xFFFFAB00)],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final List<Color> colors;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: AppTheme.sm),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: colors[0].withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8, top: -8,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Column(
            children: [
              Icon(icon, size: 22, color: Colors.white.withValues(alpha: 0.9)),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10, color: Colors.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w500, height: 1.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Rank mini card ────────────────────────────────────────────────────────────
class _RankMiniCard extends StatelessWidget {
  final String rank, nextRank;
  final IconData rankIcon;
  final int points, pointsToNext;
  final double progress;

  const _RankMiniCard({
    required this.rank,
    required this.rankIcon,
    required this.points,
    required this.nextRank,
    required this.progress,
    required this.pointsToNext,
  });

  @override
  Widget build(BuildContext context) {
    final isMax = rank == 'Legend';
    final gradColors =
        AppTheme.rankGradients[rank] ?? [AppTheme.primary, AppTheme.primaryLight];

    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.coloredShadow(gradColors[0]),
      ),
      child: Row(
        children: [
          Icon(rankIcon, size: 34, color: Colors.white),
          const SizedBox(width: AppTheme.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(rank, style: const TextStyle(
                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800,
                    )),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: AppTheme.glassDecoration(
                          color: Colors.white, opacity: 0.2,
                          borderOpacity: 0.3, radius: 8),
                      child: Text('$points pts', style: const TextStyle(
                        color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900,
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress, minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isMax
                      ? 'Maximum rank achieved!'
                      : '$pointsToNext pts to $nextRank',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75), fontSize: 11,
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

// ── Registered events ─────────────────────────────────────────────────────────
class _RegisteredEventsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    final oppProvider = context.watch<OpportunityProvider>();
    final registered = user.registeredIds
        .map((id) => oppProvider.getById(id))
        .whereType<Opportunity>()
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.event_available, color: Colors.white, size: 16),
            ),
            const SizedBox(width: AppTheme.sm),
            Text('Upcoming Registrations', style: AppTheme.titleLarge),
            const Spacer(),
            if (registered.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.sm, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text('${registered.length}',
                    style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.primary, fontWeight: FontWeight.w800)),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        if (registered.isEmpty)
          VCEmptyState(
            icon: Icons.event_available,
            title: 'No upcoming events',
            subtitle: 'Browse opportunities and sign up to see them here.',
          )
        else
          ...registered.map((opp) => _RegisteredEventTile(opportunity: opp)),
      ],
    );
  }
}

class _RegisteredEventTile extends StatelessWidget {
  final Opportunity opportunity;
  const _RegisteredEventTile({required this.opportunity});

  @override
  Widget build(BuildContext context) {
    final user     = context.watch<UserProvider>();
    final requests = context.watch<HourRequestProvider>();
    final dateStr   = DateFormat('EEE, MMM d • h:mm a').format(opportunity.date);
    final catColors = AppTheme.categoryGrad(opportunity.category);
    final daysUntil = opportunity.date.difference(DateTime.now()).inDays;
    final isPast    = daysUntil < 0;
    final existing  = isPast ? requests.requestFor(user.email, opportunity.id) : null;

    final String countdownText;
    final Color  countdownColor;
    if (daysUntil == 0) {
      countdownText  = 'Today!';
      countdownColor = AppTheme.rose;
    } else if (daysUntil == 1) {
      countdownText  = 'Tomorrow';
      countdownColor = AppTheme.rose;
    } else if (isPast) {
      countdownText  = 'Completed';
      countdownColor = AppTheme.success;
    } else {
      countdownText  = '$daysUntil days';
      countdownColor = daysUntil <= 7 ? AppTheme.warning : AppTheme.success;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: VCCard(
        padding: EdgeInsets.zero,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  OpportunityDetailScreen(opportunityId: opportunity.id)),
        ),
        child: Column(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.md, vertical: AppTheme.xs),
              leading: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: catColors),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: catColors[0].withValues(alpha: 0.3),
                      blurRadius: 8, offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
              child: Icon(Icons.volunteer_activism_outlined, size: 24, color: Colors.white),
            ),
          ),
          title: Text(opportunity.title, style: AppTheme.titleMedium),
          subtitle: Text(dateStr, style: AppTheme.bodyMedium),
          trailing: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text('+${opportunity.pointsReward}pts',
                    style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.accentDark,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: countdownColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Text(countdownText, style: AppTheme.labelSmall.copyWith(
                    color: countdownColor, fontWeight: FontWeight.w800,
                  )),
                ),
            ],
          ),
        ),
            // Submission area — only shown for past events
            if (isPast) ...[
              const Divider(height: 1),
              _SubmissionArea(
                opportunity: opportunity,
                existing: existing,
                user: user,
                requests: requests,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Submission area (inside event tile for past events) ───────────────────────
class _SubmissionArea extends StatelessWidget {
  final Opportunity opportunity;
  final HourRequest? existing;
  final UserProvider user;
  final HourRequestProvider requests;
  const _SubmissionArea({
    required this.opportunity,
    required this.existing,
    required this.user,
    required this.requests,
  });

  @override
  Widget build(BuildContext context) {
    if (existing == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.sm),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: AppTheme.coloredShadow(AppTheme.primary, alpha: 0.2),
          ),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Submit Completion for Approval'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 40),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            onPressed: () => _showSubmitSheet(context),
          ),
        ),
      );
    }

    // Already submitted — show status
    final Color statusColor;
    final IconData statusIcon;
    final String statusLabel;
    switch (existing!.status) {
      case HourRequestStatus.pending:
        statusColor = AppTheme.warning;
        statusIcon = Icons.hourglass_top_rounded;
        statusLabel = 'Pending admin review';
      case HourRequestStatus.approved:
        statusColor = AppTheme.success;
        statusIcon = Icons.check_circle_outline;
        statusLabel =
            'Approved · ${(existing!.approvedHours ?? existing!.hoursRequested).toStringAsFixed(1)}h granted';
      case HourRequestStatus.rejected:
        statusColor = AppTheme.error;
        statusIcon = Icons.cancel_outlined;
        statusLabel =
            'Rejected${existing!.adminNote != null && existing!.adminNote!.isNotEmpty ? " · ${existing!.adminNote}" : ""}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: AppTheme.sm),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.07),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppTheme.radiusMd)),
      ),
      child: Row(children: [
        Icon(statusIcon, size: 16, color: statusColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(statusLabel,
              style: AppTheme.bodyMedium.copyWith(
                  color: statusColor, fontWeight: FontWeight.w600),
              maxLines: 2),
        ),
        Text('${existing!.hoursRequested.toStringAsFixed(1)}h submitted',
            style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
      ]),
    );
  }

  void _showSubmitSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmitCompletionSheet(
        opportunity: opportunity,
        user: user,
        requests: requests,
      ),
    );
  }
}

// ── My Submissions section ────────────────────────────────────────────────────
class _MySubmissionsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user     = context.watch<UserProvider>();
    final requests = context.watch<HourRequestProvider>();
    final mine     = requests.forUser(user.email);
    if (mine.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFD97706), Color(0xFFF59E0B)]),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.assignment_outlined,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: AppTheme.sm),
          Text('My Submissions', style: AppTheme.titleLarge),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Text('${mine.length}',
                style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.warning, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: AppTheme.sm),
        ...mine.map((r) => _SubmissionStatusTile(request: r)),
      ],
    );
  }
}

class _SubmissionStatusTile extends StatelessWidget {
  final HourRequest request;
  const _SubmissionStatusTile({required this.request});

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final IconData statusIcon;
    final String statusLabel;
    switch (request.status) {
      case HourRequestStatus.pending:
        statusColor = AppTheme.warning;
        statusIcon = Icons.hourglass_top_rounded;
        statusLabel = 'Awaiting Review';
      case HourRequestStatus.approved:
        statusColor = AppTheme.success;
        statusIcon = Icons.check_circle_outline;
        statusLabel = 'Approved';
      case HourRequestStatus.rejected:
        statusColor = AppTheme.error;
        statusIcon = Icons.cancel_outlined;
        statusLabel = 'Rejected';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: VCCard(
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Center(
                child: Icon(statusIcon, size: 22, color: statusColor)),
          ),
          const SizedBox(width: AppTheme.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.opportunityTitle,
                    style: AppTheme.titleMedium,
                    overflow: TextOverflow.ellipsis),
                Text(
                  '${request.hoursRequested.toStringAsFixed(1)}h · ${DateFormat('MMM d, yyyy').format(request.requestedAt)}',
                  style: AppTheme.bodyMedium.copyWith(fontSize: 11),
                ),
                if (request.adminNote != null &&
                    request.adminNote!.isNotEmpty)
                  Text('Admin: ${request.adminNote}',
                      style: AppTheme.labelSmall
                          .copyWith(color: AppTheme.textHint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                      color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(statusLabel,
                    style: AppTheme.labelSmall.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w800)),
              ),
              if (request.status == HourRequestStatus.approved) ...[
                const SizedBox(height: 3),
                Text(
                  '+${(request.approvedHours ?? request.hoursRequested).toStringAsFixed(1)}h granted',
                  style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.success,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ]),
      ),
    );
  }
}

// ── Hours log — timeline layout ───────────────────────────────────────────────
class _HoursLogSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hours = context.watch<UserProvider>().volunteerHours;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.history, color: Colors.white, size: 16),
            ),
            const SizedBox(width: AppTheme.sm),
            Text('Hours Log', style: AppTheme.titleLarge),
            const Spacer(),
            if (hours.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text('${hours.length} entries',
                    style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.primary, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        if (hours.isEmpty)
          VCEmptyState(
            icon: Icons.history,
            title: 'No hours logged yet',
            subtitle: 'Tap "Log Volunteer Hours" below to record your time.',
          )
        else
          ...hours.toList().asMap().entries.map((entry) {
            final isLast = entry.key == hours.length - 1;
            return _TimelineEntry(hour: entry.value, isLast: isLast);
          }),
      ],
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final VolunteerHour hour;
  final bool isLast;
  const _TimelineEntry({required this.hour, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, yyyy').format(hour.date);
    final ptsEarned = (hour.hours * 15).toInt();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline line + dot
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.35),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppTheme.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppTheme.md),
              child: VCCard(
                child: Row(
                  children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.25),
                            blurRadius: 8, offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '${hour.hours.toStringAsFixed(1)}h',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(hour.opportunityTitle, style: AppTheme.titleMedium),
                          Text(
                            '$dateStr${hour.notes.isNotEmpty ? ' · ${hour.notes}' : ''}',
                            style: AppTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(
                            color: AppTheme.accent.withValues(alpha: 0.3)),
                      ),
                      child: Text('+$ptsEarned',
                          style: AppTheme.labelSmall.copyWith(
                              color: AppTheme.accentDark,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Log volunteer hours button — green to match design ────────────────────────
class _LogHoursButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.successGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.coloredShadow(AppTheme.success, alpha: 0.35),
      ),
      child: ElevatedButton.icon(
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text('Log volunteer hours'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        onPressed: () => _showRequestDialog(context),
      ),
    );
  }

  void _showRequestDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _LogHoursSheet(),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Shared photo-picker + AI certificate analysis widget
// ═════════════════════════════════════════════════════════════════════════════
class _PhotoProofPicker extends StatefulWidget {
  final void Function(String? path, String? certDesc, String? eventName, double? hours) onChanged;
  const _PhotoProofPicker({required this.onChanged});

  @override
  State<_PhotoProofPicker> createState() => _PhotoProofPickerState();
}

class _PhotoProofPickerState extends State<_PhotoProofPicker> {
  final _picker = ImagePicker();
  String? _imagePath;
  bool _analyzing = false;
  bool? _isCertificate;
  String? _certDescription;

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1200,
    );
    if (file == null) return;

    setState(() {
      _imagePath = file.path;
      _analyzing = true;
      _isCertificate = null;
      _certDescription = null;
    });
    widget.onChanged(file.path, null, null, null);

    // Run vision analysis
    final result = await AiService.analyzeCertificate(file.path);

    setState(() {
      _analyzing = false;
      _isCertificate = result.isCertificate;
      _certDescription = result.description;
    });
    widget.onChanged(
      file.path,
      result.isCertificate ? result.description : null,
      result.eventName,
      result.hours,
    );
  }

  void _remove() {
    setState(() {
      _imagePath = null;
      _analyzing = false;
      _isCertificate = null;
      _certDescription = null;
    });
    widget.onChanged(null, null, null, null);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section label
        Row(children: [
          const Icon(Icons.attach_file_rounded, size: 16, color: AppTheme.primary),
          const SizedBox(width: 6),
          Text('Attach Proof / Certificate',
              style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
          const SizedBox(width: 6),
          Text('(optional)',
              style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
        ]),
        const SizedBox(height: AppTheme.sm),

        if (_imagePath == null) ...[
          // Pick buttons
          Row(children: [
            Expanded(
              child: _PickButton(
                icon: Icons.photo_library_rounded,
                label: 'Gallery',
                onTap: () => _pick(ImageSource.gallery),
              ),
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: _PickButton(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                onTap: () => _pick(ImageSource.camera),
              ),
            ),
          ]),
        ] else ...[
          // Preview + result
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                child: Image.file(
                  File(_imagePath!),
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              // Remove button
              Positioned(
                top: 8, right: 8,
                child: GestureDetector(
                  onTap: _remove,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.sm),

          // AI analysis result card
          if (_analyzing)
            Container(
              padding: const EdgeInsets.all(AppTheme.sm),
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                ),
                const SizedBox(width: 10),
                Text('Analysing your photo…',
                    style: AppTheme.labelSmall.copyWith(color: AppTheme.primary)),
              ]),
            )
          else if (_isCertificate == true)
            Container(
              padding: const EdgeInsets.all(AppTheme.sm),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_rounded, size: 16, color: AppTheme.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Certificate detected',
                            style: AppTheme.labelSmall.copyWith(
                                color: AppTheme.success, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(_certDescription ?? '',
                            style: AppTheme.bodyMedium.copyWith(fontSize: 12, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else if (_isCertificate == false)
            Container(
              padding: const EdgeInsets.all(AppTheme.sm),
              decoration: BoxDecoration(
                color: AppTheme.warning.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.image_rounded, size: 16, color: AppTheme.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Photo attached — no certificate detected',
                      style: AppTheme.bodyMedium.copyWith(fontSize: 12)),
                ),
              ]),
            ),
        ],
      ],
    );
  }
}

class _PickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.25),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(children: [
          Icon(icon, color: AppTheme.primary, size: 24),
          const SizedBox(height: 5),
          Text(label, style: AppTheme.labelSmall.copyWith(
              color: AppTheme.primary, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Sheet 1 — Submit completion for a registered event
// ═════════════════════════════════════════════════════════════════════════════
class _SubmitCompletionSheet extends StatefulWidget {
  final Opportunity opportunity;
  final UserProvider user;
  final HourRequestProvider requests;
  const _SubmitCompletionSheet({
    required this.opportunity,
    required this.user,
    required this.requests,
  });

  @override
  State<_SubmitCompletionSheet> createState() => _SubmitCompletionSheetState();
}

class _SubmitCompletionSheetState extends State<_SubmitCompletionSheet> {
  final _hoursCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _hoursError;
  String? _imagePath;
  String? _certDescription;

  @override
  void dispose() {
    _hoursCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final hrs = double.tryParse(_hoursCtrl.text.trim());
    if (hrs == null || hrs <= 0 || hrs > 24) {
      setState(() => _hoursError = 'Enter a valid number (0–24)');
      return;
    }
    widget.requests.submitRequest(
      volunteerName: widget.user.name,
      volunteerEmail: widget.user.email,
      volunteerUid: widget.user.firebaseUid,
      opportunityId: widget.opportunity.id,
      opportunityTitle: widget.opportunity.title,
      hoursRequested: hrs,
      eventDate: widget.opportunity.date,
      notes: _notesCtrl.text.trim(),
      imagePath: _imagePath,
      certificateDescription: _certDescription,
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Sent to admin for approval!'),
      backgroundColor: AppTheme.success,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.assignment_turned_in_outlined, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Submit Completion',
                        style: AppTheme.titleLarge.copyWith(color: Colors.white)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ]),
                Text(widget.opportunity.title,
                    style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
                    overflow: TextOverflow.ellipsis),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info banner
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline, size: 14, color: AppTheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Your request goes to admin for review. Hours are credited only after approval.',
                          style: AppTheme.labelSmall.copyWith(color: AppTheme.primary),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _hoursCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Hours Completed',
                      prefixIcon: const Icon(Icons.access_time_rounded),
                      hintText: 'e.g. 3.5',
                      errorText: _hoursError,
                    ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'What did you do? (optional)',
                      prefixIcon: Icon(Icons.notes_rounded),
                      hintText: 'Brief description of your contribution…',
                    ),
                  ),
                  const SizedBox(height: AppTheme.lg),
                  // Photo picker
                  _PhotoProofPicker(
                    onChanged: (path, cert, eventName, hours) => setState(() {
                      _imagePath = path;
                      _certDescription = cert;
                      if (hours != null && _hoursCtrl.text.isEmpty) {
                        _hoursCtrl.text =
                            hours == hours.truncateToDouble() ? hours.toInt().toString() : hours.toString();
                      }
                    }),
                  ),
                  const SizedBox(height: AppTheme.lg),
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      boxShadow: AppTheme.coloredShadow(AppTheme.primary, alpha: 0.25),
                    ),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Send to Admin for Approval'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      onPressed: _submit,
                    ),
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

// ═════════════════════════════════════════════════════════════════════════════
// Sheet 2 — Manually log hours for any activity
// ═════════════════════════════════════════════════════════════════════════════
class _LogHoursSheet extends StatefulWidget {
  const _LogHoursSheet();

  @override
  State<_LogHoursSheet> createState() => _LogHoursSheetState();
}

class _LogHoursSheetState extends State<_LogHoursSheet> {
  final _titleCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _titleError;
  String? _hoursError;
  String? _imagePath;
  String? _certDescription;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _hoursCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final hrs = double.tryParse(_hoursCtrl.text);
    setState(() {
      _titleError = title.isEmpty ? 'Activity name is required' : null;
      if (hrs == null) {
        _hoursError = 'Enter a valid number';
      } else if (hrs <= 0) {
        _hoursError = 'Hours must be greater than 0';
      } else if (hrs > 24) {
        _hoursError = 'Cannot exceed 24 hours';
      } else {
        _hoursError = null;
      }
    });
    if (_titleError != null || _hoursError != null) return;

    final user = context.read<UserProvider>();
    context.read<HourRequestProvider>().submitRequest(
      volunteerName: user.name,
      volunteerEmail: user.email,
      volunteerUid: user.firebaseUid,
      opportunityId: 'manual_${DateTime.now().millisecondsSinceEpoch}',
      opportunityTitle: title,
      hoursRequested: hrs!,
      eventDate: _selectedDate,
      notes: _notesCtrl.text,
      imagePath: _imagePath,
      certificateDescription: _certDescription,
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Request sent to admin for approval!'),
      backgroundColor: AppTheme.success,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
              ),
              child: Row(children: [
                const Icon(Icons.assignment_turned_in_outlined, color: Colors.white, size: 22),
                const SizedBox(width: AppTheme.sm),
                Text('Request Hour Approval',
                    style: AppTheme.titleLarge.copyWith(color: Colors.white)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline, size: 14, color: AppTheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Your request goes to admin for review. Hours are credited only after approval.',
                          style: AppTheme.labelSmall.copyWith(color: AppTheme.primary),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Event / Activity Name',
                      prefixIcon: const Icon(Icons.event),
                      errorText: _titleError,
                    ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _hoursCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Hours Completed (max 24)',
                      prefixIcon: const Icon(Icons.timer),
                      errorText: _hoursError,
                    ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(DateFormat('MMM d, yyyy').format(_selectedDate)),
                    ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                  const SizedBox(height: AppTheme.lg),
                  // Photo picker — AI auto-fills title and hours when certificate detected
                  _PhotoProofPicker(
                    onChanged: (path, cert, eventName, hours) => setState(() {
                      _imagePath = path;
                      _certDescription = cert;
                      if (eventName != null && _titleCtrl.text.isEmpty) {
                        _titleCtrl.text = eventName;
                      }
                      if (hours != null && _hoursCtrl.text.isEmpty) {
                        _hoursCtrl.text =
                            hours == hours.truncateToDouble() ? hours.toInt().toString() : hours.toString();
                      }
                    }),
                  ),
                  const SizedBox(height: AppTheme.lg),
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      boxShadow: AppTheme.shadowSm,
                    ),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Send for Admin Approval'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                      ),
                      onPressed: _submit,
                    ),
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/opportunity.dart';
import '../providers/opportunity_provider.dart';
import '../providers/user_provider.dart';
import '../providers/message_provider.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_button.dart';
import 'conversation_screen.dart';

class OpportunityDetailScreen extends StatelessWidget {
  final String opportunityId;
  const OpportunityDetailScreen({super.key, required this.opportunityId});

  @override
  Widget build(BuildContext context) {
    final opportunity =
        context.watch<OpportunityProvider>().getById(opportunityId);
    if (opportunity == null) {
      return const Scaffold(body: Center(child: Text('Opportunity not found')));
    }

    final userProvider = context.watch<UserProvider>();
    final isRegistered = userProvider.isRegistered(opportunityId);
    final dateStr = DateFormat('EEEE, MMMM d, yyyy').format(opportunity.date);
    final timeStr = DateFormat('h:mm a').format(opportunity.date);
    final catColor = AppTheme.categoryColor(opportunity.category);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: const Text('Opportunity Details'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppTheme.xl),
              color: catColor.withValues(alpha: 0.1),
              child: Column(
                children: [
                  Hero(
                    tag: 'emoji_$opportunityId',
                    child: Text(opportunity.imageEmoji,
                        style: const TextStyle(fontSize: 72)),
                  ),
                  const SizedBox(height: AppTheme.sm),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppTheme.lg),
                    child: Text(
                      opportunity.title,
                      textAlign: TextAlign.center,
                      style: AppTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(opportunity.organization,
                      style: AppTheme.bodyLarge
                          .copyWith(color: AppTheme.textSecondary)),
                  const SizedBox(height: AppTheme.sm),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Badge(label: opportunity.category, color: catColor),
                      if (opportunity.isFull) ...[
                        const SizedBox(width: AppTheme.sm),
                        _Badge(label: 'FULL', color: AppTheme.error),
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
                  _SectionTitle('About this Opportunity'),
                  const SizedBox(height: AppTheme.sm),
                  Text(opportunity.description,
                      style: AppTheme.bodyLarge.copyWith(height: 1.6)),

                  const SizedBox(height: AppTheme.lg),
                  _SectionTitle('Event Details'),
                  const SizedBox(height: AppTheme.sm),
                  VCCard(
                    child: Column(
                      children: [
                        _DetailRow(Icons.calendar_today, 'Date', dateStr),
                        _Divider(),
                        _DetailRow(Icons.access_time, 'Time', timeStr),
                        _Divider(),
                        _DetailRow(Icons.location_on, 'Location',
                            opportunity.location),
                        _Divider(),
                        _DetailRow(Icons.timer, 'Duration',
                            '${opportunity.hoursCommitment} hours'),
                        _Divider(),
                        _DetailRow(
                          Icons.people,
                          'Availability',
                          opportunity.isFull
                              ? 'Fully booked (${opportunity.totalSpots} volunteers)'
                              : '${opportunity.availableSpots} spots left of ${opportunity.totalSpots}',
                        ),
                        _Divider(),
                        _DetailRow(Icons.email, 'Contact',
                            opportunity.contactEmail),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.lg),
                  _SpotsBar(
                    filled: opportunity.registeredCount,
                    total: opportunity.totalSpots,
                  ),

                  const SizedBox(height: AppTheme.lg),
                  VCButton(
                    label: isRegistered
                        ? 'Cancel Registration'
                        : opportunity.isFull
                            ? 'Fully Booked'
                            : 'Sign Up to Volunteer',
                    icon: isRegistered
                        ? Icons.cancel_outlined
                        : Icons.how_to_reg,
                    variant: isRegistered
                        ? VCButtonVariant.outline
                        : VCButtonVariant.primary,
                    fullWidth: true,
                    onPressed: opportunity.isFull && !isRegistered
                        ? null
                        : () => _handleSignup(context, isRegistered, opportunity),
                  ),

                  if (isRegistered) ...[
                    const SizedBox(height: AppTheme.sm),
                    Center(
                      child: Text(
                        'You\'re registered! We\'ll see you there.',
                        style: AppTheme.bodyMedium
                            .copyWith(color: AppTheme.primary),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppTheme.md),
                  const Divider(),
                  const SizedBox(height: AppTheme.sm),
                  _SectionTitle('Contact Organizer'),
                  const SizedBox(height: AppTheme.sm),
                  _ContactOrganizerCard(
                    opportunityId: opportunityId,
                    opportunityTitle: opportunity.title,
                    organizerEmail: opportunity.contactEmail,
                    organizerName: opportunity.organization,
                  ),
                  const SizedBox(height: AppTheme.lg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSignup(BuildContext context, bool isRegistered, Opportunity opportunity) {
    final oppProvider = context.read<OpportunityProvider>();
    final userProvider = context.read<UserProvider>();
    if (isRegistered) {
      oppProvider.unregisterFromOpportunity(opportunityId);
      userProvider.unregister(opportunityId);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration cancelled.'),
          backgroundColor: AppTheme.error,
        ),
      );
    } else {
      oppProvider.registerForOpportunity(opportunityId);
      userProvider.register(opportunityId);

      // Auto-create an AI-driven welcome conversation in the inbox
      final userName = userProvider.name;
      final dateStr = DateFormat('EEEE, MMMM d, yyyy').format(opportunity.date);
      context.read<MessageProvider>().createRegistrationConversation(
        opportunityId: opportunity.id,
        opportunityTitle: opportunity.title,
        organizerName: opportunity.organization,
        organizerEmail: opportunity.contactEmail,
        volunteerName: userName,
        date: dateStr,
        location: opportunity.location,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Registered! Check your inbox for a message.'),
          backgroundColor: AppTheme.primary,
          action: SnackBarAction(
            label: 'View Message',
            textColor: AppTheme.accent,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppTheme.sm, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Text(label,
          style: AppTheme.labelSmall
              .copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTheme.titleLarge.copyWith(color: AppTheme.primary));
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.md, vertical: AppTheme.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: AppTheme.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTheme.labelSmall
                        .copyWith(color: AppTheme.textHint)),
                const SizedBox(height: 2),
                Text(value, style: AppTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: AppTheme.md + 18 + AppTheme.sm);
}

class _SpotsBar extends StatelessWidget {
  final int filled;
  final int total;
  const _SpotsBar({required this.filled, required this.total});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : filled / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Volunteer Spots', style: AppTheme.titleMedium),
            Text('$filled / $total',
                style: AppTheme.bodyMedium
                    .copyWith(color: AppTheme.textSecondary)),
          ],
        ),
        const SizedBox(height: AppTheme.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: AppTheme.divider,
            valueColor: AlwaysStoppedAnimation<Color>(
                pct >= 1.0 ? AppTheme.error : AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

// ── Contact organizer card ────────────────────────────────────────────────────
class _ContactOrganizerCard extends StatelessWidget {
  final String opportunityId;
  final String opportunityTitle;
  final String organizerEmail;
  final String organizerName;

  const _ContactOrganizerCard({
    required this.opportunityId,
    required this.opportunityTitle,
    required this.organizerEmail,
    required this.organizerName,
  });

  @override
  Widget build(BuildContext context) {
    // Check if a conversation already exists for this opportunity
    final existing = context
        .watch<MessageProvider>()
        .getByOpportunityId(opportunityId);

    return VCCard(
      padding: EdgeInsets.zero,
      onTap: existing != null
          ? () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        ConversationScreen(conversationId: existing.id)),
              )
          : () => _showMessageSheet(context),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primary,
          child: const Icon(Icons.email_outlined,
              color: Colors.white, size: 18),
        ),
        title: Text(
          existing != null ? 'Continue Conversation' : 'Send a Message',
          style: AppTheme.titleMedium,
        ),
        subtitle: Text(organizerEmail, style: AppTheme.bodyMedium),
        trailing: existing != null
            ? Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text('Open Chat',
                    style: AppTheme.labelSmall
                        .copyWith(color: AppTheme.primary)),
              )
            : const Icon(Icons.chevron_right,
                color: AppTheme.textHint),
      ),
    );
  }

  void _showMessageSheet(BuildContext context) {
    final messageCtrl = TextEditingController();
    String? messageError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
        ),
        padding: EdgeInsets.only(
          left: AppTheme.md,
          right: AppTheme.md,
          top: AppTheme.md,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppTheme.md,
        ),
        child: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: AppTheme.sm),
                  Text('Message Organizer', style: AppTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text('To: $organizerEmail',
                  style:
                      AppTheme.bodyMedium.copyWith(color: AppTheme.textHint)),
              const SizedBox(height: 4),
              Text('Re: $opportunityTitle', style: AppTheme.titleMedium),
              const SizedBox(height: AppTheme.md),
              TextField(
                controller: messageCtrl,
                maxLines: 4,
                maxLength: 500,
                autofocus: true,
                decoration: InputDecoration(
                  hintText:
                      'Hi, I\'m interested in this opportunity and wanted to ask...',
                  border: const OutlineInputBorder(),
                  errorText: messageError,
                ),
              ),
              const SizedBox(height: AppTheme.sm),
              VCButton(
                label: 'Send Message',
                icon: Icons.send,
                fullWidth: true,
                onPressed: () {
                  final msg = messageCtrl.text.trim();
                  setState(() {
                    messageError = msg.isEmpty
                        ? 'Please enter a message'
                        : msg.length < 10
                            ? 'Message is too short'
                            : null;
                  });
                  if (messageError != null) return;

                  final userName = context.read<UserProvider>().name;
                  final conv = context
                      .read<MessageProvider>()
                      .startOrGetConversation(
                        opportunityId: opportunityId,
                        opportunityTitle: opportunityTitle,
                        organizerName: organizerName,
                        organizerEmail: organizerEmail,
                        firstMessage: msg,
                        senderName: userName,
                      );

                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Message sent!'),
                      backgroundColor: AppTheme.primary,
                      action: SnackBarAction(
                        label: 'Open Chat',
                        textColor: AppTheme.accent,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ConversationScreen(
                                  conversationId: conv.id)),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppTheme.sm),
            ],
          ),
        ),
      ),
    );
  }
}

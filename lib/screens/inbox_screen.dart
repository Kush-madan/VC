import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../providers/message_provider.dart';
import '../models/message.dart';
import '../widgets/vc_empty_state.dart';
import 'conversation_screen.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final conversations = context.watch<MessageProvider>().conversations;
    final unreadCount = conversations.where((c) => c.hasUnread).length;

    if (conversations.isEmpty) {
      return const VCEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No messages yet',
        subtitle:
            'Message an event organizer from any opportunity to start a conversation.',
      );
    }

    return Column(
      children: [
        _InboxHeader(unreadCount: unreadCount, total: conversations.length),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.xs),
            itemCount: conversations.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: 80, endIndent: 16),
            itemBuilder: (_, i) =>
                _ConversationTile(conversation: conversations[i]),
          ),
        ),
      ],
    );
  }
}

// ── Inbox header ──────────────────────────────────────────────────────────────
class _InboxHeader extends StatelessWidget {
  final int unreadCount, total;
  const _InboxHeader({required this.unreadCount, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.md, vertical: AppTheme.sm + 2),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.divider, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.inbox_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: AppTheme.sm),
          Text('$total conversations', style: AppTheme.bodyMedium),
          const Spacer(),
          if (unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                boxShadow: AppTheme.coloredShadow(AppTheme.primary, alpha: 0.25),
              ),
              child: Text(
                '$unreadCount unread',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.successLight,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: const Text(
                'All read ',
                style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Conversation tile ─────────────────────────────────────────────────────────
class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  const _ConversationTile({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final last = conversation.lastMessage;
    final timeStr = last == null ? '' : _formatTime(last.timestamp);
    final hasUnread = conversation.hasUnread;
    final gradient = _avatarGradient(conversation.organizerName);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: hasUnread
          ? AppTheme.primaryContainer.withValues(alpha: 0.45)
          : Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ConversationScreen(conversationId: conversation.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.md, vertical: AppTheme.sm + 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gradient avatar
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: gradient[0].withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    conversation.organizerName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.organizerName,
                            style: AppTheme.titleMedium.copyWith(
                              fontWeight: hasUnread
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          timeStr,
                          style: AppTheme.labelSmall.copyWith(
                            color: hasUnread
                                ? AppTheme.primary
                                : AppTheme.textHint,
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusFull),
                      ),
                      child: Text(
                        conversation.opportunityTitle,
                        style: AppTheme.labelSmall.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            last == null
                                ? ''
                                : (last.isFromOrganizer
                                    ? last.content
                                    : 'You: ${last.content}'),
                            style: AppTheme.bodyMedium.copyWith(
                              color: hasUnread
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasUnread)
                          Container(
                            width: 9, height: 9,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppTheme.primary, AppTheme.primaryLight],
                              ),
                              shape: BoxShape.circle,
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
      ),
    );
  }

  static List<Color> _avatarGradient(String name) {
    const gradients = [
      [Color(0xFF5B21B6), Color(0xFF8B5CF6)],
      [Color(0xFFEC4899), Color(0xFFF97316)],
      [Color(0xFF0D9488), Color(0xFF2DD4BF)],
      [Color(0xFF16A34A), Color(0xFF22C55E)],
      [Color(0xFF2563EB), Color(0xFF60A5FA)],
      [Color(0xFFD97706), Color(0xFFFBBF24)],
      [Color(0xFFDC2626), Color(0xFFF87171)],
      [Color(0xFF7C3AED), Color(0xFFA78BFA)],
    ];
    return gradients[name.codeUnitAt(0) % gradients.length];
  }

  String _formatTime(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('MMM d').format(t);
  }
}

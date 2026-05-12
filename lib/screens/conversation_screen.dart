import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../providers/message_provider.dart';
import '../providers/user_provider.dart';
import '../services/ai_service.dart';
import '../services/connectivity_service.dart';
import '../models/message.dart';

class ConversationScreen extends StatefulWidget {
  final String conversationId;
  const ConversationScreen({super.key, required this.conversationId});

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _ctrl        = TextEditingController();
  final _scrollCtrl  = ScrollController();
  bool _sending      = false;

  // AI suggestion chips
  List<String> _suggestions   = [];
  bool _loadingSuggestions     = false;
  String? _lastSuggestionMsgId; // avoid re-fetching same message

  @override
  void initState() {
    super.initState();
    // Load suggestions for the first organizer message (if any)
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSuggestions());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── Send volunteer message ─────────────────────────────────────────────────
  void _send([String? presetText]) {
    final text = (presetText ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    if (!context.read<ConnectivityService>().isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('You\'re offline. Connect to send messages.'),
        backgroundColor: AppTheme.error,
      ));
      return;
    }
    final userName = context.read<UserProvider>().name;
    _ctrl.clear();
    setState(() { _sending = true; _suggestions = []; });
    context.read<MessageProvider>().sendMessage(widget.conversationId, text, userName);
    setState(() => _sending = false);
    _scrollToBottom();
  }

  // ── Fetch AI reply suggestions when organizer's message arrives ────────────
  Future<void> _refreshSuggestions() async {
    final conv = context.read<MessageProvider>().getById(widget.conversationId);
    if (conv == null) return;

    // Find last organizer message
    Message? lastOrg;
    for (final m in conv.messages.reversed) {
      if (m.isFromOrganizer) { lastOrg = m; break; }
    }
    if (lastOrg == null) return;
    if (lastOrg.id == _lastSuggestionMsgId) return; // already loaded for this msg

    setState(() { _loadingSuggestions = true; _suggestions = []; });
    _lastSuggestionMsgId = lastOrg.id;

    final chips = await AiService.volunteerSuggestions(
      opportunityTitle: conv.opportunityTitle,
      lastOrgMessage: lastOrg.content,
    );

    if (mounted) setState(() { _suggestions = chips; _loadingSuggestions = false; });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MessageProvider>();
    final conv     = provider.getById(widget.conversationId);
    final isTyping = provider.isTyping(widget.conversationId);

    if (conv == null) {
      return const Scaffold(body: Center(child: Text('Conversation not found')));
    }

    // Scroll + refresh suggestions when messages change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
      _refreshSuggestions();
    });

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(conv.organizerName,
                style: AppTheme.titleMedium.copyWith(color: Colors.white)),
            Text(conv.opportunityTitle,
                style: AppTheme.labelSmall
                    .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                overflow: TextOverflow.ellipsis),
          ],
        ),
        actions: [
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Opportunity context chip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.md, vertical: AppTheme.sm),
            color: AppTheme.primaryContainer,
            child: Row(children: [
              const Icon(Icons.volunteer_activism, size: 14, color: AppTheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(conv.opportunityTitle,
                    style: AppTheme.labelMedium.copyWith(color: AppTheme.primary),
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),

          // Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(AppTheme.md),
              itemCount: conv.messages.length + (isTyping ? 1 : 0),
              itemBuilder: (_, i) {
                // Typing indicator bubble at the end
                if (isTyping && i == conv.messages.length) {
                  return _TypingBubble(organizerInitial: conv.organizerName[0].toUpperCase());
                }

                final msg = conv.messages[i];
                final showDate = i == 0 ||
                    !_sameDay(conv.messages[i - 1].timestamp, msg.timestamp);
                return Column(
                  children: [
                    if (showDate) _DateDivider(date: msg.timestamp),
                    _MessageBubble(
                      message: msg,
                      organizerInitial: conv.organizerName[0].toUpperCase(),
                    ),
                  ],
                );
              },
            ),
          ),

          // AI suggestion chips (shown when last message is from organizer)
          if (!isTyping && (_suggestions.isNotEmpty || _loadingSuggestions))
            _SuggestionChips(
              suggestions: _suggestions,
              isLoading: _loadingSuggestions,
              onTap: (text) => _send(text),
            ),

          // Input bar
          _InputBar(ctrl: _ctrl, sending: _sending, onSend: () => _send()),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── Typing indicator bubble ───────────────────────────────────────────────────
class _TypingBubble extends StatefulWidget {
  final String organizerInitial;
  const _TypingBubble({required this.organizerInitial});

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Organizer avatar
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
            child: Text(widget.organizerInitial,
                style: AppTheme.labelSmall.copyWith(color: AppTheme.primary)),
          ),
          const SizedBox(width: AppTheme.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4, offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _anim,
                  builder: (_, __) => Row(
                    children: List.generate(3, (i) {
                      final delay = i * 0.33;
                      final t = (_anim.value - delay).clamp(0.0, 1.0);
                      final opacity = t < 0.5 ? t * 2 : (1 - t) * 2;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.primary.withValues(alpha: opacity.clamp(0.2, 1.0)),
                        ),
                      );
                    }),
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

// ── AI suggestion chips ───────────────────────────────────────────────────────
class _SuggestionChips extends StatelessWidget {
  final List<String> suggestions;
  final bool isLoading;
  final void Function(String) onTap;

  const _SuggestionChips({
    required this.suggestions,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppTheme.md, AppTheme.xs, AppTheme.md, AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.quickreply_rounded,
                size: 11, color: AppTheme.primary),
            const SizedBox(width: 4),
            Text('Quick Replies',
                style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          if (isLoading)
            Row(children: [
              const SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5,
                    color: AppTheme.primary),
              ),
              const SizedBox(width: 6),
              Text('Loading…',
                  style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
            ])
          else
            Wrap(
              spacing: AppTheme.sm,
              runSpacing: 4,
              children: suggestions.map((s) => GestureDetector(
                onTap: () => onTap(s),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.25)),
                  ),
                  child: Text(s,
                      style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ),
              )).toList(),
            ),
        ],
      ),
    );
  }
}

// ── Date divider ──────────────────────────────────────────────────────────────
class _DateDivider extends StatelessWidget {
  final DateTime date;
  const _DateDivider({required this.date});

  @override
  Widget build(BuildContext context) {
    final now  = DateTime.now();
    final diff = now.difference(date).inDays;
    final label = diff == 0 ? 'Today'
        : diff == 1 ? 'Yesterday'
        : DateFormat('MMM d, yyyy').format(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.md),
      child: Row(children: [
        Expanded(child: Divider(color: AppTheme.divider, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm),
          child: Text(label,
              style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
        ),
        Expanded(child: Divider(color: AppTheme.divider, height: 1)),
      ]),
    );
  }
}

// ── Message bubble ────────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final Message message;
  final String organizerInitial;
  const _MessageBubble({required this.message, required this.organizerInitial});

  @override
  Widget build(BuildContext context) {
    final isMe   = !message.isFromOrganizer;
    final timeStr = DateFormat('h:mm a').format(message.timestamp);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
              child: Text(organizerInitial,
                  style: AppTheme.labelSmall.copyWith(color: AppTheme.primary)),
            ),
            const SizedBox(width: AppTheme.xs),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.md, vertical: AppTheme.sm + 2),
                  decoration: BoxDecoration(
                    color: isMe ? AppTheme.primary : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4, offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.content,
                    style: AppTheme.bodyLarge.copyWith(
                      color: isMe ? Colors.white : AppTheme.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(timeStr,
                        style: AppTheme.labelSmall
                            .copyWith(color: AppTheme.textHint)),
                  ],
                ),
              ],
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: AppTheme.xs),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
              child: Text('Y',
                  style: AppTheme.labelSmall.copyWith(color: AppTheme.primary)),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool sending;
  final VoidCallback onSend;
  const _InputBar(
      {required this.ctrl, required this.sending, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppTheme.md,
        right: AppTheme.sm,
        top: AppTheme.sm,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppTheme.sm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Write a message…',
                hintStyle:
                    AppTheme.bodyMedium.copyWith(color: AppTheme.textHint),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide:
                      const BorderSide(color: AppTheme.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.md, vertical: AppTheme.sm),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: AppTheme.xs),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: IconButton(
              onPressed: sending ? null : onSend,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

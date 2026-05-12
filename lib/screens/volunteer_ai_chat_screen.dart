import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';

// ── Public entry point ─────────────────────────────────────────────────────────

/// Full-screen Volunteer Connect AI chat experience.
///
/// Features:
///   • Gradient hero app bar with animated AI avatar
///   • User / assistant message bubbles with timestamps
///   • Animated typing / loading indicator
///   • Quick reply suggestion chips (shown on empty state)
///   • Long-press to copy any message
///   • Reset / new conversation option
///   • Smooth auto-scroll to latest message
class VolunteerAIChatScreen extends StatelessWidget {
  const VolunteerAIChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(),
      child: const _ChatView(),
    );
  }
}

// ── Chat view ──────────────────────────────────────────────────────────────────

class _ChatView extends StatefulWidget {
  const _ChatView();

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> with TickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();

  late AnimationController _sendBtnCtrl;
  late Animation<double> _sendBtnScale;

  static const _quickReplies = [
    '👋 Hello!',
    'How do I register for an event?',
    'Where can I see my volunteer hours?',
    'Can I cancel my registration?',
    'How do I contact an organizer?',
    'Tell me about AI Team Formation',
  ];

  @override
  void initState() {
    super.initState();
    _sendBtnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _sendBtnScale = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _sendBtnCtrl, curve: Curves.easeInOut),
    );

    _inputCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    _sendBtnCtrl.dispose();
    super.dispose();
  }

  void _send([String? override]) {
    final text = override ?? _inputCtrl.text;
    if (text.trim().isEmpty) return;

    context.read<ChatProvider>().sendMessage(text);
    _inputCtrl.clear();
    _focusNode.requestFocus();

    // Scroll after the new bubble renders
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom({bool animated = true}) {
    if (!_scrollCtrl.hasClients) return;
    if (animated) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    } else {
      _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent + 120);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();

    // Auto-scroll whenever messages change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (chat.isSending || chat.messages.isNotEmpty) _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Column(
        children: [
          _buildAppBar(context, chat),
          Expanded(
            child: chat.isEmpty
                ? _buildWelcomeState()
                : _buildMessageList(chat),
          ),
          _buildQuickReplies(),
          _buildInputBar(chat),
        ],
      ),
    );
  }

  // ── Gradient app bar ────────────────────────────────────────────────────────

  Widget _buildAppBar(BuildContext context, ChatProvider chat) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1060), Color(0xFF5B5EFF), Color(0xFF8B8FFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, AppTheme.sm, AppTheme.sm),
          child: Row(
            children: [
              // Back button
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
                onPressed: () => Navigator.of(context).pop(),
              ),
              // AI avatar
              _AIAvatar(),
              const SizedBox(width: AppTheme.sm),
              // Title + status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Volunteer Connect AI',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 7, height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4ADE80),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          chat.isSending ? 'Typing…' : 'Online · Always here to help',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Reset button
              if (!chat.isEmpty)
                IconButton(
                  tooltip: 'New Conversation',
                  icon: const Icon(Icons.refresh_rounded,
                      color: Colors.white, size: 20),
                  onPressed: () => _confirmReset(context, chat),
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }

  // ── Welcome / empty state ───────────────────────────────────────────────────

  Widget _buildWelcomeState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.lg),
      child: Column(
        children: [
          const SizedBox(height: AppTheme.lg),
          // Large AI avatar
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.support_agent_rounded,
                color: Colors.white, size: 46),
          ),
          const SizedBox(height: AppTheme.lg),
          Text(
            'Volunteer Connect AI',
            style: AppTheme.headlineMedium.copyWith(fontSize: 22),
          ),
          const SizedBox(height: AppTheme.sm),
          Text(
            'Your smart assistant for everything volunteering.\nAsk me about events, registrations, hours, teams, and more!',
            textAlign: TextAlign.center,
            style: AppTheme.bodyMedium.copyWith(height: 1.6),
          ),
          const SizedBox(height: AppTheme.xl),
          // Capability pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _CapabilityChip(icon: Icons.event_rounded, label: 'Events'),
              _CapabilityChip(icon: Icons.how_to_reg_rounded, label: 'Registrations'),
              _CapabilityChip(icon: Icons.access_time_rounded, label: 'Hours'),
              _CapabilityChip(icon: Icons.groups_rounded, label: 'Teams'),
              _CapabilityChip(icon: Icons.workspace_premium_rounded, label: 'Certificates'),
              _CapabilityChip(icon: Icons.chat_rounded, label: 'Organizer Help'),
            ],
          ),
        ],
      ),
    );
  }

  // ── Quick reply chips ───────────────────────────────────────────────────────

  Widget _buildQuickReplies() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick questions',
            style: AppTheme.labelSmall.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _quickReplies.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _QuickReplyChip(
                label: _quickReplies[i],
                onTap: () => _send(_quickReplies[i]),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.sm),
        ],
      ),
    );
  }

  // ── Message list ────────────────────────────────────────────────────────────

  Widget _buildMessageList(ChatProvider chat) {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(
          AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.sm),
      itemCount: chat.messages.length,
      itemBuilder: (_, i) {
        final msg = chat.messages[i];
        final showAvatar = msg.isAssistant &&
            (i == 0 || chat.messages[i - 1].isUser);
        return _MessageBubble(
          key: ValueKey(msg.id),
          message: msg,
          showAvatar: showAvatar,
        );
      },
    );
  }

  // ── Input bar ───────────────────────────────────────────────────────────────

  Widget _buildInputBar(ChatProvider chat) {
    final hasText = _inputCtrl.text.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        border: Border(
            top: BorderSide(color: AppTheme.divider, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        AppTheme.md,
        AppTheme.sm,
        AppTheme.sm,
        AppTheme.sm + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Text field
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 120),
              child: TextField(
                controller: _inputCtrl,
                focusNode: _focusNode,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                style: AppTheme.bodyLarge.copyWith(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Ask me anything about volunteering…',
                  hintStyle:
                      AppTheme.bodyMedium.copyWith(fontSize: 13),
                  filled: true,
                  fillColor: AppTheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.md, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                    borderSide: BorderSide(color: AppTheme.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                    borderSide:
                        const BorderSide(color: AppTheme.primary, width: 1.5),
                  ),
                ),
                onSubmitted: chat.isSending ? null : (_) => _send(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Send button
          GestureDetector(
            onTapDown: (_) => _sendBtnCtrl.forward(),
            onTapUp: (_) {
              _sendBtnCtrl.reverse();
              if (!chat.isSending) _send();
            },
            onTapCancel: () => _sendBtnCtrl.reverse(),
            child: ScaleTransition(
              scale: _sendBtnScale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: hasText && !chat.isSending
                      ? AppTheme.primaryGradient
                      : null,
                  color: hasText && !chat.isSending
                      ? null
                      : AppTheme.divider,
                  shape: BoxShape.circle,
                  boxShadow: hasText && !chat.isSending
                      ? [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.40),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  Icons.send_rounded,
                  size: 18,
                  color: hasText && !chat.isSending
                      ? Colors.white
                      : AppTheme.textHint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Dialogs ─────────────────────────────────────────────────────────────────

  void _confirmReset(BuildContext context, ChatProvider chat) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Start New Conversation?'),
        content: const Text(
            'This will clear the current chat history. You can always start fresh anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              chat.resetSession();
            },
            child: Text('Clear Chat',
                style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }
}

// ── Message bubble ─────────────────────────────────────────────────────────────

class _MessageBubble extends StatefulWidget {
  final ChatMessage message;
  final bool showAvatar;

  const _MessageBubble({
    super.key,
    required this.message,
    required this.showAvatar,
  });

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..forward();

    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: widget.message.isUser
          ? const Offset(0.06, 0)
          : const Offset(-0.06, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.isUser;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              // AI avatar (left side)
              if (!isUser) ...[
                if (widget.showAvatar)
                  _AIAvatar(size: 30)
                else
                  const SizedBox(width: 30),
                const SizedBox(width: 8),
              ],
              // Bubble
              Flexible(
                child: GestureDetector(
                  onLongPress: widget.message.isLoading
                      ? null
                      : () => _copyToClipboard(context, widget.message.content),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: isUser ? AppTheme.primaryGradient : null,
                      color: isUser ? null : AppTheme.cardBg,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 18),
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: AppTheme.divider, width: 0.8),
                      boxShadow: [
                        BoxShadow(
                          color: isUser
                              ? AppTheme.primary.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.04),
                          blurRadius: isUser ? 10 : 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: widget.message.isLoading
                        ? _TypingIndicator()
                        : Text(
                            widget.message.content,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: isUser
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                  ),
                ),
              ),
              // Timestamp (user side)
              if (isUser && !widget.message.isLoading) ...[
                const SizedBox(width: 6),
                Text(
                  _formatTime(widget.message.timestamp),
                  style: AppTheme.labelSmall.copyWith(fontSize: 10),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Message copied'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  static String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

// ── Animated typing indicator (three bouncing dots) ────────────────────────────

class _TypingIndicator extends StatefulWidget {
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final delay = i * 0.22;
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final phase = (_ctrl.value - delay).clamp(0.0, 1.0);
              final bounce =
                  (phase < 0.5 ? phase * 2 : (1 - phase) * 2).clamp(0.0, 1.0);
              return Padding(
                padding: EdgeInsets.only(right: i < 2 ? 5.0 : 0),
                child: Transform.translate(
                  offset: Offset(0, -5 * bounce),
                  child: Container(
                    width: 7, height: 7,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

// ── Shared AI avatar ───────────────────────────────────────────────────────────

class _AIAvatar extends StatelessWidget {
  final double size;
  const _AIAvatar({this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5B5EFF), Color(0xFF8B8FFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.support_agent_rounded,
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}

// ── Quick reply chip ───────────────────────────────────────────────────────────

class _QuickReplyChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickReplyChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(
              color: AppTheme.primary.withValues(alpha: 0.25), width: 1),
        ),
        child: Text(
          label,
          style: AppTheme.labelMedium.copyWith(
            color: AppTheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// ── Capability chip (welcome screen) ──────────────────────────────────────────

class _CapabilityChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _CapabilityChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: AppTheme.divider, width: 1),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

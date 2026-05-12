import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/message.dart';
import '../services/ai_service.dart';

class MessageProvider extends ChangeNotifier {
  final FirestoreRepository? _repo;

  final List<Conversation> _conversations = [];
  final Set<String> _typingIds = {};

  /// convId → subscription to its messages subcollection
  final Map<String, StreamSubscription<List<Message>>> _msgSubs = {};
  StreamSubscription<List<Conversation>>? _convSub;

  String _participantEmail = '';

  MessageProvider({FirestoreRepository? repo}) : _repo = repo {
    if (!kUseFirebase) {
      _conversations.addAll(_buildSeed());
    }
  }

  // ── Init for a logged-in user ──────────────────────────────────────────────

  void setUser(String email) {
    if (_participantEmail == email.toLowerCase()) return;
    _participantEmail = email.toLowerCase();
    if (kUseFirebase) _listenToConversations();
  }

  void _listenToConversations() {
    final repo = _repo;
    if (repo == null || _participantEmail.isEmpty) return;

    _convSub?.cancel();
    _convSub = repo.conversationsStream(_participantEmail).listen((incoming) {
      // Add new conversations; update existing metadata
      for (final conv in incoming) {
        final idx = _conversations.indexWhere((c) => c.id == conv.id);
        if (idx == -1) {
          _conversations.add(conv);
          _subscribeToMessages(conv.id);
        }
        // metadata (title, organizer) is already up to date from the stream
      }
      // Remove conversations no longer in Firestore
      final ids = incoming.map((c) => c.id).toSet();
      _conversations.removeWhere((c) => !ids.contains(c.id));

      notifyListeners();
    });
  }

  void _subscribeToMessages(String convId) {
    if (_msgSubs.containsKey(convId)) return;
    final repo = _repo;
    if (repo == null) return;

    _msgSubs[convId] = repo.messagesStream(convId).listen((msgs) {
      final conv = _conversations.firstWhere(
        (c) => c.id == convId,
        orElse: () => Conversation(
          id: convId,
          opportunityId: '',
          opportunityTitle: '',
          organizerName: '',
          organizerEmail: '',
          messages: [],
        ),
      );
      conv.messages
        ..clear()
        ..addAll(msgs);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _convSub?.cancel();
    for (final s in _msgSubs.values) {
      s.cancel();
    }
    super.dispose();
  }

  // ── Public getters ─────────────────────────────────────────────────────────

  List<Conversation> get conversations => List.unmodifiable(_conversations);
  int get unreadCount => _conversations.where((c) => c.hasUnread).length;
  bool isTyping(String conversationId) => _typingIds.contains(conversationId);

  Conversation? getById(String id) {
    for (final c in _conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  Conversation? getByOpportunityId(String opportunityId) {
    for (final c in _conversations) {
      if (c.opportunityId == opportunityId) return c;
    }
    return null;
  }

  // ── Send a volunteer message → triggers AI organizer reply ─────────────────

  void sendMessage(String conversationId, String content, String senderName) {
    final conv = getById(conversationId);
    if (conv == null) return;

    final msg = Message(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      senderName: senderName,
      content: content,
      timestamp: DateTime.now(),
      isFromOrganizer: false,
    );

    conv.messages.add(msg);
    _typingIds.add(conversationId);
    notifyListeners();

    if (kUseFirebase) _repo?.addMessage(conversationId, msg);

    _scheduleAiReply(conv, content);
  }

  // ── Start or get a conversation ────────────────────────────────────────────

  Conversation startOrGetConversation({
    required String opportunityId,
    required String opportunityTitle,
    required String organizerName,
    required String organizerEmail,
    required String firstMessage,
    required String senderName,
  }) {
    final existing = getByOpportunityId(opportunityId);
    if (existing != null) {
      sendMessage(existing.id, firstMessage, senderName);
      return existing;
    }

    final conv = Conversation(
      id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
      opportunityId: opportunityId,
      opportunityTitle: opportunityTitle,
      organizerName: organizerName,
      organizerEmail: organizerEmail,
      participantEmail: _participantEmail,
      messages: [
        Message(
          id: 'msg_0',
          senderName: senderName,
          content: firstMessage,
          timestamp: DateTime.now(),
          isFromOrganizer: false,
        ),
      ],
    );

    _conversations.insert(0, conv);
    _typingIds.add(conv.id);
    notifyListeners();

    if (kUseFirebase) {
      _repo?.createConversation(conv);
      _repo?.addMessage(conv.id, conv.messages.first);
      _subscribeToMessages(conv.id);
    }

    _scheduleAiReply(conv, firstMessage);
    return conv;
  }

  // ── Auto-create conversation on registration ───────────────────────────────

  void createRegistrationConversation({
    required String opportunityId,
    required String opportunityTitle,
    required String organizerName,
    required String organizerEmail,
    required String volunteerName,
    required String date,
    required String location,
  }) {
    if (getByOpportunityId(opportunityId) != null) return;

    final conv = Conversation(
      id: 'conv_reg_${DateTime.now().millisecondsSinceEpoch}',
      opportunityId: opportunityId,
      opportunityTitle: opportunityTitle,
      organizerName: organizerName,
      organizerEmail: organizerEmail,
      participantEmail: _participantEmail,
      messages: [],
    );

    _conversations.insert(0, conv);
    _typingIds.add(conv.id);
    notifyListeners();

    if (kUseFirebase) {
      _repo?.createConversation(conv);
      _subscribeToMessages(conv.id);
    }

    _scheduleRegistrationWelcome(
      conv: conv,
      volunteerName: volunteerName,
      date: date,
      location: location,
    );
  }

  // ── Internal: registration welcome ────────────────────────────────────────

  Future<void> _scheduleRegistrationWelcome({
    required Conversation conv,
    required String volunteerName,
    required String date,
    required String location,
  }) async {
    final welcome = await AiService.registrationWelcome(
      opportunityTitle: conv.opportunityTitle,
      organizerName: conv.organizerName,
      volunteerName: volunteerName,
      date: date,
      location: location,
    );

    final msg = Message(
      id: '${DateTime.now().millisecondsSinceEpoch}_reg_welcome',
      senderName: conv.organizerName,
      content: welcome,
      timestamp: DateTime.now(),
      isFromOrganizer: true,
      isAiGenerated: true,
    );

    _typingIds.remove(conv.id);
    conv.messages.add(msg);
    notifyListeners();

    if (kUseFirebase) _repo?.addMessage(conv.id, msg);
  }

  // ── Internal: AI organizer reply ──────────────────────────────────────────

  Future<void> _scheduleAiReply(Conversation conv, String userMessage) async {
    final history = _buildHistory(conv);

    final reply = await AiService.organizerReply(
      opportunityTitle: conv.opportunityTitle,
      organizerName: conv.organizerName,
      volunteerMessage: userMessage,
      history: history,
    );

    final msg = Message(
      id: '${DateTime.now().millisecondsSinceEpoch}_ai',
      senderName: conv.organizerName,
      content: reply,
      timestamp: DateTime.now(),
      isFromOrganizer: true,
      isAiGenerated: true,
    );

    _typingIds.remove(conv.id);
    conv.messages.add(msg);
    notifyListeners();

    if (kUseFirebase) _repo?.addMessage(conv.id, msg);
  }

  List<Map<String, String>> _buildHistory(Conversation conv) {
    final msgs = conv.messages;
    final recent = msgs.length > 8 ? msgs.sublist(msgs.length - 8) : msgs;
    return recent
        .map((m) => {
              'role': m.isFromOrganizer ? 'assistant' : 'user',
              'content': m.content,
            })
        .toList();
  }

  // ── Seed (local / kUseFirebase = false) ───────────────────────────────────

  static List<Conversation> _buildSeed() {
    final now = DateTime.now();
    return [
      Conversation(
        id: 'seed_1',
        opportunityId: '1',
        opportunityTitle: 'Food Bank Distribution Drive',
        organizerName: 'Sarah Chen',
        organizerEmail: 'volunteer@cityfoodbank.org',
        messages: [
          Message(
            id: 'sm1',
            senderName: 'You',
            content:
                'Hi! I\'m signed up for this Saturday. Is there anything I should bring?',
            timestamp: now.subtract(const Duration(hours: 2)),
            isFromOrganizer: false,
          ),
          Message(
            id: 'sm2',
            senderName: 'Sarah Chen',
            content:
                'Hi! Great to hear from you 😊 Just bring comfortable clothes and closed-toe shoes — we provide everything else. See you Saturday!',
            timestamp: now.subtract(const Duration(hours: 1, minutes: 45)),
            isFromOrganizer: true,
          ),
        ],
      ),
      Conversation(
        id: 'seed_2',
        opportunityId: '3',
        opportunityTitle: 'Tutoring Program for Kids',
        organizerName: 'Marcus Webb',
        organizerEmail: 'tutors@brightfutures.org',
        messages: [
          Message(
            id: 'sm3',
            senderName: 'Marcus Webb',
            content:
                'Hi! We noticed you\'re interested in our tutoring program. We\'d love to schedule a quick orientation — when are you available?',
            timestamp: now.subtract(const Duration(days: 1)),
            isFromOrganizer: true,
          ),
        ],
      ),
    ];
  }
}

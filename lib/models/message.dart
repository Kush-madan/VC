import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String id;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final bool isFromOrganizer;
  final bool isAiGenerated;

  const Message({
    required this.id,
    required this.senderName,
    required this.content,
    required this.timestamp,
    required this.isFromOrganizer,
    this.isAiGenerated = false,
  });

  Map<String, dynamic> toMap() => {
        'senderName': senderName,
        'content': content,
        'timestamp': Timestamp.fromDate(timestamp),
        'isFromOrganizer': isFromOrganizer,
        'isAiGenerated': isAiGenerated,
      };

  factory Message.fromMap(Map<String, dynamic> map, String docId) => Message(
        id: docId,
        senderName: map['senderName'] as String,
        content: map['content'] as String,
        timestamp: (map['timestamp'] as Timestamp).toDate(),
        isFromOrganizer: map['isFromOrganizer'] as bool,
        isAiGenerated: map['isAiGenerated'] as bool? ?? false,
      );
}

class Conversation {
  final String id;
  final String opportunityId;
  final String opportunityTitle;
  final String organizerName;
  final String organizerEmail;
  final String participantEmail;
  final List<Message> messages;

  Conversation({
    required this.id,
    required this.opportunityId,
    required this.opportunityTitle,
    required this.organizerName,
    required this.organizerEmail,
    this.participantEmail = '',
    required this.messages,
  });

  Message? get lastMessage => messages.isEmpty ? null : messages.last;
  bool get hasUnread => messages.isNotEmpty && messages.last.isFromOrganizer;

  Map<String, dynamic> toMap() => {
        'opportunityId': opportunityId,
        'opportunityTitle': opportunityTitle,
        'organizerName': organizerName,
        'organizerEmail': organizerEmail,
        'participantEmail': participantEmail,
        'lastUpdated': FieldValue.serverTimestamp(),
      };

  factory Conversation.fromMap(Map<String, dynamic> map, String docId) =>
      Conversation(
        id: docId,
        opportunityId: map['opportunityId'] as String,
        opportunityTitle: map['opportunityTitle'] as String,
        organizerName: map['organizerName'] as String,
        organizerEmail: map['organizerEmail'] as String,
        participantEmail: map['participantEmail'] as String? ?? '',
        messages: [],
      );
}

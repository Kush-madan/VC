import 'package:cloud_firestore/cloud_firestore.dart';

class Experience {
  final String id;
  final String authorName;
  final String content;
  final DateTime postedAt;
  final String opportunityTitle;
  int likes;
  bool likedByMe;

  Experience({
    required this.id,
    required this.authorName,
    required this.content,
    required this.postedAt,
    required this.opportunityTitle,
    this.likes = 0,
    this.likedByMe = false,
  });

  Map<String, dynamic> toMap() => {
        'authorName': authorName,
        'content': content,
        'postedAt': Timestamp.fromDate(postedAt),
        'opportunityTitle': opportunityTitle,
        'likes': likes,
        // likedBy is managed separately as an array of emails in Firestore
      };

  factory Experience.fromMap(
    Map<String, dynamic> map,
    String docId, {
    String? currentUserEmail,
  }) {
    final likedBy = (map['likedBy'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    return Experience(
      id: docId,
      authorName: map['authorName'] as String,
      content: map['content'] as String,
      postedAt: (map['postedAt'] as Timestamp).toDate(),
      opportunityTitle: map['opportunityTitle'] as String,
      likes: (map['likes'] as num?)?.toInt() ?? 0,
      likedByMe: currentUserEmail != null &&
          likedBy.contains(currentUserEmail.toLowerCase()),
    );
  }
}

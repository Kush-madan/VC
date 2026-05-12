import 'package:cloud_firestore/cloud_firestore.dart';

class Opportunity {
  final String id;
  final String title;
  final String organization;
  final String description;
  final DateTime date;
  final String location;
  final int totalSpots;
  int registeredCount;
  final String category;
  final String imageEmoji;
  final double hoursCommitment;
  final String contactEmail;
  final bool featured;
  final String difficulty; // 'Beginner' | 'Intermediate' | 'Advanced'

  Opportunity({
    required this.id,
    required this.title,
    required this.organization,
    required this.description,
    required this.date,
    required this.location,
    required this.totalSpots,
    this.registeredCount = 0,
    required this.category,
    required this.imageEmoji,
    required this.hoursCommitment,
    required this.contactEmail,
    this.featured = false,
    this.difficulty = 'Beginner',
  });

  int get availableSpots => totalSpots - registeredCount;
  bool get isFull => availableSpots <= 0;
  int get pointsReward => (hoursCommitment * 15).toInt() + 20;

  Map<String, dynamic> toMap() => {
        'title': title,
        'organization': organization,
        'description': description,
        'date': Timestamp.fromDate(date),
        'location': location,
        'totalSpots': totalSpots,
        'registeredCount': registeredCount,
        'category': category,
        'imageEmoji': imageEmoji,
        'hoursCommitment': hoursCommitment,
        'contactEmail': contactEmail,
        'featured': featured,
        'difficulty': difficulty,
      };

  factory Opportunity.fromMap(Map<String, dynamic> map, String docId) =>
      Opportunity(
        id: docId,
        title: map['title'] as String,
        organization: map['organization'] as String,
        description: map['description'] as String,
        date: (map['date'] as Timestamp).toDate(),
        location: map['location'] as String,
        totalSpots: (map['totalSpots'] as num).toInt(),
        registeredCount: (map['registeredCount'] as num?)?.toInt() ?? 0,
        category: map['category'] as String,
        imageEmoji: map['imageEmoji'] as String? ?? '',
        hoursCommitment: (map['hoursCommitment'] as num).toDouble(),
        contactEmail: map['contactEmail'] as String,
        featured: map['featured'] as bool? ?? false,
        difficulty: map['difficulty'] as String? ?? 'Beginner',
      );
}

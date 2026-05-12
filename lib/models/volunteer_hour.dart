class VolunteerHour {
  final String id;
  final String opportunityId;
  final String opportunityTitle;
  final DateTime date;
  final double hours;
  final String notes;

  VolunteerHour({
    required this.id,
    required this.opportunityId,
    required this.opportunityTitle,
    required this.date,
    required this.hours,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'opportunityId': opportunityId,
        'opportunityTitle': opportunityTitle,
        'date': date.toIso8601String(),
        'hours': hours,
        'notes': notes,
      };

  factory VolunteerHour.fromJson(Map<String, dynamic> j) => VolunteerHour(
        id: j['id'] as String,
        opportunityId: j['opportunityId'] as String,
        opportunityTitle: j['opportunityTitle'] as String,
        date: DateTime.parse(j['date'] as String),
        hours: (j['hours'] as num).toDouble(),
        notes: j['notes'] as String? ?? '',
      );
}

import 'package:cloud_firestore/cloud_firestore.dart';

enum HourRequestStatus { pending, approved, rejected }

class HourRequest {
  final String id;
  final String volunteerName;
  final String volunteerEmail;
  final String volunteerUid; // Firebase uid — used to write hours on approval
  final String opportunityId;
  final String opportunityTitle;
  final double hoursRequested;
  final DateTime eventDate;
  final String notes;
  final DateTime requestedAt;

  HourRequestStatus status;
  double? approvedHours;
  String? adminNote;
  DateTime? processedAt;

  /// Local file path of the photo the volunteer attached (not stored in Firestore)
  String? imagePath;

  /// AI-generated description if the attached photo was identified as a certificate
  String? certificateDescription;

  HourRequest({
    required this.id,
    required this.volunteerName,
    required this.volunteerEmail,
    this.volunteerUid = '',
    required this.opportunityId,
    required this.opportunityTitle,
    required this.hoursRequested,
    required this.eventDate,
    required this.notes,
    required this.requestedAt,
    this.status = HourRequestStatus.pending,
    this.approvedHours,
    this.adminNote,
    this.processedAt,
    this.imagePath,
    this.certificateDescription,
  });

  Map<String, dynamic> toMap() => {
        'volunteerName': volunteerName,
        'volunteerEmail': volunteerEmail,
        'volunteerUid': volunteerUid,
        'opportunityId': opportunityId,
        'opportunityTitle': opportunityTitle,
        'hoursRequested': hoursRequested,
        'eventDate': Timestamp.fromDate(eventDate),
        'notes': notes,
        'requestedAt': Timestamp.fromDate(requestedAt),
        'status': status.name,
        'approvedHours': approvedHours,
        'adminNote': adminNote,
        'processedAt':
            processedAt != null ? Timestamp.fromDate(processedAt!) : null,
        'certificateDescription': certificateDescription,
      };

  factory HourRequest.fromMap(Map<String, dynamic> map, String docId) =>
      HourRequest(
        id: docId,
        volunteerName: map['volunteerName'] as String,
        volunteerEmail: map['volunteerEmail'] as String,
        volunteerUid: map['volunteerUid'] as String? ?? '',
        opportunityId: map['opportunityId'] as String,
        opportunityTitle: map['opportunityTitle'] as String,
        hoursRequested: (map['hoursRequested'] as num).toDouble(),
        eventDate: (map['eventDate'] as Timestamp).toDate(),
        notes: map['notes'] as String? ?? '',
        requestedAt: (map['requestedAt'] as Timestamp).toDate(),
        status: HourRequestStatus.values.firstWhere(
          (s) => s.name == (map['status'] as String? ?? 'pending'),
          orElse: () => HourRequestStatus.pending,
        ),
        approvedHours: (map['approvedHours'] as num?)?.toDouble(),
        adminNote: map['adminNote'] as String?,
        processedAt: (map['processedAt'] as Timestamp?)?.toDate(),
        certificateDescription: map['certificateDescription'] as String?,
      );
}

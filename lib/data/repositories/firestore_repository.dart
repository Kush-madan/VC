import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/experience.dart';
import '../../models/hour_request.dart';
import '../../models/message.dart';
import '../../models/opportunity.dart';
import '../../models/volunteer_hour.dart';

/// Central Firestore access layer.
/// All reads/writes use structured data models — no random JSON dumping.
class FirestoreRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection references ──────────────────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _oppsCol =>
      _db.collection('opportunities');

  CollectionReference<Map<String, dynamic>> get _expCol =>
      _db.collection('experiences');

  CollectionReference<Map<String, dynamic>> get _convCol =>
      _db.collection('conversations');

  CollectionReference<Map<String, dynamic>> get _hrCol =>
      _db.collection('hourRequests');

  CollectionReference<Map<String, dynamic>> _hoursCol(String uid) =>
      _db.collection('users').doc(uid).collection('hours');

  CollectionReference<Map<String, dynamic>> _regsCol(String uid) =>
      _db.collection('users').doc(uid).collection('registrations');

  CollectionReference<Map<String, dynamic>> _msgsCol(String convId) =>
      _convCol.doc(convId).collection('messages');

  // ══════════════════════════════════════════════════════════════════════════
  // OPPORTUNITIES
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Opportunity>> opportunitiesStream() =>
      _oppsCol.snapshots().map((snap) {
        final list = snap.docs
            .map((d) => Opportunity.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) => a.date.compareTo(b.date));
        return list;
      });

  Future<Opportunity?> getOpportunityById(String id) async {
    final doc = await _oppsCol.doc(id).get();
    if (!doc.exists) return null;
    return Opportunity.fromMap(doc.data()!, doc.id);
  }

  Future<void> updateRegisteredCount(String id, int delta) =>
      _oppsCol.doc(id).update({
        'registeredCount': FieldValue.increment(delta),
      });

  Future<void> addOpportunity(Opportunity opp) =>
      _oppsCol.doc(opp.id).set(opp.toMap());

  // ══════════════════════════════════════════════════════════════════════════
  // EXPERIENCES
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Experience>> experiencesStream({String? currentUserEmail}) =>
      _expCol.snapshots().map(
            (snap) {
              final list = snap.docs
                  .map((d) => Experience.fromMap(d.data(), d.id,
                      currentUserEmail: currentUserEmail))
                  .toList();
              list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
              return list;
            },
          );

  Future<void> addExperience(Experience exp) =>
      _expCol.doc(exp.id).set({...exp.toMap(), 'likedBy': []});

  Future<void> toggleExperienceLike(
      String expId, String userEmail, bool isLiking) =>
      _expCol.doc(expId).update({
        'likes': FieldValue.increment(isLiking ? 1 : -1),
        'likedBy': isLiking
            ? FieldValue.arrayUnion([userEmail.toLowerCase()])
            : FieldValue.arrayRemove([userEmail.toLowerCase()]),
      });

  Future<void> seedExperiencesIfEmpty() async {
    final snap = await _expCol.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final batch = _db.batch();
    final seed = [
      {
        'id': 'e1',
        'authorName': 'Priya S.',
        'content':
            'Volunteering at the food bank last Saturday was one of the most rewarding things I\'ve done this year. Seeing grateful smiles on families\' faces made every minute worth it. Highly recommend!',
        'postedAt': Timestamp.fromDate(DateTime(2026, 4, 27)),
        'opportunityTitle': 'Food Bank Distribution Drive',
        'likes': 14,
        'likedBy': [],
      },
      {
        'id': 'e2',
        'authorName': 'Arjun M.',
        'content':
            'The beach cleanup was fantastic — we removed over 200 kg of plastic in just 3 hours! The team spirit was incredible and I made lifelong friends. Can\'t wait for the next one.',
        'postedAt': Timestamp.fromDate(DateTime(2026, 4, 22)),
        'opportunityTitle': 'Beach Cleanup Initiative',
        'likes': 22,
        'likedBy': [],
      },
      {
        'id': 'e3',
        'authorName': 'Meena K.',
        'content':
            'I tutored 8-year-old Riya today and her eyes lit up when she finally understood multiplication. That moment is why I volunteer. This program is changing lives.',
        'postedAt': Timestamp.fromDate(DateTime(2026, 4, 19)),
        'opportunityTitle': 'Tutoring Program for Kids',
        'likes': 31,
        'likedBy': [],
      },
      {
        'id': 'e4',
        'authorName': 'Rahul T.',
        'content':
            'Spent the afternoon with Mr. Sharma at the senior home. He shared stories from the 1980s that had me in tears of laughter. These elders deserve so much more love and attention.',
        'postedAt': Timestamp.fromDate(DateTime(2026, 4, 15)),
        'opportunityTitle': 'Senior Care & Companionship',
        'likes': 19,
        'likedBy': [],
      },
    ];

    for (final e in seed) {
      final id = e['id'] as String;
      batch.set(_expCol.doc(id), Map<String, dynamic>.from(e)..remove('id'));
    }
    await batch.commit();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONVERSATIONS & MESSAGES
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Conversation>> conversationsStream(String participantEmail) =>
      _convCol
          .where('participantEmail', isEqualTo: participantEmail.toLowerCase())
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((d) => Conversation.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) {
          final aTime = a.lastMessage?.timestamp ?? DateTime(2000);
          final bTime = b.lastMessage?.timestamp ?? DateTime(2000);
          return bTime.compareTo(aTime);
        });
        return list;
      });

  Future<String> createConversation(Conversation conv) async {
    final ref = _convCol.doc(conv.id);
    await ref.set(conv.toMap());
    return ref.id;
  }

  Future<void> updateConversationTimestamp(String convId) =>
      _convCol.doc(convId).update({'lastUpdated': FieldValue.serverTimestamp()});

  Stream<List<Message>> messagesStream(String convId) =>
      _msgsCol(convId).orderBy('timestamp').snapshots().map((snap) =>
          snap.docs.map((d) => Message.fromMap(d.data(), d.id)).toList());

  Future<void> addMessage(String convId, Message msg) async {
    await _msgsCol(convId).doc(msg.id).set(msg.toMap());
    await updateConversationTimestamp(convId);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HOUR REQUESTS
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<HourRequest>> allHourRequestsStream() =>
      _hrCol.snapshots().map((snap) {
        final list = snap.docs
            .map((d) => HourRequest.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
        return list;
      });

  Stream<List<HourRequest>> userHourRequestsStream(String email) =>
      _hrCol.where('volunteerEmail', isEqualTo: email.toLowerCase())
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((d) => HourRequest.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
        return list;
      });

  Future<void> submitHourRequest(HourRequest req) =>
      _hrCol.doc(req.id).set(req.toMap());

  Future<void> approveHourRequest(
    String id, {
    required double hours,
    String? note,
    String? volunteerUid,
  }) async {
    await _hrCol.doc(id).update({
      'status': HourRequestStatus.approved.name,
      'approvedHours': hours,
      'adminNote': note,
      'processedAt': FieldValue.serverTimestamp(),
    });
    // Write approved hours to the volunteer's hours subcollection if uid known
    if (volunteerUid != null && volunteerUid.isNotEmpty) {
      final req = await _hrCol.doc(id).get();
      if (req.exists) {
        final data = req.data()!;
        await _hoursCol(volunteerUid).add({
          'opportunityId': data['opportunityId'],
          'opportunityTitle': data['opportunityTitle'],
          'date': data['eventDate'],
          'hours': hours,
          'notes': note != null ? 'Admin note: $note' : 'Approved by Admin',
        });
      }
    }
  }

  Future<void> rejectHourRequest(String id, {String? reason}) =>
      _hrCol.doc(id).update({
        'status': HourRequestStatus.rejected.name,
        'adminNote': reason,
        'processedAt': FieldValue.serverTimestamp(),
      });

  // ══════════════════════════════════════════════════════════════════════════
  // VOLUNTEER HOURS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> logHour(String uid, VolunteerHour h) =>
      _hoursCol(uid).doc(h.id).set({
        'opportunityId': h.opportunityId,
        'opportunityTitle': h.opportunityTitle,
        'date': Timestamp.fromDate(h.date),
        'hours': h.hours,
        'notes': h.notes,
      });

  Stream<List<VolunteerHour>> hoursStream(String uid) =>
      _hoursCol(uid).snapshots().map((snap) {
        final list = snap.docs
            .map((d) => VolunteerHour(
                  id: d.id,
                  opportunityId: d['opportunityId'] as String,
                  opportunityTitle: d['opportunityTitle'] as String,
                  date: (d['date'] as Timestamp).toDate(),
                  hours: (d['hours'] as num).toDouble(),
                  notes: d['notes'] as String? ?? '',
                ))
            .toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        return list;
      });

  // ══════════════════════════════════════════════════════════════════════════
  // REGISTRATIONS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> addRegistration(String uid, String opportunityId) =>
      _regsCol(uid)
          .doc(opportunityId)
          .set({'registeredAt': FieldValue.serverTimestamp()});

  Future<void> removeRegistration(String uid, String opportunityId) =>
      _regsCol(uid).doc(opportunityId).delete();

  Stream<Set<String>> registrationsStream(String uid) =>
      _regsCol(uid).snapshots().map(
            (snap) => snap.docs.map((d) => d.id).toSet(),
          );

  // ══════════════════════════════════════════════════════════════════════════
  // COMPASS TAGS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveCompassTags(String uid, List<String> tags) =>
      _db.collection('users').doc(uid).set({
        'compassTags': tags,
        'compassDone': true,
      }, SetOptions(merge: true));

  // ══════════════════════════════════════════════════════════════════════════
  // USER PROFILE (bonusPoints, hasSharedStory, maxStoryLikes, eventRegs)
  // ══════════════════════════════════════════════════════════════════════════

  Stream<Map<String, dynamic>?> userProfileStream(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((snap) => snap.data());

  Future<void> updateUserFields(String uid, Map<String, dynamic> data) =>
      _db.collection('users').doc(uid).set(data, SetOptions(merge: true));

  // ── Event registrations subcollection under users ─────────────────────────

  Future<void> addEventRegistration(
    String uid,
    String oppId,
    Map<String, dynamic> profile,
  ) =>
      _db
          .collection('users')
          .doc(uid)
          .collection('eventRegistrations')
          .doc(oppId)
          .set(profile);

  Future<void> removeEventRegistration(String uid, String oppId) =>
      _db
          .collection('users')
          .doc(uid)
          .collection('eventRegistrations')
          .doc(oppId)
          .delete();

  Future<List<Map<String, dynamic>>> getEventRegistrations(String oppId) async {
    // Query all users' eventRegistrations for a given opportunity.
    // For small-scale apps this is done via a collectionGroup query.
    final snap = await _db
        .collectionGroup('eventRegistrations')
        .where(FieldPath.documentId, isEqualTo: oppId)
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }
}

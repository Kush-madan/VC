import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/hour_request.dart';
import 'user_provider.dart';

class HourRequestProvider extends ChangeNotifier {
  final FirestoreRepository? _repo;

  final List<HourRequest> _requests = [];
  StreamSubscription<List<HourRequest>>? _sub;

  HourRequestProvider({FirestoreRepository? repo}) : _repo = repo {
    if (kUseFirebase && repo != null) {
      _listenAll(repo);
    }
  }

  void _listenAll(FirestoreRepository repo) {
    _sub?.cancel();
    _sub = repo.allHourRequestsStream().listen((list) {
      _requests
        ..clear()
        ..addAll(list);
      notifyListeners();
    });
  }

  /// Switch to a per-user stream (call after user logs in).
  void listenForUser(String email) {
    final repo = _repo;
    if (!kUseFirebase || repo == null || email.isEmpty) return;
    _sub?.cancel();
    _sub = repo.userHourRequestsStream(email).listen((list) {
      _requests
        ..clear()
        ..addAll(list);
      notifyListeners();
    });
  }

  /// Switch back to the all-requests stream (call when admin logs in).
  void listenAll() {
    final repo = _repo;
    if (!kUseFirebase || repo == null) return;
    _listenAll(repo);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ── Getters ────────────────────────────────────────────────────────────────

  List<HourRequest> get all =>
      List.unmodifiable(_requests.reversed.toList());

  List<HourRequest> get pending =>
      _requests.where((r) => r.status == HourRequestStatus.pending).toList();

  int get pendingCount => pending.length;

  List<HourRequest> forUser(String email) => _requests
      .where((r) => r.volunteerEmail.toLowerCase() == email.toLowerCase())
      .toList()
      .reversed
      .toList();

  bool hasRequestFor(String email, String opportunityId) => _requests.any(
        (r) =>
            r.volunteerEmail.toLowerCase() == email.toLowerCase() &&
            r.opportunityId == opportunityId,
      );

  HourRequest? requestFor(String email, String opportunityId) {
    try {
      return _requests.lastWhere(
        (r) =>
            r.volunteerEmail.toLowerCase() == email.toLowerCase() &&
            r.opportunityId == opportunityId,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> submitRequest({
    required String volunteerName,
    required String volunteerEmail,
    String volunteerUid = '',
    required String opportunityId,
    required String opportunityTitle,
    required double hoursRequested,
    required DateTime eventDate,
    String notes = '',
    String? imagePath,
    String? certificateDescription,
  }) async {
    final req = HourRequest(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      volunteerName: volunteerName,
      volunteerEmail: volunteerEmail.toLowerCase(),
      volunteerUid: volunteerUid,
      opportunityId: opportunityId,
      opportunityTitle: opportunityTitle,
      hoursRequested: hoursRequested,
      eventDate: eventDate,
      notes: notes,
      requestedAt: DateTime.now(),
      imagePath: imagePath,
      certificateDescription: certificateDescription,
    );

    final repo = _repo;
    if (kUseFirebase && repo != null) {
      await repo.submitHourRequest(req);
      // Stream will add it to _requests automatically
    } else {
      _requests.add(req);
      notifyListeners();
    }
  }

  // ── Approve ────────────────────────────────────────────────────────────────

  Future<void> approve(
    String id,
    UserProvider userProvider, {
    double? overrideHours,
    String? note,
  }) async {
    final req = _findById(id);
    if (req == null) return;

    final hours = overrideHours ?? req.hoursRequested;

    final repo = _repo;
    if (kUseFirebase && repo != null) {
      await repo.approveHourRequest(
        id,
        hours: hours,
        note: note,
        volunteerUid: req.volunteerUid.isNotEmpty ? req.volunteerUid : null,
      );
      // Firestore stream will update the local list
    } else {
      req.status = HourRequestStatus.approved;
      req.approvedHours = hours;
      req.adminNote = note;
      req.processedAt = DateTime.now();
      notifyListeners();
    }

    // Always credit the hours in UserProvider (local state / SharedPrefs path)
    userProvider.logHours(
      opportunityId: req.opportunityId,
      opportunityTitle: req.opportunityTitle,
      date: req.eventDate,
      hours: hours,
      notes: note != null ? 'Admin note: $note' : 'Approved by Admin',
      forEmail: req.volunteerEmail,
    );
  }

  // ── Reject ─────────────────────────────────────────────────────────────────

  Future<void> reject(String id, {String reason = ''}) async {
    final repo = _repo;
    if (kUseFirebase && repo != null) {
      await repo.rejectHourRequest(id,
          reason: reason.isNotEmpty ? reason : null);
    } else {
      final req = _findById(id);
      if (req == null) return;
      req.status = HourRequestStatus.rejected;
      req.adminNote = reason.isNotEmpty ? reason : null;
      req.processedAt = DateTime.now();
      notifyListeners();
    }
  }

  HourRequest? _findById(String id) {
    try {
      return _requests.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  void fetchHourRequests() => notifyListeners();
}

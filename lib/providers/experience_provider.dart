import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/experience.dart';

class ExperienceProvider extends ChangeNotifier {
  final FirestoreRepository? _repo;

  List<Experience> _experiences = [];
  StreamSubscription<List<Experience>>? _sub;
  String _currentUserEmail = '';

  ExperienceProvider({FirestoreRepository? repo}) : _repo = repo {
    // Always start with local seed so the screen is never blank while loading
    _experiences = List<Experience>.from(_localSeed);
    if (kUseFirebase && repo != null) {
      _initFirestore(repo);
    }
  }

  List<Experience> get experiences =>
      List.unmodifiable(_experiences);

  void setCurrentUser(String email) {
    if (_currentUserEmail == email) return;
    _currentUserEmail = email.toLowerCase();
    final repo = _repo;
    if (kUseFirebase && repo != null) {
      _sub?.cancel();
      _initFirestore(repo);
    }
  }

  Future<void> _initFirestore(FirestoreRepository repo) async {
    await repo.seedExperiencesIfEmpty();
    _sub?.cancel();
    _sub = repo
        .experiencesStream(currentUserEmail: _currentUserEmail)
        .listen(
      (list) {
        _experiences = list;
        notifyListeners();
      },
      onError: (_) {
        // Firestore unavailable — keep showing local seed, don't crash
        if (_experiences.isEmpty) {
          _experiences = List<Experience>.from(_localSeed);
          notifyListeners();
        }
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ── Add a new experience ───────────────────────────────────────────────────

  Future<void> addExperience({
    required String authorName,
    required String content,
    required String opportunityTitle,
  }) async {
    final exp = Experience(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: authorName,
      content: content,
      postedAt: DateTime.now(),
      opportunityTitle: opportunityTitle,
      likes: 0,
    );

    final repo = _repo;
    if (kUseFirebase && repo != null) {
      await repo.addExperience(exp);
      // Stream will update _experiences automatically
    } else {
      _experiences.insert(0, exp);
      notifyListeners();
    }
  }

  // ── Toggle like ────────────────────────────────────────────────────────────

  Future<void> toggleLike(String id) async {
    final idx = _experiences.indexWhere((e) => e.id == id);
    if (idx == -1) return;

    final exp = _experiences[idx];
    final nowLiked = !exp.likedByMe;

    // Optimistic local update
    exp.likedByMe = nowLiked;
    exp.likes += nowLiked ? 1 : -1;
    notifyListeners();

    final repo = _repo;
    if (kUseFirebase && repo != null && _currentUserEmail.isNotEmpty) {
      await repo.toggleExperienceLike(id, _currentUserEmail, nowLiked);
    }
  }

  // ── Local seed (used when kUseFirebase = false) ────────────────────────────

  static final List<Experience> _localSeed = [
    Experience(
      id: 'e4',
      authorName: 'Rahul T.',
      content:
          'Spent the afternoon with Mr. Sharma at the senior home. He shared stories from the 1980s that had me in tears of laughter. These elders deserve so much more love and attention.',
      postedAt: DateTime(2026, 4, 15),
      opportunityTitle: 'Senior Care & Companionship',
      likes: 19,
    ),
    Experience(
      id: 'e3',
      authorName: 'Meena K.',
      content:
          'I tutored 8-year-old Riya today and her eyes lit up when she finally understood multiplication. That moment is why I volunteer. This program is changing lives.',
      postedAt: DateTime(2026, 4, 19),
      opportunityTitle: 'Tutoring Program for Kids',
      likes: 31,
    ),
    Experience(
      id: 'e2',
      authorName: 'Arjun M.',
      content:
          'The beach cleanup was fantastic — we removed over 200 kg of plastic in just 3 hours! The team spirit was incredible and I made lifelong friends. Can\'t wait for the next one.',
      postedAt: DateTime(2026, 4, 22),
      opportunityTitle: 'Beach Cleanup Initiative',
      likes: 22,
    ),
    Experience(
      id: 'e1',
      authorName: 'Priya S.',
      content:
          'Volunteering at the food bank last Saturday was one of the most rewarding things I\'ve done this year. Seeing grateful smiles on families\' faces made every minute worth it. Highly recommend!',
      postedAt: DateTime(2026, 4, 27),
      opportunityTitle: 'Food Bank Distribution Drive',
      likes: 14,
    ),
  ];
}

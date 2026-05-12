import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/opportunity.dart';
import '../scripts/seed_opportunities.dart';

class OpportunityProvider extends ChangeNotifier {
  final FirestoreRepository? _repo;

  String _searchQuery = '';
  String _selectedCategory = 'All';

  List<Opportunity> _opportunities = [];
  StreamSubscription<List<Opportunity>>? _sub;
  bool _loading = true;

  OpportunityProvider({FirestoreRepository? repo}) : _repo = repo {
    if (kUseFirebase && repo != null) {
      _initFirestore(repo);
    } else {
      _opportunities = _localSeed;
      _loading = false;
    }
  }

  bool get isLoading => _loading;

  Future<void> _initFirestore(FirestoreRepository repo) async {
    await seedOpportunitiesIfEmpty();
    _sub = repo.opportunitiesStream().listen((list) {
      _opportunities = list;
      _loading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ── Filtered views ─────────────────────────────────────────────────────────

  List<Opportunity> get opportunities => _opportunities.where((o) {
        final matchesCategory =
            _selectedCategory == 'All' || o.category == _selectedCategory;
        final matchesSearch = _searchQuery.isEmpty ||
            o.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            o.organization.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            o.category.toLowerCase().contains(_searchQuery.toLowerCase());
        return matchesCategory && matchesSearch;
      }).toList();

  List<Opportunity> get featuredOpportunities =>
      _opportunities.where((o) => o.featured && !o.isFull).take(4).toList();

  List<String> get categories {
    final cats = _opportunities.map((o) => o.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Opportunity? getById(String id) {
    try {
      return _opportunities.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Mutations ──────────────────────────────────────────────────────────────

  void registerForOpportunity(String id) {
    final opp = getById(id);
    if (opp == null || opp.isFull) return;
    opp.registeredCount++;
    notifyListeners();
    if (kUseFirebase) _repo?.updateRegisteredCount(id, 1);
  }

  void unregisterFromOpportunity(String id) {
    final opp = getById(id);
    if (opp == null || opp.registeredCount <= 0) return;
    opp.registeredCount--;
    notifyListeners();
    if (kUseFirebase) _repo?.updateRegisteredCount(id, -1);
  }

  Future<void> addOpportunity(Opportunity opportunity) async {
    if (kUseFirebase && _repo != null) {
      await _repo.addOpportunity(opportunity);
      // Stream will update _opportunities automatically
    } else {
      _opportunities.add(opportunity);
      notifyListeners();
    }
  }

  // ── Local seed (used when kUseFirebase = false) ────────────────────────────
  static final List<Opportunity> _localSeed = [
    Opportunity(
      id: '1',
      title: 'Food Bank Distribution Drive',
      organization: 'City Food Bank',
      description:
          'Help sort, pack, and distribute food to families in need. No experience required — just a willing heart and strong arms! We serve over 500 families every weekend.',
      date: DateTime(2026, 5, 10, 9, 0),
      location: 'Downtown Community Center, 45 Main St',
      totalSpots: 20,
      registeredCount: 12,
      category: 'Food & Hunger',
      imageEmoji: '',
      hoursCommitment: 4.0,
      contactEmail: 'volunteer@cityfoodbank.org',
      featured: true,
      difficulty: 'Beginner',
    ),
    Opportunity(
      id: '2',
      title: 'Beach Cleanup Initiative',
      organization: 'Green Earth Society',
      description:
          'Join us to clean our local beaches and raise awareness about ocean pollution.',
      date: DateTime(2026, 5, 15, 7, 30),
      location: 'Sunrise Beach, Parking Lot B',
      totalSpots: 50,
      registeredCount: 34,
      category: 'Environment',
      imageEmoji: '',
      hoursCommitment: 3.0,
      contactEmail: 'info@greenearthsociety.org',
      difficulty: 'Beginner',
    ),
    Opportunity(
      id: '3',
      title: 'Tutoring Program for Kids',
      organization: 'Bright Futures NGO',
      description:
          'Tutor elementary school students in math and reading.',
      date: DateTime(2026, 5, 18, 14, 0),
      location: 'Westside Library, Room 3',
      totalSpots: 10,
      registeredCount: 8,
      category: 'Education',
      imageEmoji: '',
      hoursCommitment: 2.0,
      contactEmail: 'tutors@brightfutures.org',
      difficulty: 'Beginner',
    ),
  ];
}

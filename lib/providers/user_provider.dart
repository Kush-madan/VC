import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_config.dart';
import '../data/repositories/firestore_repository.dart';
import '../models/volunteer_hour.dart';
import '../services/team_formation_service.dart';

class UserProvider extends ChangeNotifier {
  String _name = '';
  String _email = '';
  String _role = '';
  bool _localAuthDone = false;
  bool _isAdmin = false;
  final Set<String> _registeredOpportunityIds = {};
  Map<String, Map<String, String>> _adminAccounts = {};
  List<String> _compassTags = [];
  bool _compassDone = false;

  // ── Fields migrated to Firestore ──────────────────────────────────────────
  int _bonusPoints = 0;
  bool _hasSharedStory = false;
  int _maxStoryLikes = 0;
  final Map<String, List<Map<String, dynamic>>> _eventRegistrations = {};

  // Hours are still keyed by email so admin approval credits the right user.
  // The Firestore path is users/{uid}/hours; SharedPrefs is the offline cache.
  final Map<String, List<VolunteerHour>> _hoursByEmail = {};

  // ── Firebase references (set on login) ───────────────────────────────────
  FirestoreRepository? _firestoreRepo;
  String? _firebaseUid;
  StreamSubscription<Map<String, dynamic>?>? _profileSub;
  StreamSubscription<List<VolunteerHour>>? _hoursSub;

  // ── Persistence keys (SharedPreferences — session & auth state only) ──────
  static const _kName          = 'vc_name';
  static const _kEmail         = 'vc_email';
  static const _kAuthDone      = 'vc_auth_done';
  static const _kIsAdmin       = 'vc_is_admin';
  static const _kAdminAccounts = 'vc_admin_accts';
  static const _kCompassDone   = 'vc_compass_done';
  static const _kCompassTags   = 'vc_compass_tags';
  static const _kRegIds        = 'vc_reg_ids';
  static const _kAllHours      = 'vc_all_hours';

  // ── Wire up Firebase (call once user logs in with Firebase Auth) ──────────

  void setFirebaseUser(String uid, FirestoreRepository repo, {String email = ''}) {
    _firebaseUid   = uid;
    _firestoreRepo = repo;

    // Ensure email is populated before the stream fires
    if (email.isNotEmpty && _email.isEmpty) {
      _email = email.toLowerCase();
    }

    _profileSub?.cancel();
    _profileSub = repo.userProfileStream(uid).listen(_applyFirestoreProfile);

    // Subscribe to hours subcollection — admin-approved hours appear
    // on the volunteer's device automatically via real-time stream.
    _hoursSub?.cancel();
    _hoursSub = repo.hoursStream(uid).listen((hours) {
      final key = _email.toLowerCase();
      if (key.isNotEmpty) {
        _hoursByEmail[key] = hours;
        notifyListeners();
      }
    });
  }

  void _applyFirestoreProfile(Map<String, dynamic>? data) {
    if (data == null) return;
    _bonusPoints    = (data['bonusPoints']    as num?)?.toInt()  ?? _bonusPoints;
    _hasSharedStory = (data['hasSharedStory'] as bool?)          ?? _hasSharedStory;
    _maxStoryLikes  = (data['maxStoryLikes']  as num?)?.toInt()  ?? _maxStoryLikes;

    // Restore compassTags / compassDone from Firestore if not already set
    if (data['compassTags'] != null) {
      _compassTags = List<String>.from(data['compassTags'] as List);
    }
    if (data['compassDone'] == true) _compassDone = true;

    notifyListeners();
  }

  Future<void> _saveFirestoreUserFields() async {
    final uid  = _firebaseUid;
    final repo = _firestoreRepo;
    if (!kUseFirebase || uid == null || repo == null) return;
    await repo.updateUserFields(uid, {
      'bonusPoints':    _bonusPoints,
      'hasSharedStory': _hasSharedStory,
      'maxStoryLikes':  _maxStoryLikes,
    });
  }

  // ── Load saved state from SharedPreferences (session / auth state) ────────

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    _name          = prefs.getString(_kName)  ?? '';
    _email         = prefs.getString(_kEmail) ?? '';
    _localAuthDone = prefs.getBool(_kAuthDone)    ?? false;
    _isAdmin       = prefs.getBool(_kIsAdmin)     ?? false;
    _compassDone   = prefs.getBool(_kCompassDone) ?? false;

    final adminJson = prefs.getString(_kAdminAccounts);
    if (adminJson != null) {
      try {
        final raw = jsonDecode(adminJson) as Map<String, dynamic>;
        _adminAccounts = raw.map(
          (k, v) => MapEntry(k, Map<String, String>.from(v as Map)),
        );
      } catch (_) {}
    }

    _compassTags = prefs.getStringList(_kCompassTags) ?? [];

    final regIds = prefs.getStringList(_kRegIds) ?? [];
    _registeredOpportunityIds.addAll(regIds);

    final allHoursJson = prefs.getString(_kAllHours);
    if (allHoursJson != null) {
      final map = jsonDecode(allHoursJson) as Map<String, dynamic>;
      for (final entry in map.entries) {
        _hoursByEmail[entry.key] = (entry.value as List)
            .map((e) => VolunteerHour.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    notifyListeners();
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName,   _name);
    await prefs.setString(_kEmail,  _email);
    await prefs.setBool(_kAuthDone,    _localAuthDone);
    await prefs.setBool(_kIsAdmin,     _isAdmin);
    await prefs.setBool(_kCompassDone, _compassDone);
    await prefs.setString(_kAdminAccounts, jsonEncode(
      _adminAccounts.map((k, v) => MapEntry(k, v)),
    ));
    await prefs.setStringList(_kCompassTags, _compassTags);
    await prefs.setStringList(_kRegIds, _registeredOpportunityIds.toList());
    await prefs.setString(_kAllHours, jsonEncode(
      Map.fromEntries(_hoursByEmail.entries.map((e) =>
        MapEntry(e.key, e.value.map((h) => h.toJson()).toList())
      )),
    ));
  }

  // ── Getters ────────────────────────────────────────────────────────────────

  String get name           => _name;
  String get email          => _email;
  String get role           => _role;
  String get firebaseUid    => _firebaseUid ?? '';
  bool   get localAuthDone  => _localAuthDone;
  bool   get isAdmin        => _isAdmin;
  List<String> get compassTags => List.unmodifiable(_compassTags);
  bool   get compassDone    => _compassDone;
  Set<String>  get registeredIds => _registeredOpportunityIds;
  bool   get hasSharedStory => _hasSharedStory;
  int    get maxStoryLikes  => _maxStoryLikes;

  List<VolunteerHour> get _myHours =>
      _hoursByEmail[_email.toLowerCase()] ?? [];

  bool hasRealRegistrations(String eventId) {
    final stored = _eventRegistrations[eventId];
    return stored != null && stored.isNotEmpty;
  }

  List<Map<String, dynamic>> getVolunteersForEvent(String eventId) {
    final stored = _eventRegistrations[eventId];
    if (stored != null && stored.isNotEmpty) return List.unmodifiable(stored);
    return demoVolunteersForEvent(eventId);
  }

  static List<Map<String, dynamic>> demoVolunteersForEvent(String eventId) {
    final all = TeamFormationService.demoVolunteers;
    if (all.isEmpty) return [];
    final seed  = eventId.codeUnits.fold<int>(0, (p, c) => p * 31 + c).abs();
    final count = 4 + (seed % 5);
    final start = seed % all.length;
    final result = <Map<String, dynamic>>[];
    for (int i = 0; i < count && i < all.length; i++) {
      result.add(all[(start + i) % all.length]);
    }
    return result;
  }

  List<VolunteerHour> get volunteerHours =>
      List.unmodifiable(_myHours.reversed.toList());
  double get totalHours  => _myHours.fold(0.0, (sum, h) => sum + h.hours);
  int    get totalEvents => _myHours.length;

  // ── Points ─────────────────────────────────────────────────────────────────

  int get points {
    final hourPts  = (totalHours * 15).toInt();
    final eventPts = _registeredOpportunityIds.length * 20;
    return hourPts + eventPts + _bonusPoints;
  }

  void awardBonusPoints(int pts) {
    _bonusPoints += pts;
    notifyListeners();
    _saveFirestoreUserFields();
  }

  // ── Rank system ────────────────────────────────────────────────────────────

  static const _rankThresholds = [0, 100, 250, 500, 1000, 2500];
  static const _rankNames  = ['Newcomer', 'Helper', 'Contributor', 'Leader', 'Champion', 'Legend'];
  static const _rankIcons  = [
    Icons.eco_outlined,
    Icons.handshake_outlined,
    Icons.star_outline_rounded,
    Icons.emoji_events_outlined,
    Icons.military_tech_outlined,
    Icons.diamond_outlined,
  ];

  int get _rankIndex {
    int idx = 0;
    for (int i = 0; i < _rankThresholds.length; i++) {
      if (points >= _rankThresholds[i]) idx = i;
    }
    return idx;
  }

  String   get rank      => _rankNames[_rankIndex];
  IconData get rankIcon  => _rankIcons[_rankIndex];

  int get nextRankPoints {
    final next = _rankIndex + 1;
    return next < _rankThresholds.length ? _rankThresholds[next] : _rankThresholds.last;
  }

  String get nextRankName {
    final next = _rankIndex + 1;
    return next < _rankNames.length ? _rankNames[next] : 'Legend';
  }

  double get rankProgress {
    final cur = _rankThresholds[_rankIndex];
    final nxt = nextRankPoints;
    if (cur == nxt) return 1.0;
    return ((points - cur) / (nxt - cur)).clamp(0.0, 1.0);
  }

  // ── Badges ─────────────────────────────────────────────────────────────────

  List<BadgeInfo> get earnedBadges {
    final b = <BadgeInfo>[];
    if (totalHours >= 1)  b.add(const BadgeInfo('First Step',    Icons.eco_outlined,                'Logged first hours',        'bronze',   [Color(0xFF66BB6A), Color(0xFF43A047)]));
    if (totalHours >= 5)  b.add(const BadgeInfo('Helping Hand',  Icons.handshake_outlined,          '5+ hours',                  'silver',   [Color(0xFF78909C), Color(0xFF546E7A)]));
    if (totalHours >= 10) b.add(const BadgeInfo('Dedicated',     Icons.star_outline_rounded,        '10+ hours',                 'gold',     [Color(0xFFFFB300), Color(0xFFF57F17)]));
    if (totalHours >= 20) b.add(const BadgeInfo('Leader',        Icons.emoji_events_outlined,       '20+ hours',                 'gold',     [Color(0xFFFF8F00), Color(0xFFE65100)]));
    if (totalHours >= 50) b.add(const BadgeInfo('Champion',      Icons.military_tech_outlined,      '50+ hours',                 'platinum', [Color(0xFF37474F), Color(0xFF78909C)]));
    if (totalHours >= 100)b.add(const BadgeInfo('Centurion',     Icons.workspace_premium_rounded,   '100+ hours',                'diamond',  [Color(0xFF1565C0), Color(0xFF42A5F5)]));
    if (_registeredOpportunityIds.isNotEmpty)      b.add(const BadgeInfo('First Signup', Icons.event_available_outlined,  'Registered for first event', 'bronze', [Color(0xFF5C6BC0), Color(0xFF7986CB)]));
    if (_registeredOpportunityIds.length >= 5)     b.add(const BadgeInfo('Active',       Icons.local_fire_department_outlined, '5+ events registered', 'silver', [Color(0xFFFF7043), Color(0xFFFF5722)]));
    if (_registeredOpportunityIds.length >= 10)    b.add(const BadgeInfo('Super Vol.',   Icons.rocket_launch_outlined,    '10+ events',                'gold',   [Color(0xFFAB47BC), Color(0xFF8E24AA)]));
    if (_hasSharedStory)                           b.add(const BadgeInfo('Storyteller',  Icons.auto_stories_outlined,     'Shared a story',            'bronze', [Color(0xFF26A69A), Color(0xFF00897B)]));
    if (_maxStoryLikes >= 10)                      b.add(const BadgeInfo('Inspiration',  Icons.lightbulb_outlined,        '10+ story likes',           'silver', [Color(0xFFFFCA28), Color(0xFFFFA000)]));
    if (currentStreak >= 4)                        b.add(const BadgeInfo('Streak Master',Icons.bolt_rounded,              '4+ week streak',            'gold',   [Color(0xFFEF5350), Color(0xFFE53935)]));
    return b;
  }

  List<BadgeInfo> get lockedBadges {
    final b = <BadgeInfo>[];
    if (totalHours < 10)                      b.add(const BadgeInfo('Dedicated',     Icons.star_outline_rounded,        'Contribute 10+ hours',      'gold',   [Color(0xFFFFB300), Color(0xFFF57F17)]));
    if (totalHours < 20)                      b.add(const BadgeInfo('Leader',        Icons.emoji_events_outlined,       'Contribute 20+ hours',      'gold',   [Color(0xFFFF8F00), Color(0xFFE65100)]));
    if (totalHours < 50)                      b.add(const BadgeInfo('Champion',      Icons.military_tech_outlined,      'Contribute 50+ hours',      'platinum',[Color(0xFF37474F), Color(0xFF78909C)]));
    if (_registeredOpportunityIds.length < 5) b.add(const BadgeInfo('Active',        Icons.local_fire_department_outlined, 'Register for 5+ events', 'silver', [Color(0xFFFF7043), Color(0xFFFF5722)]));
    if (currentStreak < 4)                    b.add(const BadgeInfo('Streak Master', Icons.bolt_rounded,               'Maintain 4+ week streak',   'gold',   [Color(0xFFEF5350), Color(0xFFE53935)]));
    return b.take(4).toList();
  }

  // ── Auth ───────────────────────────────────────────────────────────────────

  void setUserDetails({String? name, String? email, String? role}) {
    if (name  != null) _name  = name;
    if (email != null) _email = email;
    if (role  != null) _role  = role;
    notifyListeners();
    _savePrefs();
  }

  void adminLogin() => adminLoginWith('Admin', 'admin@vc.app');

  void adminLoginWith(String name, String email) {
    _isAdmin       = true;
    _localAuthDone = true;
    _name          = name;
    _email         = email.trim().toLowerCase();
    notifyListeners();
    _savePrefs();
  }

  String? verifyAdminCredentials(String email, String password) {
    final key = email.trim().toLowerCase();
    if (key == 'admin@vc.app' && password == 'admin123') return 'Admin';
    final acct = _adminAccounts[key];
    if (acct != null && acct['password'] == password) return acct['name'];
    return null;
  }

  String? registerAdmin({
    required String name,
    required String email,
    required String password,
    required String adminCode,
  }) {
    const validCode = 'ADMIN2024';
    if (adminCode.trim() != validCode) return 'Invalid admin code';
    final key = email.trim().toLowerCase();
    if (key == 'admin@vc.app' || _adminAccounts.containsKey(key)) {
      return 'An admin account with this email already exists';
    }
    _adminAccounts[key] = {'name': name.trim(), 'password': password};
    _savePrefs();
    return null;
  }

  void localAuth(String name, String email) {
    _name          = name.trim().isEmpty  ? 'Volunteer'           : name.trim();
    _email         = email.trim().isEmpty ? 'volunteer@app.local' : email.trim();
    _localAuthDone = true;
    notifyListeners();
    _savePrefs();
  }

  Future<void> signOut() async {
    _profileSub?.cancel();
    _profileSub = null;
    _hoursSub?.cancel();
    _hoursSub = null;

    final emailKey = _email.toLowerCase();
    for (final list in _eventRegistrations.values) {
      list.removeWhere((v) => (v['email'] as String?)?.toLowerCase() == emailKey);
    }

    _name           = '';
    _email          = '';
    _localAuthDone  = false;
    _isAdmin        = false;
    _compassDone    = false;
    _compassTags    = [];
    _bonusPoints    = 0;
    _hasSharedStory = false;
    _maxStoryLikes  = 0;
    _registeredOpportunityIds.clear();
    _firebaseUid    = null;
    _firestoreRepo  = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kName);
    await prefs.remove(_kEmail);
    await prefs.remove(_kAuthDone);
    await prefs.remove(_kIsAdmin);
    await prefs.remove(_kCompassDone);
    await prefs.remove(_kCompassTags);
    await prefs.remove(_kRegIds);
    notifyListeners();
  }

  // ── Registration ───────────────────────────────────────────────────────────

  bool isRegistered(String opportunityId) =>
      _registeredOpportunityIds.contains(opportunityId);

  void register(String opportunityId) {
    _registeredOpportunityIds.add(opportunityId);

    if (_name.isNotEmpty && _email.isNotEmpty) {
      _eventRegistrations.putIfAbsent(opportunityId, () => []);
      final alreadyIn = _eventRegistrations[opportunityId]!.any(
        (v) => (v['email'] as String?)?.toLowerCase() == _email.toLowerCase(),
      );
      if (!alreadyIn) {
        final profile = {
          'name': _name,
          'email': _email.toLowerCase(),
          'hoursCompleted': totalHours,
          'leadershipScore': (_registeredOpportunityIds.length >= 5) ? 7 : 5,
          'communicationScore': 6,
          'technicalScore': 5,
          'reliabilityScore': 80,
          'availability': ['Saturday', 'Sunday'],
          'interests': _compassTags.isNotEmpty ? _compassTags : ['Community Support'],
        };
        _eventRegistrations[opportunityId]!.add(profile);

        // Persist event registration to Firestore
        final uid  = _firebaseUid;
        final repo = _firestoreRepo;
        if (kUseFirebase && uid != null && repo != null) {
          repo.addEventRegistration(uid, opportunityId, profile);
        }
      }
    }

    notifyListeners();
    _savePrefs();
  }

  void unregister(String opportunityId) {
    _registeredOpportunityIds.remove(opportunityId);
    _eventRegistrations[opportunityId]?.removeWhere(
      (v) => (v['email'] as String?)?.toLowerCase() == _email.toLowerCase(),
    );

    final uid  = _firebaseUid;
    final repo = _firestoreRepo;
    if (kUseFirebase && uid != null && repo != null) {
      repo.removeEventRegistration(uid, opportunityId);
    }

    notifyListeners();
    _savePrefs();
  }

  // ── Hours logging ──────────────────────────────────────────────────────────

  void logHours({
    required String opportunityId,
    required String opportunityTitle,
    required DateTime date,
    required double hours,
    String notes = '',
    String? forEmail,
  }) {
    final key = (forEmail ?? _email).toLowerCase();
    _hoursByEmail.putIfAbsent(key, () => []);
    final hour = VolunteerHour(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      opportunityId: opportunityId,
      opportunityTitle: opportunityTitle,
      date: date,
      hours: hours,
      notes: notes,
    );
    _hoursByEmail[key]!.add(hour);
    notifyListeners();
    _savePrefs();

    // Write to Firestore hours subcollection only for the current signed-in user.
    // Admin-approved hours for other users are written directly by
    // FirestoreRepository.approveHourRequest using the volunteer's uid.
    final uid  = _firebaseUid;
    final repo = _firestoreRepo;
    if (kUseFirebase && uid != null && repo != null &&
        key == _email.toLowerCase()) {
      repo.logHour(uid, hour);
    }
    // If forEmail targets someone else (admin approving for a volunteer),
    // Firestore is handled by approveHourRequest — nothing extra needed here.
  }

  // ── Social ─────────────────────────────────────────────────────────────────

  void recordStoryShare() {
    if (_hasSharedStory) return;
    _hasSharedStory = true;
    _bonusPoints   += 50;
    notifyListeners();
    _saveFirestoreUserFields();
  }

  void updateMaxLikes(int likes) {
    if (likes <= _maxStoryLikes) return;
    if (_maxStoryLikes < 10 && likes >= 10) _bonusPoints += 25;
    _maxStoryLikes = likes;
    notifyListeners();
    _saveFirestoreUserFields();
  }

  // ── Profile ────────────────────────────────────────────────────────────────

  void updateProfile(String name, String email) {
    _name  = name;
    _email = email;
    notifyListeners();
    _savePrefs();
  }

  void saveCauseCompassTags(List<String> tags) {
    _compassTags = List<String>.from(tags);
    _compassDone = true;
    notifyListeners();
    _savePrefs();
  }

  bool matchesCompass(String category) {
    if (_compassTags.isEmpty) return true;
    return _compassTags.contains(category);
  }

  // ── Streak ─────────────────────────────────────────────────────────────────

  int get currentStreak {
    final hours = _myHours;
    if (hours.isEmpty) return 0;
    final sorted = [...hours]..sort((a, b) => b.date.compareTo(a.date));
    int streak = 1;
    for (int i = 1; i < sorted.length; i++) {
      final diff = sorted[i - 1].date.difference(sorted[i].date).inDays;
      if (diff <= 7) { streak++; } else { break; }
    }
    return streak;
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    _hoursSub?.cancel();
    super.dispose();
  }
}

class BadgeInfo {
  final String name, description, tier;
  final IconData icon;
  final List<Color> gradientColors;
  const BadgeInfo(this.name, this.icon, this.description, this.tier, this.gradientColors);
}

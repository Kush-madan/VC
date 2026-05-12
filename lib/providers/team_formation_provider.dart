import 'package:flutter/material.dart';
import '../models/volunteer_team.dart';
import '../models/team_member_role.dart';
import '../services/groq_service.dart';
import '../services/team_formation_service.dart';

/// Possible states of the team formation pipeline.
enum TeamFormationStatus {
  idle,
  analyzing,  // "AI Analysing Volunteers…"
  generating, // waiting for Groq response
  success,
  error,
}

/// TeamFormationProvider
///
/// Manages all state for the VolunteerSync AI feature:
///   • Selected event / opportunity
///   • Loading / analysing states
///   • AI-generated single "Team Alpha" [VolunteerTeam]
///   • Post-generation name validation (no hallucinated names allowed)
///   • Error messages and fallback logic
///
/// IMPORTANT: AI always produces ONE team called "Team Alpha" using only
/// the registered volunteers supplied at call time.
class TeamFormationProvider extends ChangeNotifier {
  // ── State ──────────────────────────────────────────────────────────────────

  TeamFormationStatus _status = TeamFormationStatus.idle;

  /// Always 0 or 1 element — Team Alpha or empty.
  List<VolunteerTeam> _teams = [];
  String _errorMessage = '';
  String _selectedEventId = '';
  String _selectedEventName = '';

  // ── Getters ────────────────────────────────────────────────────────────────

  TeamFormationStatus get status => _status;
  List<VolunteerTeam> get teams => List.unmodifiable(_teams);
  String get errorMessage => _errorMessage;
  String get selectedEventId => _selectedEventId;
  String get selectedEventName => _selectedEventName;

  bool get isLoading =>
      _status == TeamFormationStatus.analyzing ||
      _status == TeamFormationStatus.generating;
  bool get hasTeams => _teams.isNotEmpty;
  bool get hasError => _status == TeamFormationStatus.error;

  /// Human-readable status message shown in the loading animation.
  String get statusMessage {
    switch (_status) {
      case TeamFormationStatus.analyzing:
        return 'Analysing registered volunteers…';
      case TeamFormationStatus.generating:
        return 'Building Team Alpha with AI…';
      case TeamFormationStatus.success:
        return 'Team Alpha generated';
      case TeamFormationStatus.error:
        return _errorMessage;
      case TeamFormationStatus.idle:
        return '';
    }
  }

  // ── Event selection ────────────────────────────────────────────────────────

  void selectEvent(String id, String name) {
    if (_selectedEventId == id) return;
    _selectedEventId = id;
    _selectedEventName = name;
    // Clear previously generated team when the event changes
    _teams = [];
    _status = TeamFormationStatus.idle;
    _errorMessage = '';
    notifyListeners();
  }

  // ── Team generation ────────────────────────────────────────────────────────

  /// Generates ONE balanced "Team Alpha" for [selectedEventName] using the
  /// Groq API. Only [registeredVolunteers] are used — the AI cannot invent
  /// names, and any hallucinated names in the response are filtered out.
  ///
  /// Pipeline:
  ///   1. Validate input (event selected, volunteers present)
  ///   2. Set status → analyzing
  ///   3. Short pause so the "Analysing…" state is visible
  ///   4. Set status → generating
  ///   5. Call GroqService (enforces "Team Alpha", one team, real names only)
  ///   6. Validate returned member names against the input roster
  ///   7. Apply blended compatibility score (AI 70% + local 30%)
  ///   8. Set status → success or fall back to local Team Alpha
  Future<void> generateTeams({
    List<Map<String, dynamic>>? registeredVolunteers,
  }) async {
    if (_selectedEventId.isEmpty) {
      _setError('Please select an event first.');
      return;
    }

    // Use provided registered list, or fall back to the demo roster
    final rawVolunteers =
        registeredVolunteers ?? TeamFormationService.demoVolunteers;

    if (rawVolunteers.isEmpty) {
      _setError('No registered volunteers found for this event.');
      return;
    }

    if (rawVolunteers.length < 2) {
      _setError(
          'At least 2 registered volunteers are needed to form Team Alpha. '
          'Currently only ${rawVolunteers.length} volunteer registered.');
      return;
    }

    _setStatus(TeamFormationStatus.analyzing);

    // ── Simulate "analysing" phase ──────────────────────────────────────────
    await Future.delayed(const Duration(milliseconds: 1200));
    _setStatus(TeamFormationStatus.generating);

    // ── Call Groq API ───────────────────────────────────────────────────────
    try {
      final payload =
          TeamFormationService.buildVolunteerPayload(rawVolunteers);

      // GroqService always returns a 1-element list (Team Alpha only)
      final teams = await GroqService.generateVolunteerTeams(
        eventName: _selectedEventName,
        volunteers: payload,
      );

      if (teams.isEmpty || teams.first.members.isEmpty) {
        // AI returned nothing useful — build Team Alpha locally
        final fallback = _buildLocalTeamAlpha(rawVolunteers);
        _teams = [fallback];
        _setStatus(TeamFormationStatus.success);
        return;
      }

      final aiTeam = teams.first;

      // ── Post-validation: remove any member not in the registered list ───
      final registeredNames = rawVolunteers
          .map((v) => (v['name'] as String? ?? '').toLowerCase().trim())
          .toSet();

      var validMembers = aiTeam.members
          .where((m) =>
              registeredNames.contains(m.name.toLowerCase().trim()))
          .toList();

      // If validation wiped out all members, fall back to local
      if (validMembers.isEmpty) {
        final fallback = _buildLocalTeamAlpha(rawVolunteers);
        _teams = [fallback];
        _setStatus(TeamFormationStatus.success);
        return;
      }

      // Ensure exactly one leader
      validMembers = _ensureOneLeader(validMembers);

      // ── Blend AI score with local heuristic ─────────────────────────────
      final memberPayloads = validMembers
          .map((m) => rawVolunteers.firstWhere(
                (v) => (v['name'] as String? ?? '').toLowerCase() ==
                    m.name.toLowerCase(),
                orElse: () => {'name': m.name},
              ))
          .toList();

      final localScore =
          TeamFormationService.teamCompatibilityScore(memberPayloads);
      final blendedScore =
          ((aiTeam.compatibilityScore * 0.70) + (localScore * 0.30))
              .round()
              .clamp(0, 100);

      _teams = [
        VolunteerTeam(
          teamName: 'Team Alpha',
          compatibilityScore: blendedScore,
          members: validMembers,
          generatedReasoning: aiTeam.generatedReasoning,
          assignedRoles: validMembers.map((m) => m.role.label).toSet().toList(),
        ),
      ];

      _setStatus(TeamFormationStatus.success);
    } catch (e) {
      // Unexpected error — fall back to local Team Alpha rather than failing
      final fallback = _buildLocalTeamAlpha(rawVolunteers);
      _teams = [fallback];
      _setStatus(TeamFormationStatus.success);
    }
  }

  /// Clears the current team and re-runs generation.
  Future<void> regenerateTeams({
    List<Map<String, dynamic>>? registeredVolunteers,
  }) async {
    _teams = [];
    _errorMessage = '';
    _status = TeamFormationStatus.idle;
    notifyListeners();

    // Brief pause so the cleared state is visible before restart
    await Future.delayed(const Duration(milliseconds: 300));
    await generateTeams(registeredVolunteers: registeredVolunteers);
  }

  /// Resets the provider to its initial idle state.
  void reset() {
    _status = TeamFormationStatus.idle;
    _teams = [];
    _errorMessage = '';
    _selectedEventId = '';
    _selectedEventName = '';
    notifyListeners();
  }

  // ── Performance score (mirrors GroqService._performanceScore) ────────────

  /// Composite performance score: hours (40%) + reliability (30%) + leadership (30%).
  static double _performanceScore(Map<String, dynamic> v) {
    final hours       = ((v['hoursCompleted']  as num?) ?? 0).toDouble();
    final reliability = ((v['reliabilityScore'] as num?) ?? 0).toDouble();
    final leadership  = ((v['leadershipScore']  as num?) ?? 0).toDouble();
    return (hours / 120.0 * 40.0) +
           (reliability / 100.0 * 30.0) +
           (leadership / 10.0 * 30.0);
  }

  // ── Local fallback: build Team Alpha without AI ────────────────────────────

  /// Builds Team Alpha locally from [volunteers] using performance-based role
  /// assignment. Only uses names from [volunteers] — never invents anyone.
  VolunteerTeam _buildLocalTeamAlpha(List<Map<String, dynamic>> volunteers) {
    // Sort by composite performance score to select leader first
    final sorted = [...volunteers]..sort((a, b) =>
        _performanceScore(b).compareTo(_performanceScore(a)));

    const strengthsByRole = {
      TeamMemberRole.leader:      ['Leadership', 'Decision Making', 'Motivation'],
      TeamMemberRole.communicator:['Communication', 'Active Listening', 'Empathy'],
      TeamMemberRole.technical:   ['Technical Skills', 'Problem Solving', 'Attention to Detail'],
      TeamMemberRole.coordinator: ['Organisation', 'Time Management', 'Logistics'],
    };

    final assigned = <int>{};

    // 1. Leader = highest performance score
    final leaderIdx = volunteers.indexOf(sorted.first);
    assigned.add(leaderIdx);

    // 2. Communicator = highest communicationScore among remaining
    int commIdx = -1, bestComm = -1;
    for (var i = 0; i < volunteers.length; i++) {
      if (assigned.contains(i)) continue;
      final s = (volunteers[i]['communicationScore'] as num? ?? 0).toInt();
      if (s > bestComm) { bestComm = s; commIdx = i; }
    }
    if (commIdx >= 0) assigned.add(commIdx);

    // 3. Technical = highest technicalScore among remaining
    int techIdx = -1, bestTech = -1;
    for (var i = 0; i < volunteers.length; i++) {
      if (assigned.contains(i)) continue;
      final s = (volunteers[i]['technicalScore'] as num? ?? 0).toInt();
      if (s > bestTech) { bestTech = s; techIdx = i; }
    }
    if (techIdx >= 0) assigned.add(techIdx);

    // 4. Build members list in original order
    final members = <TeamMember>[];
    for (var i = 0; i < volunteers.length; i++) {
      final v = volunteers[i];
      final TeamMemberRole role;
      if (i == leaderIdx)      role = TeamMemberRole.leader;
      else if (i == commIdx)   role = TeamMemberRole.communicator;
      else if (i == techIdx)   role = TeamMemberRole.technical;
      else                     role = TeamMemberRole.coordinator;

      final hours = ((v['hoursCompleted'] as num?) ?? 0).toDouble();
      final interests = () {
        final t = v['interests'];
        return t is List ? t.map((e) => e.toString()).toList() : <String>[];
      }();
      members.add(TeamMember(
        name: v['name'] as String? ?? 'Volunteer',
        role: role,
        strengths: strengthsByRole[role]!,
        hours: hours,
        interests: interests,
      ));
    }

    // Leader is already guaranteed — no need for _ensureOneLeader
    final withLeader = members;
    final localScore =
        TeamFormationService.teamCompatibilityScore(volunteers);

    // Sort: leader first, then communicator, technical, coordinator
    withLeader.sort((a, b) {
      const order = [
        TeamMemberRole.leader,
        TeamMemberRole.communicator,
        TeamMemberRole.technical,
        TeamMemberRole.coordinator,
      ];
      return order.indexOf(a.role).compareTo(order.indexOf(b.role));
    });

    return VolunteerTeam(
      teamName: 'Team Alpha',
      compatibilityScore: localScore,
      members: withLeader,
      generatedReasoning:
          'Team Alpha is built from all registered volunteers with roles '
          'intelligently assigned based on each member\'s leadership, '
          'communication, and technical strengths.',
      assignedRoles: withLeader.map((m) => m.role.label).toSet().toList(),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Guarantees exactly one [TeamMemberRole.leader] in [members].
  /// If none exist, promotes the first member. If multiple exist,
  /// demotes all but the first leader to coordinator.
  List<TeamMember> _ensureOneLeader(List<TeamMember> members) {
    if (members.isEmpty) return members;

    final leaders = members.where((m) => m.role == TeamMemberRole.leader).toList();

    if (leaders.isEmpty) {
      // Promote first member to leader
      final first = members.first;
      return [
        TeamMember(
          name: first.name,
          role: TeamMemberRole.leader,
          strengths: ['Leadership', 'Decision Making', 'Motivation'],
          hours: first.hours,
          interests: first.interests,
        ),
        ...members.skip(1),
      ];
    }

    if (leaders.length > 1) {
      // Keep only the first leader; demote the rest to coordinator
      bool foundFirst = false;
      return members.map((m) {
        if (m.role == TeamMemberRole.leader) {
          if (!foundFirst) {
            foundFirst = true;
            return m;
          }
          return TeamMember(
            name: m.name,
            role: TeamMemberRole.coordinator,
            strengths: ['Organisation', 'Time Management', 'Logistics'],
            hours: m.hours,
            interests: m.interests,
          );
        }
        return m;
      }).toList();
    }

    return members;
  }

  void _setStatus(TeamFormationStatus s) {
    _status = s;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _status = TeamFormationStatus.error;
    notifyListeners();
  }
}

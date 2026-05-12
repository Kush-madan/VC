import '../models/volunteer_team.dart';
import '../models/team_member_role.dart';

/// TeamFormationService
///
/// Provides:
///   • Mock volunteer profiles for demo/offline mode
///   • [teamCompatibilityScore] — local heuristic scorer (reuses MatchScoreEngine logic)
///   • [buildVolunteerPayload] — serialises volunteers for the Groq API
class TeamFormationService {
  TeamFormationService._();

  // ── Demo volunteer roster ──────────────────────────────────────────────────

  /// Returns a rich set of sample volunteers that cover all role archetypes.
  /// Used when the app runs in demo mode (no real user data available).
  static List<Map<String, dynamic>> get demoVolunteers => [
        {
          'name': 'Kush Madan',
          'hoursCompleted': 120.0,
          'leadershipScore': 9,
          'communicationScore': 8,
          'technicalScore': 7,
          'reliabilityScore': 95,
          'availability': ['Saturday', 'Sunday'],
          'interests': ['Education', 'Community Support'],
        },
        {
          'name': 'Jai Setia',
          'hoursCompleted': 85.0,
          'leadershipScore': 7,
          'communicationScore': 9,
          'technicalScore': 8,
          'reliabilityScore': 90,
          'availability': ['Friday', 'Saturday'],
          'interests': ['Environment', 'Health & Wellness'],
        },
        {
          'name': 'Kartavya',
          'hoursCompleted': 60.0,
          'leadershipScore': 6,
          'communicationScore': 8,
          'technicalScore': 5,
          'reliabilityScore': 88,
          'availability': ['Saturday', 'Sunday'],
          'interests': ['Elderly Care', 'Food & Hunger'],
        },
        {
          'name': 'Mohak',
          'hoursCompleted': 45.0,
          'leadershipScore': 5,
          'communicationScore': 7,
          'technicalScore': 9,
          'reliabilityScore': 85,
          'availability': ['Sunday'],
          'interests': ['Education', 'Arts & Culture'],
        },
        {
          'name': 'Meow',
          'hoursCompleted': 30.0,
          'leadershipScore': 8,
          'communicationScore': 6,
          'technicalScore': 6,
          'reliabilityScore': 92,
          'availability': ['Saturday'],
          'interests': ['Animal Welfare', 'Environment'],
        },
        {
          'name': 'Himanshu',
          'hoursCompleted': 18.0,
          'leadershipScore': 4,
          'communicationScore': 8,
          'technicalScore': 7,
          'reliabilityScore': 80,
          'availability': ['Saturday', 'Sunday'],
          'interests': ['Community Support', 'Emergency Aid'],
        },
        {
          'name': 'Rana',
          'hoursCompleted': 72.0,
          'leadershipScore': 7,
          'communicationScore': 9,
          'technicalScore': 4,
          'reliabilityScore': 91,
          'availability': ['Friday', 'Saturday', 'Sunday'],
          'interests': ['Health & Wellness', 'Elderly Care'],
        },
        {
          'name': 'Kushagra',
          'hoursCompleted': 95.0,
          'leadershipScore': 8,
          'communicationScore': 7,
          'technicalScore': 9,
          'reliabilityScore': 94,
          'availability': ['Saturday'],
          'interests': ['Education', 'Emergency Aid'],
        },
        {
          'name': 'Shubh',
          'hoursCompleted': 15.0,
          'leadershipScore': 5,
          'communicationScore': 6,
          'technicalScore': 8,
          'reliabilityScore': 78,
          'availability': ['Sunday'],
          'interests': ['Arts & Culture', 'Food & Hunger'],
        },
        {
          'name': 'Noya',
          'hoursCompleted': 50.0,
          'leadershipScore': 9,
          'communicationScore': 8,
          'technicalScore': 6,
          'reliabilityScore': 89,
          'availability': ['Saturday', 'Sunday'],
          'interests': ['Animal Welfare', 'Community Support'],
        },
      ];

  // ── Payload builder ────────────────────────────────────────────────────────

  /// Serialises a list of volunteers for the Groq API prompt.
  static List<Map<String, dynamic>> buildVolunteerPayload(
    List<Map<String, dynamic>> volunteers,
  ) {
    return volunteers.map((v) {
      return {
        'name': v['name'],
        'hoursCompleted': v['hoursCompleted'],
        'leadershipScore': v['leadershipScore'],
        'communicationScore': v['communicationScore'],
        'technicalScore': v['technicalScore'],
        'reliabilityScore': v['reliabilityScore'],
        'availability': v['availability'],
        'interests': v['interests'],
      };
    }).toList();
  }

  // ── Local scoring ──────────────────────────────────────────────────────────

  /// Local heuristic compatibility scorer — complements the AI score.
  ///
  /// Factors (total: 100 pts):
  ///   [25] Leadership diversity   — presence & spread of leadership scores
  ///   [25] Experience balance     — low variance in hoursCompleted
  ///   [20] Interest alignment     — shared interest tags
  ///   [20] Availability overlap   — shared available days
  ///   [10] Communication spread   — at least one strong communicator
  static int teamCompatibilityScore(List<Map<String, dynamic>> members) {
    if (members.isEmpty) return 0;

    int score = 0;

    // [1] Leadership diversity — 25 pts
    final leaderScores = members
        .map((m) => (m['leadershipScore'] as num? ?? 0).toInt())
        .toList();
    final hasStrongLeader = leaderScores.any((s) => s >= 7);
    final leaderMean =
        leaderScores.reduce((a, b) => a + b) / leaderScores.length;
    if (hasStrongLeader) score += 15;
    if (leaderMean >= 5.5) score += 10;

    // [2] Experience balance — 25 pts (low std-dev = better balance)
    final hours =
        members.map((m) => (m['hoursCompleted'] as num? ?? 0).toDouble()).toList();
    final meanH = hours.reduce((a, b) => a + b) / hours.length;
    final variance = hours
            .map((h) => (h - meanH) * (h - meanH))
            .reduce((a, b) => a + b) /
        hours.length;
    final stdDev = variance > 0 ? variance : 1;
    // Lower stdDev = more balanced
    if (stdDev < 400) {
      score += 25;
    } else if (stdDev < 900) {
      score += 18;
    } else if (stdDev < 2000) {
      score += 10;
    } else {
      score += 5;
    }

    // [3] Interest alignment — 20 pts
    final allTags = <String>[];
    for (final m in members) {
      final t = m['interests'];
      if (t is List) allTags.addAll(t.map((e) => e.toString()));
    }
    final uniqueTags = allTags.toSet().length;
    final totalTags = allTags.length;
    // High overlap when totalTags >> uniqueTags
    final overlap = totalTags > 0 ? (totalTags - uniqueTags) / totalTags : 0.0;
    score += (overlap * 20).toInt().clamp(0, 20);

    // [4] Availability overlap — 20 pts
    final availSets = members.map((m) {
      final a = m['availability'];
      return a is List ? a.map((e) => e.toString()).toSet() : <String>{};
    }).toList();
    if (availSets.isNotEmpty) {
      Set<String> common = availSets.first;
      for (final s in availSets.skip(1)) {
        common = common.intersection(s);
      }
      if (common.length >= 2) {
        score += 20;
      } else if (common.length == 1) {
        score += 12;
      } else {
        score += 4;
      }
    }

    // [5] Communication spread — 10 pts
    final commScores = members
        .map((m) => (m['communicationScore'] as num? ?? 0).toInt())
        .toList();
    final hasStrongComm = commScores.any((s) => s >= 7);
    if (hasStrongComm) score += 10;

    return score.clamp(0, 100);
  }

  // ── Role assignment heuristic ──────────────────────────────────────────────

  /// Assigns a [TeamMemberRole] based on raw volunteer attributes.
  static TeamMemberRole assignRole(Map<String, dynamic> volunteer) {
    final leadership = (volunteer['leadershipScore'] as num? ?? 0).toInt();
    final communication = (volunteer['communicationScore'] as num? ?? 0).toInt();
    final technical = (volunteer['technicalScore'] as num? ?? 0).toInt();
    final hours = (volunteer['hoursCompleted'] as num? ?? 0).toDouble();

    // Leadership gate: must have high score OR high experience to be leader
    if (leadership >= 8 || (leadership >= 7 && hours >= 50)) {
      return TeamMemberRole.leader;
    }
    if (communication >= 8) return TeamMemberRole.communicator;
    if (technical >= 8) return TeamMemberRole.technical;
    return TeamMemberRole.coordinator;
  }

  // ── Strengths derivation ───────────────────────────────────────────────────

  /// Derives a list of human-readable strength labels from raw scores.
  static List<String> deriveStrengths(Map<String, dynamic> volunteer) {
    final strengths = <String>[];
    final leadership = (volunteer['leadershipScore'] as num? ?? 0).toInt();
    final communication = (volunteer['communicationScore'] as num? ?? 0).toInt();
    final technical = (volunteer['technicalScore'] as num? ?? 0).toInt();
    final hours = (volunteer['hoursCompleted'] as num? ?? 0).toDouble();
    final reliability = (volunteer['reliabilityScore'] as num? ?? 0).toInt();

    if (leadership >= 7) strengths.add('Leadership');
    if (communication >= 7) strengths.add('Communication');
    if (technical >= 7) strengths.add('Technical Skills');
    if (hours >= 50) strengths.add('Experienced');
    if (reliability >= 90) strengths.add('Highly Reliable');
    if (strengths.isEmpty) strengths.add('Team Player');

    return strengths;
  }

  // ── Score label helpers ────────────────────────────────────────────────────

  static String compatibilityLabel(int score) {
    if (score >= 90) return 'Exceptional';
    if (score >= 75) return 'Excellent';
    if (score >= 60) return 'Good';
    if (score >= 45) return 'Fair';
    return 'Developing';
  }
}

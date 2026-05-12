import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/volunteer_team.dart';
import '../models/team_member_role.dart';

/// GroqService — Groq API integration for VolunteerSync AI.
///
/// Always generates a SINGLE team named "Team Alpha" using ONLY the
/// registered volunteers passed in. The AI is explicitly prevented from
/// inventing names. Every member returned by the API is validated against
/// the input list before being accepted.
///
/// Offline / demo mode:
///   When [_apiKey] is the placeholder string the service automatically
///   returns a realistic mock Team Alpha without any network call.
class GroqService {
  // ── Config ─────────────────────────────────────────────────────────────────
  static const _apiKey =
      String.fromEnvironment('GROQ_API_KEY', defaultValue: 'YOUR_GROQ_API_KEY');
  static const _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'llama-3.3-70b-versatile';

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Sends [volunteers] to Groq and returns a single-element list containing
  /// "Team Alpha" — formed exclusively from the provided volunteer names.
  ///
  /// Falls back to [_mockTeam] on API failure or when the key is unset.
  static Future<List<VolunteerTeam>> generateVolunteerTeams({
    required String eventName,
    required List<Map<String, dynamic>> volunteers,
  }) async {
    // ── Demo / offline mode ─────────────────────────────────────────────────
    if (_apiKey == 'YOUR_GROQ_API_KEY' || _apiKey.isEmpty) {
      await Future.delayed(const Duration(seconds: 2)); // simulate latency
      return [_mockTeam(volunteers, eventName)];
    }

    try {
      final volunteersJson = jsonEncode(volunteers);
      final prompt = _buildPrompt(eventName, volunteersJson);

      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': _model,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are an expert volunteer team formation AI. '
                      'You ONLY respond with valid JSON. '
                      'Never include markdown, code fences, explanations, or any text outside the JSON object. '
                      'NEVER invent volunteer names. Only use names from the user-provided list.',
                },
                {
                  'role': 'user',
                  'content': prompt,
                },
              ],
              'temperature': 0.5,
              'max_tokens': 2048,
              'response_format': {'type': 'json_object'},
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final content =
            (data['choices'] as List).first['message']['content'] as String;
        final parsed = _parseResponse(content, volunteers);
        if (parsed != null) return [parsed];
      }

      // Non-200 or parse failed — fall through to mock
    } catch (_) {
      // Network / parse error — fall through to mock
    }

    return [_mockTeam(volunteers, eventName)];
  }

  // ── Prompt builder ─────────────────────────────────────────────────────────

  static String _buildPrompt(String eventName, String volunteersJson) => '''
IMPORTANT CONSTRAINTS — FOLLOW EXACTLY:
1. Use ONLY the volunteers listed below. NEVER create or invent new names.
2. Return ONLY ONE team. The team name MUST be "Team Alpha".
3. Every member in your response MUST match a name from the volunteer list below exactly.
4. Return valid JSON only — no markdown, no code fences, no explanations.

You are forming a single balanced volunteer team for the event: "$eventName".

Registered volunteers (use ONLY these people — no others):
$volunteersJson

Your task:
1. Include ALL volunteers from the list above as members of Team Alpha.
2. Assign each volunteer exactly one role: Leader, Communication, Technical, or Coordinator.
3. Select EXACTLY ONE Leader — choose the volunteer with the highest COMPOSITE PERFORMANCE SCORE: (hoursCompleted / 120 × 40) + (reliabilityScore / 100 × 30) + (leadershipScore / 10 × 30). This rewards volunteers who have both experience AND reliability.
4. Assign Communication role to the volunteer with the highest communicationScore (excluding the Leader).
5. Assign Technical role to the volunteer with the highest technicalScore (excluding Leader and Communication).
6. Assign Coordinator role to all remaining volunteers.
7. Generate a compatibility score (0–100) reflecting team balance and skill distribution.
8. Write one short AI insight (1–2 sentences) explaining why this team works well together.

Respond ONLY with this exact JSON (no other text whatsoever):
{
  "teamName": "Team Alpha",
  "compatibilityScore": 94,
  "generatedReasoning": "Strong leadership paired with balanced communication and technical skills.",
  "members": [
    {
      "name": "ExactNameFromList",
      "role": "Leader",
      "strengths": ["Leadership", "Organisation"],
      "hours": 48.5,
      "interests": ["Education", "Community Support"]
    }
  ]
}

Valid roles: Leader, Communication, Technical, Coordinator.
FINAL REMINDER: Team name = "Team Alpha". Use ONLY names from the provided list above. Return ONE team only.
''';

  // ── Response parser ────────────────────────────────────────────────────────

  /// Parses the Groq response into a single [VolunteerTeam].
  ///
  /// Accepts both single-object `{teamName, members, ...}` and the old
  /// array format `{teams: [{...}]}`. After parsing, every member whose
  /// name does NOT appear in [registeredVolunteers] is silently removed,
  /// preventing hallucinated names from reaching the UI.
  static VolunteerTeam? _parseResponse(
    String content,
    List<Map<String, dynamic>> registeredVolunteers,
  ) {
    try {
      // Strip any accidental markdown fences
      final cleaned = content
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final json = jsonDecode(cleaned) as Map<String, dynamic>;

      // Build a lowercase set of valid registered names for O(1) lookup
      final validNames = registeredVolunteers
          .map((v) => (v['name'] as String? ?? '').toLowerCase().trim())
          .toSet();

      Map<String, dynamic> teamJson;

      // Handle both response shapes
      if (json.containsKey('teams')) {
        // Old array format — take the first team only
        final teams = json['teams'] as List;
        if (teams.isEmpty) return null;
        teamJson = Map<String, dynamic>.from(
            teams.whereType<Map<String, dynamic>>().first);
      } else if (json.containsKey('teamName') || json.containsKey('members')) {
        // New single-object format
        teamJson = json;
      } else {
        return null;
      }

      // Force team name to "Team Alpha" regardless of what the AI returned
      teamJson['teamName'] = 'Team Alpha';

      // Filter members: only keep names that exist in the registered list
      final rawMembers = teamJson['members'];
      if (rawMembers is List) {
        teamJson['members'] = rawMembers.whereType<Map<String, dynamic>>().where(
          (m) {
            final name = (m['name'] as String? ?? '').toLowerCase().trim();
            return name.isNotEmpty && validNames.contains(name);
          },
        ).toList();
      }

      // Ensure at least one member survived validation
      if ((teamJson['members'] as List?)?.isEmpty ?? true) return null;

      final team = VolunteerTeam.fromJson(teamJson);

      // Ensure exactly one leader; if AI didn't assign one, promote the first
      final hasLeader = team.members.any((m) => m.role == TeamMemberRole.leader);
      if (!hasLeader && team.members.isNotEmpty) {
        final first = team.members.first;
        final promoted = TeamMember(
          name: first.name,
          role: TeamMemberRole.leader,
          strengths: ['Leadership', 'Decision Making', 'Motivation'],
          hours: first.hours,
          interests: first.interests,
        );
        final updatedMembers = [promoted, ...team.members.skip(1)];
        return VolunteerTeam(
          teamName: 'Team Alpha',
          compatibilityScore: team.compatibilityScore,
          members: updatedMembers,
          generatedReasoning: team.generatedReasoning,
          assignedRoles: updatedMembers.map((m) => m.role.label).toSet().toList(),
        );
      }

      return team;
    } catch (_) {
      return null;
    }
  }

  // ── Performance score helper ────────────────────────────────────────────────

  /// Composite performance score used for leader selection.
  /// hours (40%) + reliability (30%) + leadership (30%).
  /// Normalised so each factor contributes a 0–100 range component.
  static double _performanceScore(Map<String, dynamic> v) {
    final hours      = ((v['hoursCompleted']  as num?) ?? 0).toDouble();
    final reliability = ((v['reliabilityScore'] as num?) ?? 0).toDouble();
    final leadership  = ((v['leadershipScore']  as num?) ?? 0).toDouble();
    // Normalise: hours max ≈ 120, reliability max = 100, leadership max = 10
    return (hours / 120.0 * 40.0) +
           (reliability / 100.0 * 30.0) +
           (leadership / 10.0 * 30.0);
  }

  // ── Mock Team Alpha (offline / demo) ───────────────────────────────────────

  /// Builds a single "Team Alpha" from [volunteers] using performance-based
  /// role assignment. All provided volunteers are included — no names invented.
  static VolunteerTeam _mockTeam(
    List<Map<String, dynamic>> volunteers,
    String eventName,
  ) {
    if (volunteers.isEmpty) {
      return VolunteerTeam(
        teamName: 'Team Alpha',
        compatibilityScore: 0,
        members: [],
        generatedReasoning: 'No registered volunteers found for this event.',
        assignedRoles: [],
      );
    }

    const strengthsByRole = {
      TeamMemberRole.leader: ['Leadership', 'Decision Making', 'Motivation'],
      TeamMemberRole.communicator: ['Communication', 'Active Listening', 'Empathy'],
      TeamMemberRole.technical: ['Technical Skills', 'Problem Solving', 'Attention to Detail'],
      TeamMemberRole.coordinator: ['Organisation', 'Time Management', 'Logistics'],
    };

    // Sort a working copy by composite performance score to pick the leader
    final sorted = [...volunteers]..sort((a, b) =>
        _performanceScore(b).compareTo(_performanceScore(a)));

    // Track which indices have been role-assigned
    final assigned = <int>{};
    final members = List<TeamMember?>.filled(volunteers.length, null);

    // ── 1. Pick Leader: highest leadershipScore ─────────────────────────────
    final leaderOrigIdx = volunteers.indexOf(sorted.first);
    assigned.add(leaderOrigIdx);

    // ── 2. Pick Communicator: highest communicationScore among unassigned ───
    int commIdx = -1;
    int bestComm = -1;
    for (var i = 0; i < volunteers.length; i++) {
      if (assigned.contains(i)) continue;
      final s = (volunteers[i]['communicationScore'] as num? ?? 0).toInt();
      if (s > bestComm) {
        bestComm = s;
        commIdx = i;
      }
    }
    if (commIdx >= 0) assigned.add(commIdx);

    // ── 3. Pick Technical: highest technicalScore among unassigned ──────────
    int techIdx = -1;
    int bestTech = -1;
    for (var i = 0; i < volunteers.length; i++) {
      if (assigned.contains(i)) continue;
      final s = (volunteers[i]['technicalScore'] as num? ?? 0).toInt();
      if (s > bestTech) {
        bestTech = s;
        techIdx = i;
      }
    }
    if (techIdx >= 0) assigned.add(techIdx);

    // ── 4. Build TeamMember list ─────────────────────────────────────────────
    final teamMembers = <TeamMember>[];
    for (var i = 0; i < volunteers.length; i++) {
      final v = volunteers[i];
      final name = v['name'] as String? ?? 'Volunteer';
      final hours = ((v['hoursCompleted'] as num?) ?? 0).toDouble();
      final interests = () {
        final t = v['interests'];
        return t is List ? t.map((e) => e.toString()).toList() : <String>[];
      }();

      TeamMemberRole role;
      if (i == leaderOrigIdx) {
        role = TeamMemberRole.leader;
      } else if (i == commIdx) {
        role = TeamMemberRole.communicator;
      } else if (i == techIdx) {
        role = TeamMemberRole.technical;
      } else {
        role = TeamMemberRole.coordinator;
      }

      teamMembers.add(TeamMember(
        name: name,
        role: role,
        strengths: strengthsByRole[role]!,
        hours: hours,
        interests: interests,
      ));
    }

    // Sort so leader appears first
    teamMembers.sort((a, b) {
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
      compatibilityScore: 91,
      members: teamMembers,
      generatedReasoning:
          'Strong leadership paired with complementary communication and '
          'technical strengths. All registered volunteers are evenly '
          'distributed across key roles for maximum event effectiveness.',
      assignedRoles: teamMembers.map((m) => m.role.label).toSet().toList(),
    );
  }
}

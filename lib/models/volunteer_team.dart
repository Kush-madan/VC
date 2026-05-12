import 'team_member_role.dart';

// ── TeamMember ────────────────────────────────────────────────────────────────

/// A single volunteer assigned to a team with their AI-determined role.
class TeamMember {
  final String name;
  final TeamMemberRole role;
  final List<String> strengths;
  final double hours;           // total completed volunteer hours
  final List<String> interests; // Cause Compass tags

  const TeamMember({
    required this.name,
    required this.role,
    required this.strengths,
    required this.hours,
    required this.interests,
  });

  // ── Serialisation ──────────────────────────────────────────────────────────

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    return TeamMember(
      name: (json['name'] as String?) ?? 'Unknown',
      role: TeamMemberRoleX.fromString((json['role'] as String?) ?? ''),
      strengths: _stringList(json['strengths']),
      hours: ((json['hours'] as num?) ?? 0).toDouble(),
      interests: _stringList(json['interests']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'role': role.label,
        'strengths': strengths,
        'hours': hours,
        'interests': interests,
      };

  static List<String> _stringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return [];
  }
}

// ── VolunteerTeam ─────────────────────────────────────────────────────────────

/// An AI-generated balanced volunteer team for an event.
class VolunteerTeam {
  final String teamName;
  final int compatibilityScore; // 0–100
  final List<TeamMember> members;
  final String generatedReasoning; // AI explanation
  final List<String> assignedRoles; // role labels present in the team

  const VolunteerTeam({
    required this.teamName,
    required this.compatibilityScore,
    required this.members,
    required this.generatedReasoning,
    required this.assignedRoles,
  });

  // ── Derived helpers ────────────────────────────────────────────────────────

  bool get hasLeader =>
      members.any((m) => m.role == TeamMemberRole.leader);

  int get memberCount => members.length;

  double get averageHours =>
      members.isEmpty ? 0 : members.map((m) => m.hours).reduce((a, b) => a + b) / members.length;

  // ── Serialisation ──────────────────────────────────────────────────────────

  factory VolunteerTeam.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'];
    final members = rawMembers is List
        ? rawMembers
            .whereType<Map<String, dynamic>>()
            .map(TeamMember.fromJson)
            .toList()
        : <TeamMember>[];

    // Derive assignedRoles from members if not provided explicitly
    final rolesFromJson = json['assignedRoles'];
    final assignedRoles = rolesFromJson is List
        ? rolesFromJson.map((e) => e.toString()).toList()
        : members.map((m) => m.role.label).toSet().toList();

    return VolunteerTeam(
      teamName: (json['teamName'] as String?) ?? 'Team',
      compatibilityScore:
          ((json['compatibilityScore'] as num?) ?? 0).toInt().clamp(0, 100),
      members: members,
      generatedReasoning: (json['generatedReasoning'] as String?) ?? '',
      assignedRoles: List<String>.from(assignedRoles),
    );
  }

  Map<String, dynamic> toJson() => {
        'teamName': teamName,
        'compatibilityScore': compatibilityScore,
        'members': members.map((m) => m.toJson()).toList(),
        'generatedReasoning': generatedReasoning,
        'assignedRoles': assignedRoles,
      };
}

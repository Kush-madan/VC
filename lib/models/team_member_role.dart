/// Role taxonomy for AI-generated volunteer teams.
///
/// Each role maps to a display label, an emoji badge, a colour,
/// and a short description used in the TeamCard UI.
enum TeamMemberRole {
  leader,
  communicator,
  technical,
  coordinator,
}

extension TeamMemberRoleX on TeamMemberRole {
  String get label {
    switch (this) {
      case TeamMemberRole.leader:
        return 'Leader';
      case TeamMemberRole.communicator:
        return 'Communication';
      case TeamMemberRole.technical:
        return 'Technical';
      case TeamMemberRole.coordinator:
        return 'Coordinator';
    }
  }

  String get emoji {
    switch (this) {
      case TeamMemberRole.leader:
        return '👑';
      case TeamMemberRole.communicator:
        return '📢';
      case TeamMemberRole.technical:
        return '🛠';
      case TeamMemberRole.coordinator:
        return '🤝';
    }
  }

  /// Short description shown in role badge tooltips.
  String get description {
    switch (this) {
      case TeamMemberRole.leader:
        return 'Drives team direction and decisions';
      case TeamMemberRole.communicator:
        return 'Keeps the team connected and aligned';
      case TeamMemberRole.technical:
        return 'Handles specialised or technical tasks';
      case TeamMemberRole.coordinator:
        return 'Manages logistics and coordination';
    }
  }

  /// Parse a raw string from the AI response (case-insensitive).
  static TeamMemberRole fromString(String raw) {
    final s = raw.toLowerCase().trim();
    if (s.contains('lead')) return TeamMemberRole.leader;
    if (s.contains('comm')) return TeamMemberRole.communicator;
    if (s.contains('tech')) return TeamMemberRole.technical;
    if (s.contains('coord')) return TeamMemberRole.coordinator;
    // Default fallback
    return TeamMemberRole.coordinator;
  }
}

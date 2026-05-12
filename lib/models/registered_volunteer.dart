class RegisteredVolunteer {
  final String uid;
  final String name;
  final String email;
  final List<String> tags;

  const RegisteredVolunteer({
    required this.uid,
    required this.name,
    required this.email,
    this.tags = const [],
  });

  factory RegisteredVolunteer.fromJson(Map<String, dynamic> json, String uid) {
    return RegisteredVolunteer(
      uid: uid,
      name: (json['name'] as String? ?? '').trim(),
      email: (json['email'] as String? ?? '').trim(),
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((t) => t.toString())
          .where((t) => t.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'tags': tags,
      };
}

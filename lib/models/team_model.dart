class TeamMember {
  final String id;
  final String name;
  final String email;
  final String role;
  final String roleLabel;
  final bool canSignIn;
  final bool isYou;
  const TeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.roleLabel,
    required this.canSignIn,
    required this.isYou,
  });

  factory TeamMember.fromJson(Map<String, dynamic> j) {
    final name = (j['name'] ?? '').toString().trim();
    final email = (j['email'] ?? '').toString();
    return TeamMember(
      id: '${j['id']}',
      name: name.isEmpty ? email : name,
      email: email,
      role: '${j['role'] ?? ''}',
      roleLabel: '${j['role_label'] ?? j['role'] ?? ''}',
      canSignIn: j['can_sign_in'] == true,
      isYou: j['is_you'] == true,
    );
  }
}

class Team {
  final List<TeamMember> members;

  /// Value and label: owner, manager, staff.
  final List<(String, String)> roles;
  const Team(this.members, this.roles);

  /// What each role may do, in words (the server sends ability codes).
  static String roleHint(String role) => switch (role) {
        'owner' => 'Everything, including money, settings and the team',
        'manager' => 'Orders, sold-out dishes, hours, deals, reviews, reports',
        'staff' => 'Orders and sold-out dishes only',
        _ => '',
      };

  factory Team.fromJson(Map<String, dynamic> j) {
    final meta = j['meta'];
    final roles = meta is Map && meta['roles'] is List
        ? (meta['roles'] as List).whereType<Map>()
        : const <Map>[];
    return Team(
      [
        for (final m in (j['data'] as List? ?? const []).whereType<Map>())
          TeamMember.fromJson(m.cast<String, dynamic>()),
      ],
      [for (final r in roles) ('${r['value']}', '${r['label']}')],
    );
  }
}

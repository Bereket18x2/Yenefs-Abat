


// ═══════════════════════════════════════════════
// USER MODEL
// ═══════════════════════════════════════════════

class UserProfile {
  final String name;
  final String contact;
  final int age;
  final String gender;
  final String role;
  final bool verified;
  UserProfile({
    required this.name, required this.contact,
    required this.age, required this.gender, required this.role,
    this.verified = false,
  });
  Map<String, dynamic> toJson() => {
    'name': name, 'contact': contact, 'age': age, 'gender': gender,
    'role': role, 'verified': verified,
  };
  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    name: j['name'] ?? '', contact: j['contact'] ?? '',
    age: j['age'] ?? 0, gender: j['gender'] ?? '', role: j['role'] ?? '',
    verified: j['verified'] ?? false,
  );
}

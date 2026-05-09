class VolunteerModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final DateTime joinedAt;

  VolunteerModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.joinedAt,
  });

  factory VolunteerModel.fromMap(String uid, Map<dynamic, dynamic> map) {
    return VolunteerModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
      joinedAt: DateTime.fromMillisecondsSinceEpoch(
        map['joinedAt'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'joinedAt': joinedAt.millisecondsSinceEpoch,
    };
  }
}
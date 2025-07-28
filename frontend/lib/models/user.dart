class User {
  final String id;
  final String name;
  final String email;
  final Map<String, dynamic>? location;

  List<dynamic>? get coordinates => location?['coordinates'];

  User({
    required this.id,
    required this.name,
    required this.email,
    this.location,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      location: json['location'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'email': email,
      'location': location,
    };
  }
}

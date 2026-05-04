/// Represents a user of the app.
class AppUser {
  final String uid;
  final String phone;
  final String displayName;
  final String pincode;
  final double? latitude;
  final double? longitude;
  final String city;
  final String locale; // 'en' or 'hi'
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.phone,
    this.displayName = '',
    this.pincode = '',
    this.latitude,
    this.longitude,
    this.city = '',
    this.locale = 'en',
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map, {String? uid}) {
    return AppUser(
      uid: uid ?? map['uid'] ?? '',
      phone: map['phone'] ?? '',
      displayName: map['displayName'] ?? '',
      pincode: map['pincode'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      city: map['city'] ?? '',
      locale: map['locale'] ?? 'en',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'phone': phone,
      'displayName': displayName,
      'pincode': pincode,
      'latitude': latitude,
      'longitude': longitude,
      'city': city,
      'locale': locale,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  AppUser copyWith({
    String? uid,
    String? phone,
    String? displayName,
    String? pincode,
    double? latitude,
    double? longitude,
    String? city,
    String? locale,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      phone: phone ?? this.phone,
      displayName: displayName ?? this.displayName,
      pincode: pincode ?? this.pincode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      city: city ?? this.city,
      locale: locale ?? this.locale,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

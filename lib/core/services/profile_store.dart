import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  const UserProfile({required this.name, required this.phone, required this.email, required this.shopName, required this.shopAddress, this.photoData});
  final String name;
  final String phone;
  final String email;
  final String shopName;
  final String shopAddress;
  final String? photoData;

  UserProfile copyWith({String? name, String? phone, String? email, String? shopName, String? shopAddress, String? photoData}) => UserProfile(
    name: name ?? this.name, phone: phone ?? this.phone, email: email ?? this.email, shopName: shopName ?? this.shopName, shopAddress: shopAddress ?? this.shopAddress, photoData: photoData ?? this.photoData,
  );

  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'email': email, 'shopName': shopName, 'shopAddress': shopAddress, 'photoData': photoData};
  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(name: m['name'] as String? ?? '', phone: m['phone'] as String? ?? '', email: m['email'] as String? ?? '', shopName: m['shopName'] as String? ?? '', shopAddress: m['shopAddress'] as String? ?? '', photoData: m['photoData'] as String?);
  String encode() => jsonEncode(toMap());
  static UserProfile? decode(String? raw) => raw == null || raw.isEmpty ? null : UserProfile.fromMap(jsonDecode(raw) as Map<String, dynamic>);
}

class ProfileStore {
  ProfileStore(this._prefs);
  final SharedPreferences _prefs;
  String _key(String uid) => 'profile_$uid';

  UserProfile? load(String uid) => UserProfile.decode(_prefs.getString(_key(uid)));
  Future<void> save(String uid, UserProfile profile) => _prefs.setString(_key(uid), profile.encode());
}


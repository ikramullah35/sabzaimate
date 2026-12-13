import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  const UserProfile({required this.name, required this.phone, required this.email, required this.shopName, required this.shopAddress, this.photoData, this.shopCity = '', this.shopPhone = '', this.shopLogo});
  final String name;
  final String phone;
  final String email;
  final String shopName;
  final String shopAddress;
  final String? photoData;
  final String shopCity;
  final String shopPhone;
  final String? shopLogo;

  UserProfile copyWith({String? name, String? phone, String? email, String? shopName, String? shopAddress, String? photoData, String? shopCity, String? shopPhone, String? shopLogo}) => UserProfile(
    name: name ?? this.name, phone: phone ?? this.phone, email: email ?? this.email, shopName: shopName ?? this.shopName, shopAddress: shopAddress ?? this.shopAddress, photoData: photoData ?? this.photoData,
    shopCity: shopCity ?? this.shopCity, shopPhone: shopPhone ?? this.shopPhone, shopLogo: shopLogo ?? this.shopLogo,
  );

  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'email': email, 'shopName': shopName, 'shopAddress': shopAddress, 'photoData': photoData, 'shopCity': shopCity, 'shopPhone': shopPhone, 'shopLogo': shopLogo};
  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(name: m['name'] as String? ?? '', phone: m['phone'] as String? ?? '', email: m['email'] as String? ?? '', shopName: m['shopName'] as String? ?? '', shopAddress: m['shopAddress'] as String? ?? '', photoData: m['photoData'] as String?, shopCity: m['shopCity'] as String? ?? '', shopPhone: m['shopPhone'] as String? ?? '', shopLogo: m['shopLogo'] as String?);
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


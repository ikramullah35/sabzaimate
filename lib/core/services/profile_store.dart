import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../sync/record_table.dart';

class UserProfile {
  const UserProfile({this.name = '', this.phone = '', this.email = '', this.shopName = '', this.shopAddress = '', this.photoData, this.shopCity = '', this.shopPhone = '', this.shopLogo, this.ownerName = '', this.businessType = 'Vegetable shop', this.currency = 'PKR'});
  final String name;
  final String phone;
  final String email;
  final String shopName;
  final String shopAddress;
  final String? photoData;
  final String shopCity;
  final String shopPhone;
  final String? shopLogo;
  final String ownerName;
  final String businessType;
  final String currency;

  static const List<String> currencies = ['PKR', 'INR', 'BDT', 'AFN', 'AED', 'SAR', 'USD', 'GBP', 'EUR'];
  static const List<String> businessTypes = ['Vegetable shop', 'Fruit shop', 'Fruit & vegetable shop', 'Wholesaler', 'Street cart', 'General store', 'Other'];

  /// Pass an empty string to [photoData] or [shopLogo] to remove the image.
  UserProfile copyWith({String? name, String? phone, String? email, String? shopName, String? shopAddress, String? photoData, String? shopCity, String? shopPhone, String? shopLogo, String? ownerName, String? businessType, String? currency}) => UserProfile(
    name: name ?? this.name, phone: phone ?? this.phone, email: email ?? this.email, shopName: shopName ?? this.shopName, shopAddress: shopAddress ?? this.shopAddress, photoData: photoData ?? this.photoData,
    shopCity: shopCity ?? this.shopCity, shopPhone: shopPhone ?? this.shopPhone, shopLogo: shopLogo ?? this.shopLogo,
    ownerName: ownerName ?? this.ownerName, businessType: businessType ?? this.businessType, currency: currency ?? this.currency,
  );

  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'email': email, 'shopName': shopName, 'shopAddress': shopAddress, 'photoData': photoData, 'shopCity': shopCity, 'shopPhone': shopPhone, 'shopLogo': shopLogo, 'ownerName': ownerName, 'businessType': businessType, 'currency': currency};
  factory UserProfile.fromMap(Map<String, dynamic> m) {
    final name = m['name'] as String? ?? '';
    final currency = m['currency'] as String?;
    final type = m['businessType'] as String?;
    return UserProfile(
      name: name, phone: m['phone'] as String? ?? '', email: m['email'] as String? ?? '', shopName: m['shopName'] as String? ?? '', shopAddress: m['shopAddress'] as String? ?? '', photoData: m['photoData'] as String?, shopCity: m['shopCity'] as String? ?? '', shopPhone: m['shopPhone'] as String? ?? '', shopLogo: m['shopLogo'] as String?,
      // Profiles saved before this field existed used one name for both.
      ownerName: m['ownerName'] as String? ?? name,
      businessType: businessTypes.contains(type) ? type! : businessTypes.first,
      currency: currencies.contains(currency) ? currency! : currencies.first,
    );
  }
  String encode() => jsonEncode(toMap());
  static UserProfile? decode(String? raw) => raw == null || raw.isEmpty ? null : UserProfile.fromMap(jsonDecode(raw) as Map<String, dynamic>);
}

class ProfileStore {
  ProfileStore(this._prefs);
  final SharedPreferences _prefs;
  String _key(String uid) => 'profile_$uid';

  UserProfile? load(String uid) => UserProfile.decode(_prefs.getString(_key(uid)));
  Future<bool> save(String uid, UserProfile profile) => _prefs.setString(_key(uid), profile.encode());
}

/// The signed-in user's profile, kept in step with Firebase Auth.
class ProfileController extends ChangeNotifier {
  ProfileController(SharedPreferences prefs, FirebaseAuth auth) : _store = ProfileStore(prefs) {
    _apply(auth.currentUser);
    _sub = auth.userChanges().listen((user) {
      _apply(user);
      notifyListeners();
    });
  }

  final ProfileStore _store;
  late final StreamSubscription<User?> _sub;
  User? _user;
  UserProfile _profile = const UserProfile();

  UserProfile get profile => _profile;
  bool get isSignedIn => _user != null;

  /// The saved profile of each account used since the app started: one item,
  /// or none before the first save. Kept per account so that switching users
  /// can never look like a change to someone else's profile.
  final Map<String, List<UserProfile>> _saved = {};
  List<UserProfile> _savedFor(String uid) => _saved[uid] ??= [?_store.load(uid)];

  /// Syncs the profile of [uid]. The login email is left out; Firebase
  /// Authentication owns it.
  RecordTable<Object> tableFor(String uid) => RecordTable<UserProfile>(
        name: 'profile',
        storageKey: 'profile',
        list: _savedFor(uid),
        idOf: (_) => 'main',
        toMap: (p) => p.toMap()..remove('email'),
        fromMap: UserProfile.fromMap,
        // Two pictures have to fit in one document.
        photoLimit: 450000,
        onMerged: () async {
          if (_user?.uid == uid) {
            _apply(_user);
            notifyListeners();
          }
          final profile = _savedFor(uid).firstOrNull;
          if (profile != null && !await _store.save(uid, profile)) throw StateError('Could not store profile');
        },
      );

  void _apply(User? user) {
    _user = user;
    if (user == null) {
      _profile = const UserProfile();
      return;
    }
    final saved = _savedFor(user.uid).firstOrNull ?? const UserProfile();
    final displayName = user.displayName?.trim() ?? '';
    _profile = saved.copyWith(
      name: saved.name.isEmpty ? displayName : null,
      ownerName: saved.ownerName.isEmpty ? displayName : null,
      // Firebase owns the login email; a saved copy could be out of date.
      email: user.email,
    );
  }

  Future<void> save(UserProfile updated) async {
    final user = _user;
    if (user == null) throw StateError('Not signed in');
    await _store.save(user.uid, updated);
    _savedFor(user.uid)
      ..clear()
      ..add(updated);
    _profile = updated;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

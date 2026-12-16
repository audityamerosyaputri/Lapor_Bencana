import 'package:flutter/foundation.dart';

class LocalProfileState extends ChangeNotifier {
  LocalProfileState._();

  static final LocalProfileState instance = LocalProfileState._();

  String name = 'Aya Puspita';
  String email = 'aya@email.com';
  String phone = '+62 812-3456-7890';
  String birthDate = '';
  String address = '';
  Uint8List? photoBytes;
  String? photoUrl;

  String get initial =>
      name.trim().isEmpty ? 'A' : name.trim()[0].toUpperCase();
  String get navigationName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Aya' : parts.first;
  }

  void update({
    required String name,
    required String email,
    required String phone,
    required String birthDate,
    required String address,
  }) {
    this.name = name;
    this.email = email;
    this.phone = phone;
    this.birthDate = birthDate;
    this.address = address;
    notifyListeners();
  }

  void updatePhoto(Uint8List? bytes) {
    photoBytes = bytes;
    notifyListeners();
  }

  void updatePhotoUrl(String? url) {
    photoUrl = url;
    notifyListeners();
  }
}

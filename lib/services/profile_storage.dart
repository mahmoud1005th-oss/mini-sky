import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileStorage {
  static const _kNameKey = 'player_nickname';
  static const _kAvatarKey = 'player_avatar_json';

  static Future<void> saveProfile(String nickname, Map<String, dynamic> avatarJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNameKey, nickname);
    await prefs.setString(_kAvatarKey, jsonEncode(avatarJson));
  }

  static Future<({String nickname, Map<String, dynamic>? avatarJson})> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_kNameKey) ?? 'Soldier_01';
    final rawAvatar = prefs.getString(_kAvatarKey);
    return (
      nickname: name,
      avatarJson: rawAvatar != null ? jsonDecode(rawAvatar) as Map<String, dynamic> : null,
    );
  }
}

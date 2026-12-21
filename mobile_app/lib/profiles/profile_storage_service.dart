import 'dart:convert';

import 'package:omnipad_shared/omnipad_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists controller profiles, custom layouts, and sensitivity settings locally as JSON.
class ProfileStorageService {
  static const _profilesKey = 'omnipad_profiles_v1';
  static const _activeIdKey = 'omnipad_active_profile_id_v1';
  static const _lastHostIpKey = 'omnipad_last_host_ip_v1';

  Future<({List<ControllerProfile> profiles, String activeId})> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profilesKey);
    final activeId = prefs.getString(_activeIdKey) ?? 'default';

    if (raw == null || raw.isEmpty) {
      final initial = [ControllerProfile.createDefault()];
      await saveAll(initial, 'default');
      return (profiles: initial, activeId: 'default');
    }

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(ControllerProfile.fromJson)
          .toList();
      if (parsed.isEmpty) {
        final initial = [ControllerProfile.createDefault()];
        return (profiles: initial, activeId: 'default');
      }
      final validActive =
          parsed.any((p) => p.id == activeId) ? activeId : parsed.first.id;
      return (profiles: parsed, activeId: validActive);
    } catch (_) {
      final initial = [ControllerProfile.createDefault()];
      return (profiles: initial, activeId: 'default');
    }
  }

  Future<void> saveAll(
    List<ControllerProfile> profiles,
    String activeId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_profilesKey, encoded);
    await prefs.setString(_activeIdKey, activeId);
  }

  Future<String?> loadLastHostIp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastHostIpKey);
  }

  Future<void> saveLastHostIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastHostIpKey, ip);
  }
}

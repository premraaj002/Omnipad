import 'dart:convert';
import 'dart:io';

import 'package:omnipad_shared/omnipad_shared.dart';

/// Persists desktop controller profiles in `%APPDATA%\OmniPad\profiles.json`.
class DesktopProfileStore {
  File _resolveFile() {
    final appData = Platform.environment['APPDATA'] ?? Directory.current.path;
    return File('$appData${Platform.pathSeparator}OmniPad${Platform.pathSeparator}profiles.json');
  }

  Future<List<ControllerProfile>> loadProfiles() async {
    try {
      final file = _resolveFile();
      if (!await file.exists()) {
        final defaults = [
          ControllerProfile.createDefault(
            id: 'xbox_default',
            name: 'Xbox 360 Default',
            mode: ControllerMode.xbox360,
          ),
          ControllerProfile.createDefault(
            id: 'ps_default',
            name: 'PlayStation DS4 Default',
            mode: ControllerMode.dualShock4,
          ),
        ];
        await saveProfiles(defaults);
        return defaults;
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ControllerProfile.fromJson)
          .toList();
    } catch (_) {
      return [ControllerProfile.createDefault()];
    }
  }

  Future<void> saveProfiles(List<ControllerProfile> profiles) async {
    try {
      final file = _resolveFile();
      await file.parent.create(recursive: true);
      await file.writeAsString(
        const JsonEncoder.withIndent('  ')
            .convert(profiles.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }
}

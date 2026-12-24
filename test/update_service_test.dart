import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/update_service.dart';

void main() {
  group('UpdateInfo', () {
    test('parses valid version.json and compares version codes correctly', () {
      final info = UpdateInfo.fromJson({
        'versionCode': 5,
        'versionName': '1.3.0',
        'apkUrl': 'https://github.com/plastikjava/joshbox/releases/latest/download/joshbox.apk',
        'changelog': 'Neues Spiel hinzugefügt!',
      });
      expect(info, isNotNull);
      expect(info!.versionCode, 5);
      expect(info.versionName, '1.3.0');
      expect(info.changelog, 'Neues Spiel hinzugefügt!');
      expect(info.isNewerThan(4), isTrue);
      expect(info.isNewerThan(5), isFalse);
      expect(info.isNewerThan(6), isFalse);
    });

    test('returns null for missing or invalid fields', () {
      expect(UpdateInfo.fromJson({}), isNull);
      expect(UpdateInfo.fromJson({'versionCode': 0, 'versionName': '1.0.0', 'apkUrl': 'https://x'}), isNull);
      expect(UpdateInfo.fromJson({'versionCode': 2, 'versionName': '', 'apkUrl': 'https://x'}), isNull);
      expect(UpdateInfo.fromJson({'versionCode': 2, 'versionName': '1.0.0', 'apkUrl': ''}), isNull);
    });

    test('uses default changelog when omitted', () {
      final info = UpdateInfo.fromJson({
        'versionCode': 4,
        'versionName': '1.2.1',
        'apkUrl': 'https://github.com/plastikjava/joshbox/releases/latest/download/joshbox.apk',
      });
      expect(info, isNotNull);
      expect(info!.changelog.isNotEmpty, isTrue);
    });
  });
}

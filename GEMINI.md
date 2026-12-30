# Projekt-Regeln & OTA-Workflow (Joshbox)

## Projektziel
- **Joshbox** ist eine werbefreie Offline-Spiele-Sammlung für Android-Tablets & Smartphones (Flutter, Querformat).
- Enthaltene Spiele: **Candy Pop**, **Neon Breaker**, **Meowdoku**, **Block Blast**, **Dino Dash**, **Monster Blast**, **Ballon Bande**, **Zottel Insel**.

## 1. Stille Hintergrund-Updates (Standard — Shorebird Code Push)
- Für alle Änderungen an **Dart-Code, Grafik, Leveln, Logik oder neuen Dart-Spielen**:
  ```powershell
  powershell -ExecutionPolicy Bypass -File tool/push_patch.ps1 -Message "Kurze Beschreibung auf Deutsch"
  ```
- Die App lädt den Patch auf Pixel & Honor Tablet **vollkommen still im Hintergrund** (kein Play Protect, kein Bestätigen!) und zeigt danach automatisch den Dialog **„Update bereit! → Jetzt neu starten“**.

## 2. Voll-Release (nur bei neuen nativen Android-Plugins oder neuen Binär-Assets)
- Wenn sich `android/`, native Plugins oder `assets/` ändern, einmalig eine neue Shorebird-Basis-APK bauen und über GitHub Releases verteilen:
  1. Version in `pubspec.yaml` erhöhen
  2. `C:\Users\plast\.shorebird\bin\shorebird.bat release android --artifact apk --flutter-version=3.38.5 --no-confirm`
  3. `app-release.apk` als `joshbox.apk` + passendes `version.json` auf `plastikjava/joshbox` GitHub Releases hochladen (`gh release create ... --latest`). *(Alternativ `tool/publish_release.ps1`, das ebenfalls Shorebird nutzt.)*
- Vor jedem Release/Patch müssen `flutter analyze` und `flutter test` fehlerfrei durchlaufen.

## Sicherheit
- **NIEMALS** `android/key.properties`, `android/*.jks` oder `android/*.keystore` committen oder hochladen!
- `shorebird.yaml` enthält nur die öffentliche `app_id` und darf ins Repo.

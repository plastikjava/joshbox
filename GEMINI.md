# Projekt-Regeln & OTA-Workflow (Joshbox)

## Projektziel
- **Joshbox** ist eine werbefreie Offline-Spiele-Sammlung für Android-Tablets & Smartphones (Flutter, Querformat).
- Enthaltene Spiele: **Candy Pop**, **Neon Breaker**, **Meowdoku**.

## OTA-Updates (GitHub Releases)
- Das Projekt ist mit dem **öffentlichen** GitHub-Repository `plastikjava/joshbox` verknüpft.
- Der In-App-Updater prüft beim Start (und manuell im Elternbereich) `https://github.com/plastikjava/joshbox/releases/latest/download/version.json`.
- Zum Veröffentlichen neuer Updates immer verwenden:
  ```powershell
  powershell -ExecutionPolicy Bypass -File tool/publish_release.ps1 -Changelog "Kurze Beschreibung auf Deutsch"
  ```
  *(Optional `-BumpMinor` für größere Features oder `-NoBump`, falls `pubspec.yaml` bereits erhöht wurde.)*
- Vor jedem Release müssen `flutter analyze` und `flutter test` fehlerfrei durchlaufen (macht das Skript automatisch).

## Sicherheit
- **NIEMALS** `android/key.properties`, `android/*.jks` oder `android/*.keystore` committen oder hochladen! Diese Dateien bleiben ausschließlich lokal und gesichert.
- Signatur-Keystore immer beibehalten, damit OTA-Updates einfach drüberinstalliert werden können und Joshs Spielstände erhalten bleiben.

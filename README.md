# HOT POTATO - phase 1

Phase 1 of the build plan: UI flow + host-authoritative game engine, playable
on ONE phone in Practice mode. Bluetooth (phase 2) plugs into
`GameEngine.transfer()`.

## Get an APK with no local setup (free)
1. Create an empty GitHub repo, then in this folder:
   git init && git add . && git commit -m "Phase 1"
   git branch -M main
   git remote add origin https://github.com/<you>/hot_potato.git
   git push -u origin main
2. Repo -> Actions -> "Build APK" -> open the run -> Artifacts -> hot-potato-apk.
3. To publish a download link for friends: git tag v0.1.0 && git push --tags
   (the APK appears under Releases).
4. On the phone: open the APK, allow "install unknown apps" when asked.

## Or build locally
flutter create . --project-name hot_potato --org com.hotpotato --platforms=android
(then delete test/widget_test.dart)
flutter pub get && flutter test && flutter run

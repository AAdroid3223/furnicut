#!/usr/bin/env bash
set -e
if [ ! -d android ]; then
  # applicationId menjadi com.furnicut.app
  flutter create . --platforms=android --org com.furnicut --project-name app
  rm -f test/widget_test.dart
  sed -i.bak 's/android:label="app"/android:label="FurniCut"/' android/app/src/main/AndroidManifest.xml
fi
flutter pub get
flutter test
flutter build apk --release --split-per-abi
flutter build apk --release
flutter build appbundle --release
mkdir -p dist
cp build/app/outputs/flutter-apk/*.apk build/app/outputs/bundle/release/*.aab dist/

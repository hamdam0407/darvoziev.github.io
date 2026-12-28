#!/bin/bash
# Сборка APK: tools/build_apk.sh  — нужны Godot 4.6.2 с шаблонами, Android SDK (apksigner), ключ подписи.
# KEYSTORE, KEY_ALIAS, KEY_PASS задаются переменными окружения; сам ключ в репозиторий не кладётся.
set -e; cd "$(dirname "$0")/../game"; export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KEYSTORE GODOT_ANDROID_KEYSTORE_RELEASE_USER=$KEY_ALIAS GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KEY_PASS
T=$(mktemp -d); godot --headless --export-release Android "$T/a.apk" 2>&1 | grep -E "SCRIPT|Parse|ERROR|Signed" | grep -v "eak\|in use" || true
python3 ../tools/apk_pack.py "$T/a.apk" "$T/b.apk"; mkdir -p ../release
apksigner sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass "pass:$KEY_PASS" --key-pass "pass:$KEY_PASS" --out ../release/iney-i-pepel.apk "$T/b.apk"
rm -rf "$T" ../release/*.idsig; ls -la ../release

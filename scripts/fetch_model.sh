#!/usr/bin/env bash
# Скачивает бесплатную модель распознавания речи Vosk (Apache 2.0, ~40 МБ) в ресурсы приложения. Нужна один раз перед сборкой.
set -euo pipefail
dest="$(cd "$(dirname "$0")/.." && pwd)/android/app/src/main/assets/model-en"
[ -f "$dest/am/final.mdl" ] && { echo "Модель уже на месте"; exit 0; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
curl -fL -o "$tmp/m.zip" https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip
unzip -q "$tmp/m.zip" -d "$tmp"; mkdir -p "$dest"; cp -r "$tmp"/vosk-model-small-en-us-0.15/. "$dest/"; echo "Готово: $dest"

# Сборка приложения

**Нужно:** JDK 17 или 21, Android SDK (platform 36, build-tools 36.0.0). Проще всего поставить бесплатную [Android Studio](https://developer.android.com/studio) и открыть папку `android`.

```
./scripts/fetch_model.sh          # один раз: модель распознавания речи Vosk, 40 МБ
cd android
./gradlew :app:assembleRelease    # Windows: gradlew.bat
```

APK появится в `android/app/build/outputs/apk/release/app-release.apk`. Путь к SDK задаётся в `android/local.properties` (`sdk.dir=…`) или в `ANDROID_HOME`.

## Подпись

Готовый `release/AI-English-Master.apk` подписан ключом владельца. Без ключа ваша сборка подписывается отладочным ключом: его можно установить, но обновить приложение, подписанное другим ключом, он не сможет. Чтобы подписывать своим ключом, положите в `android/` файлы `release.jks` и `keystore.properties`:

```
storeFile=release.jks
storePassword=…
keyAlias=englishmaster
keyPassword=…
```

Оба файла исключены из git. Храните их копию: без этого ключа нельзя выпустить обновление поверх установленной версии.

## Тесты

```
cd android && ./gradlew :core:test :app:testDebugUnitTest
cd backend && pip install pytest && python -m pytest tests
```

`AppFlowTest` проходит приложение как ученик, снимки экранов сохраняются в `android/app/build/screens`.

## Изменение курса

Исходники лежат в `content/src/*.txt`, формат понятен по самим файлам. `content/build_content.py` проверяет их и создаёт JSON и словарь, `content/build_audio.py` озвучивает новые фразы. Готовые файлы уже в репозитории, поэтому для обычной сборки эти шаги не нужны.

| Папка | Что внутри |
|---|---|
| `android/core` | Логика без Android: диагностика, план, повторение, проверка текста и речи |
| `android/app` | Интерфейс Compose, база Room, звук, связь с сервером |
| `backend` | Сервер FastAPI: Ollama, Whisper, Piper |
| `content` | Исходники курса и сборщики |

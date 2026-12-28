# Как менять игру

## Открыть
Скачайте Godot **4.6.2** (обычную версию, не .NET), «Импорт» → `game/project.godot`. F5 — запуск. На компьютере: WASD, мышь, J — удар, K — уклонение, L — свет, E — действие, Esc — пауза.

## Сюжет и диалоги — обычный текст
`game/data/story/ch1.txt … ch5.txt`, побочные разговоры — `side.txt`.

```
== имя_сцены
@place rita rita_bus           поставить героя на метку
@cam wide bus 9 4.5 215 0.25   общий план: метка, дистанция, высота, угол, наезд
rita (smile): Реплика.         в скобках — эмоция
think: Мысль Веры.
note: Слова рассказчика.
* Вариант ответа. {rel rita 2; set flag} -> метка
:метка
@if flag -> другая_метка
@goto метка
```

| Команда | Действие |
|---|---|
| `@rel кто число` | изменить отношения |
| `@set / @unset флаг` | запомнить выбор |
| `@give / @take предмет [n]`, `@xp n`, `@heal` | предметы, опыт, лечение |
| `@quest start/done id` | побочные задания |
| `@fight враг враг at метка [ally герой]` | бой |
| `@cam auto/close/two/over/wide` | камера |
| `@anim`, `@move`, `@face`, `@hide`, `@fade`, `@wait`, `@music`, `@sfx`, `@shake`, `@title`, `@card` | постановка |

Герои, предметы, навыки, этапы, расписание жителей, связи локаций — `game/scripts/data/story_data.gd`.

## Озвучка
Файл реплики называется по хэшу текста, поэтому изменённая строка станет немой, пока её не озвучить заново:
```
pip install sherpa-onnx numpy scipy soundfile
python3 tools/audio/voices.py <папка модели sherpa-onnx-supertonic-3-tts>
```
Создаются только недостающие файлы. Голоса, темп и высота — таблица `CAST` в этом же файле.

## Музыка, звуки, мир, персонажи
- `python3 tools/audio/music.py [трек]`, `python3 tools/audio/sfx.py` — партитуры и звуки записаны кодом.
- Локации собирает `game/dev/bake_world.gd` (сцена `dev/bake_world.tscn`, нужен экран: без видеовывода растительность не сохраняется). Мелочи можно править прямо в редакторе в `game/scenes/locations/*.tscn`, но новая сборка их перезапишет.
- Внешность — `tools/characters/cast.py`, затем `build.py <имя>` (нужны данные MakeHuman) и `godot --headless --path game -s dev/bake_characters.gd`.

## Хранители Разлома: числа и задания
Всё лежит в `game/scripts/rift/rift_data.gd`: здоровье и урон героев (`HEROES`), способности (`SKILLS`), враги (`FOES`), боссы (`BOSS`), задания (`MISS`), предметы (`GEAR`), награды (`STREAK`, `DAILY`, `ACH`). Общая сложность — множители в `foe.gd`, функция `_ready`. Диалоги — `game/data/story/rift.txt`; изменённую реплику нужно озвучить заново. Музыка и звуки: `tools/audio/music_rift.py`, `tools/audio/sfx_rift.py`.

## Собрать APK
```
KEYSTORE=путь/iney.keystore KEY_ALIAS=iney KEY_PASS=пароль tools/build_apk.sh
```
Нужны Godot 4.6.2 с шаблонами экспорта, Python 3 и Android SDK. Чтобы обновление встало поверх старой версии, подписывайте **тем же ключом** и увеличивайте `version/code` в `game/export_presets.cfg`.

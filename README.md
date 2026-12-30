# MK11 Guide

iOS-приложение (SwiftUI) с подсказками по Mortal Kombat 11: выбери бойца и получи
его фаталити (второе + stage) и комбо от лёгких к сложным.

Что внутри:

- список бойцов с поиском;
- карточка бойца: фаталити (название, дистанция, ввод), комбо с фильтром
  «Лёгкие / Средние / Сложные» и копированием ввода в буфер обмена;
- встроенная база: 37 бойцов, 80 фаталити, 450 комбо (`MortalKombat11Guide/Resources/characters.json`).

## Данные

- Источник: [EventHubs — Mortal Kombat 11 Ultimate moves database](https://www.eventhubs.com/moves/mk11/).
- Скрипт пересборки: `node scripts/build-data.js` (использует кэш в `tools/data/`).

## Сборка

Требуется macOS с Xcode и [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open MortalKombat11Guide.xcodeproj
```

## GitHub Actions

Workflow `.github/workflows/ios.yml` собирает неподписанный IPA и кладёт его в
артефакты запуска (Actions → Build iOS IPA → artifact
`MortalKombat11Guide-unsigned-ipa`).

Для установки на устройство нужна подпись (Apple Developer Account):
подпишите IPA через AltStore / Sideloadly / Xcode.

# ClaudeBar

Нативное macOS-приложение, показывающее текущий Claude Usage в строке меню.

```
Claude 37%
```

## Как это работает

ClaudeBar не требует авторизации. Он читает существующую OAuth-сессию
**Claude Code** из macOS Keychain (элемент `Claude Code-credentials`, fallback —
`~/.claude/.credentials.json`) и запрашивает внутренний эндпоинт
`https://api.anthropic.com/api/oauth/usage`, который отдаёт:

- сессионный лимит (5-часовое окно) и время его сброса — основной показатель;
- недельный лимит (общий и по моделям);
- extra usage (потраченные кредиты сверх лимита).

Если сессию прочитать не удалось, в меню показывается
`Unable to read Claude session`. Если токен истёк — достаточно один раз
запустить Claude Code: он сам обновит токен в Keychain.

## Сборка и запуск

```sh
make app      # собрать dist/ClaudeBar.app
make run      # собрать и запустить
make install  # установить в /Applications и запустить
```

Уведомления и «Launch at Login» работают только при запуске в виде
`.app`-бандла (не через `swift run`).

## Возможности

- Индикатор в строке меню: `Claude 24%` / `24%` / `● 24%` (стиль — в настройках)
- Цвет индикатора по порогам: <50% стандартный, 50–80% жёлтый, 80–95% оранжевый, >95% красный
- Выпадающая панель: прогресс-бар, текущий usage, остаток, время до сброса, недельный лимит, extra usage
- Локальная история за 7 дней + мини-график (24 ч / 7 дней)
- Автообновление каждые 30 с / 1 мин / 5 мин + ручной Refresh + обновление при открытии меню
- Уведомления при 80%, 95% и после сброса лимита
- Запуск вместе с macOS (SMAppService)

## Архитектура

```
ClaudeBar
 ├── ClaudeBarApp          — MenuBarExtra (.window) + Settings scene
 ├── Views/
 │    ├── StatusLabel      — лейбл строки меню (рендер в NSImage ради цвета)
 │    ├── MenuContentView  — выпадающая панель
 │    ├── HistoryChartView — график (Swift Charts)
 │    └── SettingsView     — окно настроек
 └── Services/
      ├── ClaudeSessionReader — Keychain + usage API
      ├── UsageService        — состояние, поллинг
      ├── SettingsStore       — настройки (UserDefaults, Observation)
      ├── HistoryStore        — история (JSON в Application Support)
      └── NotificationService — UNUserNotificationCenter
```

Требования: macOS 15+, Swift 6, без внешних зависимостей.

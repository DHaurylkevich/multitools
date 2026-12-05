# Multitools

Утилита в меню-баре macOS для быстрых действий: радиальное меню с переводом текста,
переводом текста со скриншота, Ask AI и проверкой грамматики.

## Требования

- macOS 15.6+
- Xcode со Swift 5
- Ollama на `http://127.0.0.1:11434` для локального AI-провайдера
  (модель по умолчанию — `gemma4:e2b-it-qat`)
- Разрешение Screen Recording для перевода текста со скриншота

## Структура

```
multitools/
├── App/
│   ├── MultitoolsApp.swift      точка входа и сборка графа объектов
│   └── MenuActionRouter.swift   маршрутизация AppAction → экран инструмента
├── Core/
│   ├── Domain/                  модели и протоколы
│   │   ├── AppAction.swift      действия, группы, заголовки и иконки
│   │   ├── AIProviding.swift    протокол AI-провайдера
│   │   ├── TextRecognizing.swift
│   │   ├── TranslationLanguage.swift
│   │   └── Errors/
│   ├── Navigation/
│   │   ├── ToolWindow.swift     описание окна инструмента
│   │   ├── WindowCoordinator.swift
│   │   ├── AlertPresenter.swift
│   │   └── RadialMenu/          радиальное меню и его настройки
│   ├── Services/
│   │   ├── AI/                  AIService, AISettings, AIProviderFactory, Ollama
│   │   ├── ScreenCapture/       захват области и OCR
│   │   └── System/              буфер обмена, хоткей, разрешение экрана
│   └── UI/
│       ├── Components/          переиспользуемые SwiftUI-компоненты
│       └── Tokens/              размеры, отступы, анимации
└── Tools/                       экраны инструментов и настроек
    ├── AskAI/
    ├── GrammarCheck/
    ├── Translate/
    └── Settings/
```

## Правила зависимостей

Направление — `Core/Domain` ← `Core` ← `Tools` ← `App`:

- `Core/Domain` не импортирует SwiftUI и AppKit. Там только модели, протоколы и ошибки.
  Всё, что про внешний вид пункта меню (заголовок, иконка, группа), живёт в `AppAction`.
- `Core/Services` содержит работу с внешними системами: AI-провайдеры, захват экрана,
  OCR, хоткей. Внешние системы скрыты за протоколами `AIProviding` и `TextRecognizing`.
- Экраны в `Tools/` не создают сервисы сами: зависимости приходят в `init` через
  замыкания или протоколы. Default-параметры в `init` нужны только для SwiftUI-превью.
- Граф объектов собирается только в `App/MultitoolsApp.init()`. Второй экземпляр
  сервиса, созданный по месту, — ошибка структуры.
- Код, нужный двум экранам, опускается в `Core`, а не копируется.
- `App/MenuActionRouter` — единственное место, где `AppAction` превращается в экран.

## AI-провайдеры

- `AIProviderKind` — `.ollama` (локальный сервер) и `.api` (удалённый провайдер).
- Выбранный провайдер хранится в `AISettings.selectedProvider`
  (ключ `ai.selectedProvider` в `UserDefaults`) и выбирается в
  **Settings → AI & Ollama → Provider**.
- `AIProviderFactory` — единственное место, где `AIProviderKind` превращается
  в конкретную реализацию `AIProviding`.
- `SwitchingAIProvider` заново запрашивает провайдера из фабрики на каждый стрим,
  прогрев и выгрузку. Поэтому переключение в настройках сразу действует на уже
  открытые окна инструментов.
- Секции Ollama (адрес сервера, модели, память и lifecycle) показываются в настройках
  только при выбранном `.ollama`.
- Сейчас кейс `.api` в `AIProviderFactory` возвращает `OllamaProvider` как заглушку.
  Чтобы подключить реальный API, реализуйте `AIProviding` и верните его из этого кейса —
  UI и переключение менять не нужно.

## Как добавить инструмент

1. Добавьте кейс в `Core/Domain/AppAction.swift` и заполните `windowTitle`,
   `menuTitle`, `icon` и `group`.
2. Радиальное меню подхватит действие из `AppAction.allCases` автоматически:
   порядок и видимость настраиваются в **Settings → Radial Menu**.
3. Если нужно новое действие ИИ — добавьте метод в `AIService` с системным промптом.
4. Добавьте ветку в `App/MenuActionRouter.open(_:)`, которая откроет экран через
   `WindowCoordinator.present(_:content:)`.
5. Экран положите в `Tools/<Название>/` и передайте ему зависимости извне —
   замыкания или протоколы, без создания сервисов внутри.
6. Соберите проект.

## Проект

Файлы лежат в `PBXFileSystemSynchronizedRootGroup`: новые файлы внутри `multitools/`
попадают в таргет сами, править `project.pbxproj` не нужно. Единственное исключение —
`Info.plist`, он подключён через `INFOPLIST_FILE` и исключён из Copy Bundle Resources.

Сборка без подписи:

```sh
xcodebuild -project multitools.xcodeproj -scheme multitools \
  -configuration Debug -destination 'platform=macOS' \
  build CODE_SIGNING_ALLOWED=NO
```

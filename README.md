# AniInk

A cross-platform manga reader application built with Flutter, featuring a modern glassmorphism UI design and support for multiple manga sources.

## Features

- **Multi-Platform Support**: Android, iOS, macOS, Windows, and Web
- **Multiple Manga Sources**: Built-in adapters for various manga platforms
- **Modern UI**: Glassmorphism design with adaptive layouts for desktop and mobile
- **Bookshelf**: Save and manage your favorite manga
- **Reading History**: Track your reading progress
- **Search**: Search manga across different sources
- **Image Caching**: Offline reading support with cached images

## Supported Sources

| Source | Language | Latest Updates |
|--------|----------|----------------|
| Baozi (包子漫画) | Chinese | ✓ |
| EightComic (8漫画) | Chinese | ✓ |
| Manhuagui (漫画柜) | Chinese | ✓ |
| Godamh | Chinese | ✓ |
| MangaDex | Multi-language | ✓ |

## Tech Stack

- **Framework**: Flutter 3.x
- **State Management**: Riverpod
- **Routing**: GoRouter
- **HTTP Client**: Dio
- **Local Storage**: Hive
- **Image Caching**: cached_network_image

## Project Structure

```
lib/
├── adapters/           # Manga source adapters
│   ├── base_adapter.dart
│   ├── adapter_registry.dart
│   ├── baozi/
│   ├── eight_comic/
│   ├── godamh/
│   ├── mangadex/
│   └── manhuagui/
├── core/
│   ├── network/        # HTTP client configuration
│   ├── storage/        # Local storage utilities
│   └── theme/          # App theme and glass widgets
├── models/             # Data models
├── pages/              # UI pages
│   ├── bookshelf/
│   ├── detail/
│   ├── history/
│   ├── home/
│   ├── reader/
│   ├── search/
│   ├── settings/
│   └── shell/
├── providers/          # Riverpod providers
├── router/             # App routing configuration
├── app.dart
└── main.dart
```

## Getting Started

### Prerequisites

- Flutter SDK >= 3.4.1
- Dart SDK >= 3.4.1

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/aniink.git
   cd aniink
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

### Build

- **Android**:
  ```bash
  flutter build apk
  ```

- **iOS**:
  ```bash
  flutter build ios
  ```

- **macOS**:
  ```bash
  flutter build macos
  ```

- **Windows**:
  ```bash
  flutter build windows
  ```

- **Web**:
  ```bash
  flutter build web
  ```

## Architecture

The app follows a clean architecture pattern with:

- **Adapters**: Abstract interface for manga sources, allowing easy addition of new sources
- **Models**: Immutable data classes for manga, chapters, and user data
- **Providers**: Riverpod-based state management for reactive UI updates
- **Pages**: Feature-based UI components with responsive layouts

## License

This project is for educational purposes only. Please respect the terms of service of the manga sources when using this application.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Disclaimer

This application is for personal and educational use only. The developers are not responsible for any misuse of this application. All manga content belongs to their respective sources and creators.

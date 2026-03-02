# AniInk

一款基于 Flutter 构建的跨平台漫画阅读应用，采用现代玻璃拟态 UI 设计，支持多个漫画源。

## 功能特性

- **多平台支持**: Android、iOS、macOS、Windows 和 Web
- **多漫画源支持**: 内置多个漫画平台适配器
- **现代 UI**: 玻璃拟态设计，桌面端和移动端自适应布局
- **书架功能**: 收藏和管理您喜爱的漫画
- **阅读历史**: 记录阅读进度
- **搜索功能**: 跨不同漫画源搜索漫画
- **图片缓存**: 支持离线阅读

## 支持的漫画源

| 漫画源 | 语言 | 最新更新 |
|--------|------|----------|
| 包子漫画 | 中文 | ✓ |
| 8漫画 | 中文 | ✓ |
| 漫画柜 | 中文 | ✓ |
| Godamh | 中文 | ✓ |
| MangaDex | 多语言 | ✓ |

## 技术栈

- **框架**: Flutter 3.x
- **状态管理**: Riverpod
- **路由**: GoRouter
- **网络请求**: Dio
- **本地存储**: Hive
- **图片缓存**: cached_network_image

## 项目结构

```
lib/
├── adapters/           # 漫画源适配器
│   ├── base_adapter.dart
│   ├── adapter_registry.dart
│   ├── baozi/
│   ├── eight_comic/
│   ├── godamh/
│   ├── mangadex/
│   └── manhuagui/
├── core/
│   ├── network/        # HTTP 客户端配置
│   ├── storage/        # 本地存储工具
│   └── theme/          # 应用主题和玻璃组件
├── models/             # 数据模型
├── pages/              # UI 页面
│   ├── bookshelf/      # 书架
│   ├── detail/         # 漫画详情
│   ├── history/        # 阅读历史
│   ├── home/           # 首页/发现
│   ├── reader/         # 阅读器
│   ├── search/         # 搜索
│   ├── settings/       # 设置
│   └── shell/          # 应用外壳
├── providers/          # Riverpod providers
├── router/             # 应用路由配置
├── app.dart
└── main.dart
```

## 快速开始

### 环境要求

- Flutter SDK >= 3.4.1
- Dart SDK >= 3.4.1

### 安装步骤

1. 克隆仓库:
   ```bash
   git clone https://github.com/yourusername/aniink.git
   cd aniink
   ```

2. 安装依赖:
   ```bash
   flutter pub get
   ```

3. 运行应用:
   ```bash
   flutter run
   ```

### 构建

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

## 架构设计

应用遵循清晰的架构模式:

- **适配器 (Adapters)**: 漫画源的抽象接口，便于添加新的漫画源
- **模型 (Models)**: 用于漫画、章节和用户数据的不可变数据类
- **Providers**: 基于 Riverpod 的状态管理，实现响应式 UI 更新
- **页面 (Pages)**: 基于功能的 UI 组件，支持响应式布局

## 许可证

本项目仅供学习交流使用。使用本应用时请遵守各漫画源的服务条款。

## 贡献

欢迎贡献代码！请随时提交 Pull Request。

## 免责声明

本应用程序仅供个人学习和研究使用。开发者不对本应用的任何滥用行为负责。所有漫画内容版权归其各自的来源和创作者所有。

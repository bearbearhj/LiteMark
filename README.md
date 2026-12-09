# LiteMark

<p align="center">
  <strong>轻量级 macOS 原生 Markdown 与多格式纯文本编辑器</strong><br>
  <em>A lightweight, native macOS Markdown & plain-text editor inspired by CotEditor.</em>
</p>

---

## 中文介绍

**LiteMark** 是一款专为 macOS 打造、使用 **Swift 6 + SwiftUI + AppKit + WebKit** 构建的轻量化原生文本与 Markdown 编辑器（应用体积仅约 2 MB，冷启动毫秒级）。它借鉴了 CotEditor 的极简半透明毛玻璃美学与单文档多窗口交互，同时原生内置了 Markdown 实时预览、Quick Look 空格键系统预览以及多格式文档导出能力。

### 核心特性
- **CotEditor 风格暗色毛玻璃界面**：默认暗色外观，底层采用 `NSVisualEffectView` 毛玻璃材质，支持 **10% ~ 100%** 窗口背景浓度调节与暗色/浅色模式一键切换。
- **单文档多窗口形态**：支持任意缩放、系统原生窗口标签合并（Window Tabbing）、拖拽文件直接打开与未保存变更提醒。
- **完善的 Markdown 支持**：
  - 实时语法着色、列表回车自动续写（`- ` / `1. ` / `- [ ] `）、括号与引号自动配对、行号边栏与 `⌘F` 原生查找替换。
  - 可切换 **仅编辑 (`⌘1`) / 分栏预览 (`⌘2`) / 仅预览 (`⌘3`)**，离线内置 GFM 渲染引擎（支持表格、任务列表、围栏代码块、引用、转义字符与本地相对路径图片）。
- **多格式纯文本与富文本兼容**：
  - 自动识别 `.md`、`.txt`、`.ini` / `.conf` / `.toml` / `.env`、`.html` / `.svg`、`.json`、`.yaml`、`.xml`、`.sh` 等格式并应用对应语法着色；支持 UTF-8 / UTF-8 BOM / UTF-16 / GB18030 自动识别。
  - 支持读取与还原预览 `.rtf` / `.rtfd` 富文本样式。
- **多格式另存为与矢量导出（`⌘⇧S`）**：
  - 支持直接另存为 `.md`、`.txt`、`.ini`、`.json`、`.yaml`、独立排版 `.html`、`.rtf`，以及 **异步矢量多页 A4 `.pdf`**。
- **macOS 系统空格键预览（Quick Look）与默认关联**：
  - 内嵌沙盒化 `LiteMarkQuickLook.appex` 系统扩展，支持在 Finder 中选中 `.md`、`.ini`、`.txt`、`.yaml` 等文件按空格键直接预览；支持在设置面板一键将默认格式关联至 LiteMark。

### 构建与安装
环境要求：macOS 14.0+（Apple Silicon），安装 Apple Command Line Tools（Swift 6.0+）即可，无需完整 Xcode。

```bash
git clone https://github.com/bearbearhj/LiteMark.git
cd LiteMark
chmod +x build_app.sh
./build_app.sh
```
编译脚本会自动构建主程序与 Quick Look 扩展，并将 `LiteMark.app` 安装至 `/Applications/LiteMark.app` 同时刷新系统扩展注册。

### 致谢与自由软件协议
- **致谢**：本项目在界面美学、半透明毛玻璃质感以及单文档多窗口交互设计上深受开源纯文本编辑器 **[CotEditor](https://coteditor.com/)** 的启发，谨向 CotEditor 项目及其所有开发者与贡献者致以诚挚感谢！
- **版权协议**：LiteMark 是自由软件，基于 [MIT License](LICENSE) 开源发布，你可以自由使用、修改和分发本软件。

---

## English Introduction

**LiteMark** is a lightweight, native macOS Markdown and plain-text editor built with **Swift 6, SwiftUI, AppKit, and WebKit** (~2 MB app bundle, instant launch). Inspired by CotEditor's clean translucent vibrancy UI and single-document multi-window workflow, LiteMark adds live GFM Markdown preview, a native macOS Quick Look extension, and multi-format export out of the box.

### Key Features
- **Translucent Dark Vibrancy UI**: Dark mode by default using `NSVisualEffectView` with adjustable background opacity (**10% – 100%**) and instant dark/light theme toggling (`⌘⇧D`).
- **Clean Multi-Window Workflow**: Resizable windows, native macOS window tabbing, drag-and-drop file opening, and unsaved changes protection.
- **Full Markdown Editing & Live Preview**:
  - Real-time syntax highlighting, smart list continuation (`- `, `1. `, `- [ ] `), auto-pairing, line numbers, and native find bar (`⌘F`).
  - Switch between **Editor Only (`⌘1`)**, **Split Preview (`⌘2`)**, and **Preview Only (`⌘3`)** powered by an offline GFM renderer (tables, task lists, fenced code blocks, escapes, and local relative images).
- **Multi-Format Text & Rich Text Support**:
  - Syntax highlighting for `.md`, `.txt`, `.ini`/`.conf`/`.toml`/`.env`, `.html`/`.svg`, `.json`, `.yaml`, `.xml`, and scripts, with automatic encoding detection (UTF-8, UTF-8 BOM, UTF-16, GB18030).
  - Native `.rtf` / `.rtfd` parsing and styled preview.
- **Multi-Format Save As & Vector PDF Export (`⌘⇧S`)**:
  - Save or export directly to `.md`, `.txt`, `.ini`, `.json`, `.yaml`, standalone `.html`, `.rtf`, and **multi-page vector A4 `.pdf`**.
- **Native Quick Look Extension & Default App Association**:
  - Includes a sandboxed `LiteMarkQuickLook.appex` extension for instant Spacebar previews in Finder, plus one-click default file association in Settings.

### Build & Install
Requires macOS 14.0+ (Apple Silicon) and Apple Command Line Tools (Swift 6.0+), no full Xcode required.

```bash
git clone https://github.com/bearbearhj/LiteMark.git
cd LiteMark
chmod +x build_app.sh
./build_app.sh
```
This builds both `LiteMark.app` and `LiteMarkQuickLook.appex`, installs to `/Applications/LiteMark.app`, and registers the Quick Look extension automatically.

### Acknowledgments & License
- **Acknowledgments**: LiteMark is deeply inspired by **[CotEditor](https://coteditor.com/)**, especially its clean translucent vibrancy aesthetic and single-document multi-window workflow. Sincere thanks to the CotEditor project, its creators, and all contributors.
- **License**: LiteMark is free software released under the [MIT License](LICENSE). You are free to use, modify, and distribute this software.

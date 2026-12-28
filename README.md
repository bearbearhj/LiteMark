# LiteMark

<p align="center">
  <strong>轻量级 macOS 原生 Markdown 与多格式纯文本编辑器</strong><br>
  <em>A lightweight, native macOS Markdown & plain-text editor with a translucent vibrancy UI.</em>
</p>

<table align="center">
  <tr>
    <td align="center"><img src="docs/screenshots/preview.jpg" width="300" alt="Preview Mode"/><br><sub>仅预览模式 / Preview Only</sub></td>
    <td align="center"><img src="docs/screenshots/split.jpg" width="300" alt="Split Mode"/><br><sub>分栏编辑与预览 / Split View</sub></td>
    <td align="center"><img src="docs/screenshots/settings.jpg" width="135" alt="Settings Window"/><br><sub>独立设置窗口 / Settings</sub></td>
  </tr>
</table>

---

## 中文介绍

> 受到多款开源软件和文本代码编辑器的启发，做成了缩水版。此软件仅满足了自己的一些小要求，欢迎其他开发者 fork 本项目。

**LiteMark** 是一款专为 macOS 打造、使用 **Swift 6 + SwiftUI + AppKit + WebKit** 构建的轻量化原生文本与 Markdown 编辑器（应用体积约 2 MB，冷启动毫秒级）。它采用极简半透明毛玻璃界面与单文档多窗口交互，同时原生内置了 Markdown 实时预览、Quick Look 空格键系统预览以及多格式文档导出能力。

### 核心特性
- **暗色半透明毛玻璃界面**：默认暗色外观，底层采用 `NSVisualEffectView` 毛玻璃材质，支持 **10% ~ 100%** 窗口背景浓度调节与暗色/浅色模式一键切换。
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
- **致谢**：感谢开源社区众多优秀文本与代码编辑器项目提供的灵感与思路。
- **版权协议**：LiteMark 是自由软件，基于 [MIT License](LICENSE) 开源发布，你可以自由使用、修改和分发本软件。

---

## English Introduction

> Inspired by several open-source projects and text/code editors, this is a stripped-down, lightweight build created simply to meet a few personal needs. Other developers are welcome to fork this project.

**LiteMark** is a lightweight, native macOS Markdown and plain-text editor built with **Swift 6, SwiftUI, AppKit, and WebKit** (~2 MB app bundle, instant launch). It features a clean translucent vibrancy UI and a single-document multi-window workflow, with live GFM Markdown preview, a native macOS Quick Look extension, and multi-format export out of the box.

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
- **Acknowledgments**: Thanks to the open-source community and the many great text and code editors that inspired this project.
- **License**: LiteMark is free software released under the [MIT License](LICENSE). You are free to use, modify, and distribute this software.

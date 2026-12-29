# KUNO

KUNO 是一款基于酷狗概念版接口的第三方音乐播放器，界面以 Material 3 为主，支持 Android、Android TV 和 Windows。

> KUNO 不是酷狗音乐或酷狗概念版的官方客户端，与酷狗及其母公司不存在官方授权、认可或赞助关系。

## 项目来源

KUNO 不是从零原创项目，而是基于开源项目 **MD3Music** 复刻并二次开发修改的版本：

- **上游项目**：MD3Music
- **上游原作者 / 维护者**：`zzyoxml`
- **上游仓库**：https://github.com/zzyoxml/md3Music
- **当前项目（KUNO）仓库**：https://github.com/crazy-fri-1/KUNO

本仓库由既有 MD3Music 工程代码初始化并持续修改，重点维护酷狗概念版接口适配、内置 Rust 本地 API 服务和多端播放体验。初始化时未携带上游完整 Git 提交历史，因此不标注未经核实的上游 commit 编号。上游及第三方代码的原始版权与开源许可声明继续保留。

## 主要功能

- 音乐搜索、排行榜、新歌、歌单、歌手、专辑、评论与 MV
- 酷狗扫码、手机号、微信、QQ 登录与多账号管理
- 概念版签到、会员与免费听相关能力（可用性以酷狗接口和账号权益的实际返回为准）
- 多种音质选择与自动降级、播放队列、收藏、歌词（含逐字/翻译/罗马音）、歌词与年度回顾分享卡片
- 本地音乐扫描与管理、自定义主题、背景、毛玻璃和歌词样式
- Android 桌面歌词、悬浮识曲、桌面小组件、车机与投屏适配、Android TV 模式
- Windows 桌面歌词、托盘、系统媒体控制（SMTC）与便携版自动更新
- 可选的本地 MCP 服务，供外部 AI 客户端控制播放器（默认需自行开启并配置）

## 技术架构

- **客户端**：Flutter / Dart，状态管理使用 Provider，播放基于本地 `third_party/just_audio` fork。
- **API 服务**：内置 Rust `cdylib`（产物名为 `kugou_server`），通过 FFI 在 App 进程内启动 `127.0.0.1` 随机端口 HTTP 服务；Dart 客户端请求本地服务，由 Rust 负责概念版参数、签名与上游接口转发。
- **播放地址**：Rust 侧不中转音频流量，播放器获取地址后直连上游 CDN 播放。
- **平台原生层**：Android 使用 Kotlin/Java，Windows 使用 C++ Runner。

主要目录：

- `lib/`：Flutter 页面、状态管理、API 客户端与平台服务
- `android/`：Android 清单、Kotlin 原生桥接与预编译的 `libkugou_server.so`
- `windows/`：Windows Runner、原生窗口/托盘/桌面歌词与 CMake 配置
- `kugou_api_server/rust/`：Rust 本地 API 服务源码与原生构建脚本
- `scripts/`、`.github/workflows/`：本地构建脚本与 GitHub Actions 工作流

## 从源码构建

### 环境准备

- Flutter（满足 `pubspec.yaml` 的 Dart SDK `^3.12.0` 要求，建议与项目当前依赖版本一致）及对应平台工具链
- Rust stable（安装 Windows MSVC 目标；Android 交叉编译还需 `android-ndk` target 与 Android NDK）
- Android 构建：JDK 17、Android SDK、项目要求的 NDK 版本
- Windows 构建：Visual Studio（含 C++ 桌面开发组件）、CMake

通用准备：

```bash
flutter pub get
```

### Windows

Windows 的 CMake 要求先存在 `kugou_api_server/rust/target/release/kugou_server.dll`，构建 Rust 源码的改动不会自动反映到旧 DLL 中：

```powershell
# 1. 编译 Rust 本地 API DLL
powershell -ExecutionPolicy Bypass -File kugou_api_server/rust/build_desktop.ps1

# 2. 构建 Windows Release
flutter build windows --release

# 或使用项目打包脚本生成便携版 ZIP
powershell -ExecutionPolicy Bypass -File scripts/md3.ps1 windows release --portable --package
```

### Android

修改过 Rust API 代码时，需要先在 Linux/WSL 中用 NDK 重新交叉编译四个 ABI 的 `libkugou_server.so`（脚本会写入 `android/app/src/main/jniLibs/`），再执行 Flutter 构建：

```bash
# 1. 交叉编译 Rust .so（需要 Android NDK）
bash kugou_api_server/rust/build_android.sh

# 2. 构建 Android APK（lite 对应标准客户端）
flutter build apk --release --flavor lite
```

本地调试运行：

```bash
flutter run
```

## 当前项目的构建、发布与应用内更新

KUNO 的应用内更新、关于页发布入口和相关文档链接均指向当前仓库 `crazy-fri-1/KUNO`，不再检查或下载上游 `MD3Music` 的安装包。

- 推送 `v*` 标签（例如 `v6.4.2`）会触发 `.github/workflows/main.yml`，在**当前仓库**构建并上传 GitHub Release；也可通过 `workflow_dispatch` 按已有标签重新构建。
- 推送到 `main` / `master` 会触发 `.github/workflows/ci.yml` 执行构建验证，并按当前工作流规则生成 CI 预发布构建。
- Windows 应用内更新依赖 Release 资产名 `md3music-windows-<版本>.zip`，压缩包内按现有便携版结构包含 `md3Music.exe`。这两个文件/压缩包名称属于现有更新器的内部契约，为保持兼容暂未改名；发布说明与界面品牌统一使用 KUNO。
- 首次正式发版前，请先在当前仓库配置好签名、构建变量等所需的 GitHub Actions Secrets/环境，并确认仓库的 Actions 权限允许写入 Release。

## 免责声明

请在下载、安装或使用 KUNO 前阅读完整的 [DISCLAIMER.md](DISCLAIMER.md)。核心条款如下：

1. **二次开发来源**：KUNO 基于 MD3Music（原作者 `zzyoxml`，https://github.com/zzyoxml/md3Music）复刻修改；上游项目与本仓库均不代表酷狗官方立场。
2. **非官方性质**：KUNO 未获得酷狗音乐、酷狗概念版及其母公司的官方授权、认可或赞助。酷狗相关名称、商标及平台内容归各自权利人所有。
3. **接口与内容版权**：播放链接、歌词、封面、歌单等信息由客户端调用酷狗相关接口获取。KUNO 不搭建公开音频曲库、不提供盗版下载源，也不对音乐内容版权进行授权；相关版权归平台、唱片公司、词曲作者及其他原始权利人所有。接口政策调整可能导致功能随时失效。
4. **账号与使用风险**：第三方客户端登录、设备注册或接口调用可能触发平台验证码、限流、功能限制甚至账号风控。使用者需自行评估并遵守平台规则与所在地法律，账号异常、数据丢失或服务中断等后果由使用者自行承担，开发者与贡献者不作任何明示或暗示担保。
5. **隐私与本地数据**：KUNO 不设中转服务器收集账号密码，登录凭证、设置与缓存主要保存在用户本机；但直接访问酷狗上游接口时，上游仍会按其规则接收账号、设备标识、IP 等请求信息。开启局域网 MCP、远程控制等功能时，使用者需自行做好访问控制。
6. **非商业内容与开源许可**：不得利用酷狗接口、音乐内容或他人账号权益从事盗版分发、商业变现或侵权活动。KUNO 代码本身的复制、修改和分发遵循仓库 `LICENSE`（AGPL-3.0）以及第三方组件各自许可证；免责声明不替代开源许可证，也不限制许可证依法授予的权利。

## 开源许可

KUNO 基于 GNU Affero General Public License v3.0（AGPL-3.0）发布，详见根目录 `LICENSE`。上游 MD3Music、第三方库（包括本地 `third_party` 组件）与内置字体的版权和许可声明归各自作者所有。

# 《涌现》移动端与离线启动

## 体验方式

在支持 WebGL 2、WebAssembly 和 Service Worker 的浏览器中，通过 HTTPS 打开游戏目录。安卓 Chrome 和支持安装 Web 应用的桌面浏览器可从菜单选择安装，iPhone 或 iPad 可在 Safari 的分享菜单选择「添加到主屏幕」。系统允许时应用按横屏打开，竖屏时显示旋转提示。桌面使用较宽的窗口即可。

首次打开需要联网。游戏会在后台缓存运行所需的 12 个文件，约 40 MB。完成后关闭所有游戏页面，断网重新打开以确认设备已缓存。浏览器清理站点数据或系统回收存储可能导致离线资源和本地存档丢失。浏览器、主屏幕应用和原生壳之间没有云存档同步。

## 制作 Web 包

项目根目录使用 Python 3.11 或更高版本。在 Godot Web 导出和运行时注入完成后执行以下命令。已自带处理过的 Web 目录时，可直接进入原生工程步骤。

```powershell
python tools/app.py
python tools/app_check.py
```

首个命令只需 Python 标准库，默认更新 `build/web`，可在命令末尾指定其他已导出的目录。第二个命令需要 Python Playwright 与本机 Chrome。测试会在本机回环地址的 `/pelagia-origins/emergence/` 运行，检查作用域、横竖屏切换，关闭原页面并停止 HTTP 服务后重新打开游戏，检查 WebGL 2 与模拟内核加载。截图保存到 `build/app-landscape.png`、`build/app-portrait.png` 和 `build/app-offline.png`。

部署时完整上传同一份 Web 目录并保留文件名。服务器须为 `.wasm` 提供 `application/wasm`，为 `.webmanifest` 提供 `application/manifest+json`。建议对 `app-sw.js`、`index.html` 和这些固定文件名使用每次重新验证的缓存策略。不要双击 HTML 文件启动。除 HTTPS 外，浏览器通常允许在本机回环地址测试。

- 清单、入口和 Service Worker 作用域均相对当前目录，避免接管同站点的其他游戏。
- 资源清单、文件内容和 Worker 代码共同生成版本号。全部缓存成功后才安装，已打开的游戏会话继续运行原版本，所有旧页面关闭后新版本生效。
- Web 容器交给系统保留安全区，Godot 用 `canvas_items` 和 `keep` 等比显示 1440 × 900 游戏区域。当横屏两侧各有至少 56 像素时，进入游戏后会显示快捷栏。竖屏提示不负责暂停模拟。
- 原创徽记源文件为 `tools/app-assets/crest.svg`。PNG 已预生成，改动图形后才需运行 `python tools/app_icons.py`，此步骤同样需要 Playwright 和 Chrome。

## 生成 Android 与 iOS 工程

0.15 移动端压缩包附带 build/mobile/android 与 build/mobile/ios 工程，已同步本版游戏资源。若要重建，先在 build/mobile 下执行 `npm ci` 恢复本地依赖。完整的双端重建步骤如下。

使用 Node.js 20 以上、npm 及 Python 3.11 以上，在根目录运行以下命令。首次运行需要访问 npm 下载锁定版本的组件。

```powershell
python tools/app_native.py both
```

可将 `both` 改为 `android` 或 `ios`。参数 `--web` 指定已完成 PWA 处理的 Web 目录，`--out` 指定独立工程工作目录，默认 `build/mobile`。Web 包更新后重新执行命令，重复执行会同步资源以及覆盖横屏、启动画面、图标和版本配置。使用独立输出目录保留自行修改过的工程。首次生成会延后自动同步以识别 Swift Package Manager，再显式执行两端的 `cap sync`。以最后的 `staged` 信息确认各端资源通过一致性检查。

工程复用 [Capacitor](https://github.com/ionic-team/capacitor) 7.6.11 的 Android 和 iOS 模板。依赖和版本锁放在 `mobile/` 下，配置使用开发标识 `io.pelagia.emergence`、应用名「涌现」与 0.15.0 版本。打包时附上 Capacitor MIT 许可证。原生 WebView 直接读取包内游戏资源，禁用 Web 版离线缓存注册，更新随 APP 安装包发布。系统 WebView 需要支持 WebGL 2 和 WebAssembly。

### Android

准备 Android SDK Platform 35、对应构建工具及 JDK 21。Windows 建议将生成工程放在纯英文路径，避免 Android Gradle 插件拒绝路径。以下示例在 SDK 和 Java 环境已配置的机器上构建调试包。

```powershell
python tools/app_native.py android --out D:/PelagiaMobile
Set-Location D:/PelagiaMobile/android
.\gradlew.bat :app:assembleDebug
```

也可以用 Android Studio 打开生成目录中的 `android`。成功后文件位于工程内 `app/build/outputs/apk/debug/app-debug.apk`。清单指定传感器横屏，系统忽略方向设置时仍有网页层的旋转提示。

### iOS 与 iPadOS

在 Mac 上执行 `python tools/app_native.py ios`，使用 Xcode 打开 `build/mobile/ios/App/App.xcodeproj`，等待 Swift Package Manager 解析依赖。用自己的开发团队、可用的 Bundle ID 和描述文件签名，再选择真机运行或归档。iPhone 与 iPad 清单均声明左右横屏。

## 1.0 验证范围

Windows 下使用 Chrome 触屏模拟测试横屏、竖屏提示、断网冷启动、王朝、新区和存档恢复。本地生成 Android 与 iOS 工程并逐项校对网页资源。Android 工作流构建 release 变体，签名与证书验证独立进行。iOS 需要 Mac、Xcode、开发团队及签名配置。尚未完成实体手机上的后台恢复、安全区、音频中断、耗电、温升或持续帧率测试。

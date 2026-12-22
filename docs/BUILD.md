# 构建和验证

## 直接运行
使用 Windows x64 的 Godot 4.8 stable 导入 game/project.godot。Git 源码排除了生成物，请按下文编译后启动。也可以从同版本的 Windows 免安装包提取 pelagia.dll 放进 game/bin，从 Web 包提取 ocean.wasm 放进 build/web。应用名称 Pelagia Emergence，存档写入 Godot 的独立 user:// 目录。请保留 .gdextension、.gdshader、.glb 和相应的 .import 文件。立体素材的许可和导入来源记录在 game/Quaternius-CC0.txt。

## 重建
从工程根目录运行，以下相对目录均基于此处。仓库没有附带 Godot 编辑器、编译器或导出模板。

- 在 ../output/godot48 放置 Godot 4.8 标准版的编辑器和控制台程序，在 templates 子目录放置官方 windows_release_x86_64.exe 与 web_nothreads_release.zip。game/sea.ttf 与 game/crown.ttf 为已生成字体子集。增加中文文案时，在同目录放入 Google Fonts Noto Sans SC 可变字体 font.ttf 和 Noto Serif SC 可变字体 serif.ttf，并使用安装了 fontTools 的 Python 运行 tools/font.py。
- 从 https://github.com/godotengine/godot-cpp 签出 7d69bf214ce5f4bd2a75ce9047f606bdd536e679 至 ../output/emergence-sdk/godot-cpp。使用 Python 3.13 执行 `python -m pip install --target ../output/emergence-sdk/python scons==4.11.1 ziglang==0.14.1`。
- 从 VS 2022 x64 Native Tools 打开 PowerShell 7。若未初始化开发命令行，tools/msvc.cmd 会通过 vswhere 查找已安装的 x64 工具。Windows 工具链为 MSVC 14.44，静态运行库。依次运行 `./tools/native.ps1`、`./tools/wasm.ps1` 和 `./tools/build.ps1`。每次修改 C++ 都应重新编译两个目标。
- Web 使用单独的 build/web_source 导出目录排除 Windows DLL。导出脚本将 tools/runtime.js 加到页面，并在 Godot 启动前完成 WebAssembly 实例化。网页需要通过 HTTP 服务打开。Windows 可运行目录为 build/windows，Web 根目录为 build/web。

构建脚本在 Web 导出后自动运行 `python tools/app.py` 添加本地离线缓存、图标和应用清单。任何 Web 文件更新后都应重新生成缓存版本。移动端工程见 APP.md。

## 发行打包

使用 PowerShell 7、Python 3.13 和 NSIS 3 Unicode。完成导出后运行 `python tools/package.py --nsis 路径`，路径指向包含 makensis.exe 和 COPYING 的 NSIS 目录。输出位于 build/release，安装器仅写入当前用户的程序目录、开始菜单和卸载项。更新版本时同时更新工程、移动端版本、安装脚本和打包文件名。

Web 和移动端使用同一份导出资源。GitHub Actions 的 Android release build 需要传入发布站仓库中已验证的完整提交 SHA，生成未签名 APK。正式签名须由维护者在本机完成，私钥不得进入 Git 仓库或构建日志。

## 回归
- `godot --path game --resolution 1440x900 --script ../tools/royal_test.gd` 验证立朝、新区触屏选址与产出、急报读档、禅让、战场变阵和战后复位。
- 浏览器验证需要安装 Python Playwright 和 Chrome。运行 `python tools/strategy_web.py` 与 `python tools/app_check.py`。
- `godot --path game --resolution 1440x900 --script ../tools/empire_test.gd` 测试帝国面板的标准和放大模式、选址、升级、官道、城区调换、颁令、撤销分支、动员与征服。
- `godot --path game --resolution 1440x900 --script ../tools/city_test.gd` 覆盖 3D 城市、触控、全部城区与帝都、铺路、封关、读档和回退。
- `godot --path game --resolution 1440x900 --script ../tools/strategy.gd` 检查三国进场、触控缩放与平移、外交、战争、科技、存读档、对照和自然建国。使用 `python tools/strategy_web.py` 在 Chrome 触屏模拟下验证离线重启和读档。
- 使用 Godot 控制台运行 `godot --path game --resolution 1440x900 --script ../tools/civilization.gd` 检查六阶段、职业、模型、优先级、洪水、双分支存档恢复和回退。使用 `godot --headless --path game --script ../tools/settler.gd` 复现单始祖的聚落记录。
- `godot --path game --script ../tools/village_models.gd` 可检查 9 个聚落贴图区域的渲染结果。
- `node tools/wasm_test.cjs` 验证 WebAssembly 的 0.9 至 0.15 存档载入、PEL8 恢复和国家政令、三组分工策略、单始祖自然分化、24 种形态投放、计数和快照。tools/legacy.pel2、tools/legacy010.pel3 、tools/legacy011.pel3 、tools/legacy012.pel4 、tools/legacy013.pel5 和 tools/legacy014.pel6 分别来自旧内核。
- `godot --path game --resolution 1440x900 --script ../tools/atlas_test.gd` 检查图鉴、定位、形态投放、存档和实验回退，同时生成图鉴与标本截图。
- `./tools/check.cmd` 编译并运行脱离 Godot 的 C++ 模拟检查，固定种子对比串并行、快照恢复、损坏拒绝、地图扩展和种群压力。
- 在工程根目录执行 `godot --headless --path game --script ../tools/session_test.gd --quit-after 5` 和 `godot --headless --path game --script ../tools/regression.gd --quit-after 170`。使用 Godot 4.8 的控制台程序替代 godot。后者在存在 Studio 的 capture_world2.dat 测试样本时额外验证导入。
- `godot --path game --resolution 1440x900 --script ../tools/capture.gd` 进行实机截图和 180 帧计时。在图形会话运行。使用 `Emergence.exe -- --self-test` 验证解压包，日志含 PELAGIA PACKAGE TEST true 、CIVILIZATION PACKAGE TEST true 、DOMINION PACKAGE TEST true 、CITY PACKAGE TEST true 、EMPIRE PACKAGE TEST true 与 DYNASTY PACKAGE TEST true 表示通过。
- Python 版 Playwright 配合 Chrome 运行 `python tools/web.py`，可追加公开 URL。脚本在隔离浏览器环境中建立实验、保存、重新载入并截屏。手动复核 docs/webpair.png、webload.png 和控制台输出。

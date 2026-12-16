# Deckfold

macOS 启动器，替代被 Tahoe 删掉的 Launchpad。GPL-3.0，macOS 14+，不上架 App Store。曾用名 AppDeck（与 App Store 上的同类 App 重名，已改）。

## 工作约定
- **先讨论再动手**。用户提问或提想法时只讨论，明确说「做」才改代码
- **新功能先讲用户价值**（见全局约定）。Deckfold 的用户是怀念启动台的人：先看旧启动台有没有、用户会不会真用到，再决定做不做
- **只验证改动的模块**，`all` 只在发版或动到跨模块数据时跑
- UI 和视觉由用户验收，不截图自检
- 行为和外观以旧 macOS Launchpad 为准，拿不准就问
- GitHub 仓库 `jockerxb/Deckfold-Launchpad`（2026-12-15 从 `Deckfold` 改名，为了搜索；旧地址自动跳转，不要再新建叫 `Deckfold` 的仓库，否则跳转失效）。2026-12-09 已公开：推送的内容所有人可见，提交前留意个人信息（本机 App 名、路径、邮箱）
- 提交用 GitHub 匿名邮箱（只设在本仓库），不要改回去

## 结构（SwiftPM，不用 .xcodeproj）
- `Sources/DeckfoldCore`：布局模型、扫描、匹配、搜索、存储、旧 Launchpad 导入、壁纸来源。不依赖界面
- `Sources/DeckfoldUI`：面板、网格、拖拽状态机（`LauncherView`）、热键、壁纸、目录监听、`AppController`
- `Sources/Deckfold`：入口
- `Sources/DeckfoldCheck`：自检（Command Line Tools 不带 XCTest）

## 命令
- 打包：`./make-app.sh` → `dist/Deckfold.app`。「应用程序」里的那份要另外复制
- 自检：`swift run -c release DeckfoldCheck core|wallpaper|watcher|ui|pinch|guide|settings|hotkey|l10n|services`；`live` 用真实数据只读核对
- 图标：`python3 design/icons/make_icon_E.py design/icons`，选用 `E-玻璃轻.png`，做成 `Resources/AppIcon.icns`（macOS 14～25）
- 分层图标：`python3 design/icons/make_icon_layers.py` 生成 `design/icons/AppIcon.icon`（macOS 26+），打包时用 Xcode 的 actool 编进 `Assets.car`。预览：Icon Composer 自带的 `ictool`

## 版本号
- 规则见全局约定：新功能升第二位（0.2 → 0.3），只修 bug 加第三位（0.3.1），签名公证且 Intel 真机测过后升 1.0
- `VERSION` 写在 `make-app.sh`，只在发 Release 时改；构建号自动取提交总数，不用管
- 发版时打 tag `v<VERSION>`，和 `VERSION` 一致。「检查更新」按数字逐段比较 tag，`0.10` 比 `0.9` 新
- 发 Release 要用户同意

## 数据
- `~/Library/Application Support/Deckfold/`：`layout.json`、`config.json`（快捷键）、`backups/`
- `backup/` 是旧 Launchpad 数据库的备份，只读，不要删，不要进 git

## 容易踩的坑
- **标识不能只用 bundle ID**：有 App 没有 ID（Steam 快捷方式），也有重复 ID。用 UUID + 路径 + ID
- **卸载只隐藏**，不从布局删除。涉及位置的操作都按「可见项」计数
- Info.plist 必须声明 `CFBundleLocalizations`，否则 App 名称是英文
- 面板 level 在程序坞下面一级（`Panel.launcherLevel`），和旧启动台一样露出程序坞；菜单栏另用 `MenuBarCover`（`.popUpMenu`）盖住。不要用 `.screenSaver`，会压住输入法候选窗
- 拖到程序坞：图标碰到程序坞时把内部拖拽换成系统拖拽（`handToDock`）。AppKit 移动视图会重置 layer 的 transform，拖动中的缩放每次移动后都要重设
- 程序坞的系统设置（自动隐藏、位置、大小）只在 `AppController` 里读，再传给 `LauncherView`（`dockInsets`、`hiddenDockEdge`），否则自检会受本机设置影响。自动隐藏在底部时按滑出高度让位
- 拖到程序坞的废纸篓：废纸篓回报 `.delete`，由 Deckfold 走右键「移到废纸篓」同一流程
- 输入法组词时（`hasMarkedText`）不能拦截 ⏎ 和 Esc
- 航拍动态壁纸时，系统 API 只返回占位图，要读壁纸配置
- 嵌套函数捕获局部 `var` 计数，Swift 5.10 会误判恒为 0，release 下出错。留意 `will never be executed` 警告
- 后台型（`LSUIElement` + `.accessory`）：不进 ⌘Tab，没有小圆点。主菜单故意不放 ⌘Q、⌘H
- 功能入口在启动器右上角「⋯」，和菜单栏图标（默认关闭，`showMenuBarIcon`，左右键都弹菜单）共用 `MainMenu`。菜单只放「显示已移除的 App」（有才出现）、设置…、退出；快捷键、语言、触发角、四指捏合、登录时打开、菜单栏图标都在「设置…」卡片（`SettingsView`）里，检查更新在卡片标题的版本号后面；欢迎页和设置都是 `LauncherOverlay`
- 联网只有「检查更新」一处，用户点了才访问 GitHub API，不要加后台自动检查
- 触发角（`HotCorner`、`HotCornerMonitor`）默认关闭，在设置里选。用全局 mouseMoved 监听，不需要辅助功能授权；和系统触发角同一个角时只提示，不改系统设置
- 四指捏合用私有框架 MultitouchSupport（`Trackpad`），默认关闭（`pinchToOpen`）。只能旁听，拦不住系统手势；唤醒和插拔后必须重连
- 捏合界线按实测定：捏 75%、张 135%。四指上下滑最大到 127%，张开的界线不能再低
- 界面文字一律走 `L("中文")`，英文在 `Resources/en.lproj`，漏了 `l10n` 自检会报
- 切换语言写本 App 的 `AppleLanguages` 再重启（`Language`），不要做成不重启的：App 名称跟进程语言走
- 移到废纸篓：`NSWorkspace.recycle` 对属于管理员的 App **不会弹密码**，直接失败；失败后交给访达（osascript），需要「自动化」授权
- 弹窗（`NSAlert.runModal`）期间的对象要有强引用；`NSApp.hide` 是异步的，别在它后面紧接着 `show()`
- 测焦点、弹窗会抢用户的屏幕，先看前台是不是在开会
- 测焦点前先确认屏幕没锁：锁屏时前台是 `loginwindow`，结果无效
- 鼠标事件必须都命中 `LauncherView`（`hitTest`），否则拖出文件夹后事件丢失、图标卡住。自检直接调 `mouseDown` 测不出来，要走 `window.sendEvent`（`dispatchChecks`）
- 位移动画用 `Spring`（叠加式），不要用 `animator()`，途中再移动会跳
- 拖拽时的 Timer 要加到 `.common` 模式

待办和已知不足见 `BACKLOG.md`。

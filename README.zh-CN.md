<p align="center"><img src="design/banner/banner.zh-CN.png" alt="Deckfold" width="100%"></p>

<p align="center"><a href="README.md">English</a> · <b>简体中文</b></p>

<p align="center">
  <a href="https://github.com/jockerxb/Deckfold/releases/latest/download/Deckfold.zip"><img src="design/banner/download.zh-CN.png" alt="下载 macOS 版" width="320"></a>
</p>
<p align="center">
  <a href="https://github.com/jockerxb/Deckfold/releases/latest"><img src="https://img.shields.io/github/v/release/jockerxb/Deckfold?label=version" alt="version"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-lightgrey" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20silicon%20%2B%20Intel-lightgrey" alt="Apple silicon + Intel">
  <img src="https://img.shields.io/github/license/jockerxb/Deckfold" alt="GPL-3.0">
</p>

# Deckfold

**Deckfold** 是一个 macOS 全屏 App 启动器，把 Tahoe 删掉的启动台找回来。

按 ⌥Space 打开，界面和操作都跟原来的启动台一样：分页网格、拖拽排序、叠成文件夹。第一次打开时会自动导入你原来的布局，不用重新整理。

- **熟悉**：7×5 分页、文件夹、拖拽整理，背景随壁纸变化
- **好找**：直接打字搜索，支持中文、拼音和首字母
- **顺手**：⌥Space（可更改）、程序坞图标或四指捏合打开
- **省心**：新装的 App 自动出现，布局自动备份；右键可隐藏或移到废纸篓
- **轻量**：常驻后台，不占程序坞和 ⌘Tab

> Deckfold 是独立的开源项目，与 Apple 无关。

## 功能

- 7×5 分页网格，跟手翻页
- 文件夹：图标叠图标创建，改名、排序、拖出
- 跨页拖拽，布局自动备份
- 搜索支持中文名、英文名、拼音和首字母
- 首次启动自动导入旧启动台的布局（如果还在你的 Mac 上）
- 背景与壁纸匹配
- App 的安装、更新、卸载即时反映
- ⌥Space（可更改）、程序坞图标、四指捏合打开
- 支持全屏 App 上方和多块屏幕
- 中文和英文，可在“⋯”菜单里切换

没有账号，不联网，不收集数据。

## 系统要求

macOS 14 或更高，Apple 芯片或 Intel。

**只在 macOS 27、Apple 芯片上测试过。** 其他版本和 Intel 能编译，但没有测试过，欢迎反馈。

## 安装

<p align="center"><img src="design/banner/install.zh-CN.png" alt="安装步骤" width="100%"></p>

1. **[下载 Deckfold.zip](https://github.com/jockerxb/Deckfold/releases/latest/download/Deckfold.zip)**，双击解压
2. **把 `Deckfold.app` 拖进“应用程序”文件夹。** 不要在“下载”里直接打开：系统会把它放到临时位置运行，启动器里也看不到它自己
3. 从“应用程序”里打开

### 允许打开（只需第一次）

Deckfold 还没有经过 Apple 公证，第一次打开时系统会提示无法验证。

1. 在弹出的对话框里点 **完成**，不要点“移到废纸篓”
2. 打开 **系统设置 → 隐私与安全性**，往下拉到 **安全性**
3. 在“已阻止 Deckfold…”旁边点 **仍要打开**，输入密码，再点一次 **仍要打开**

之后就不用再做了。熟悉终端的话，也可以用这一行代替：

```bash
xattr -dr com.apple.quarantine /Applications/Deckfold.app
```

### 首次使用

- **欢迎页**：第一次打开会出现一页设置：快捷键、**登录时打开**（建议打开，重启后快捷键也能用）、四指捏合。以后都能在右上角“⋯”里更改
- **程序坞里没有图标？** Deckfold 在后台运行，运行时程序坞里不会自动出现图标。想放一个，就把“应用程序”里的 Deckfold 拖到程序坞
- **启动器里没有 Deckfold 自己，或者“应用程序”里找不到它？** 多半是直接在“下载”里打开的。在“⋯”里退出，把它拖进“应用程序”，再从那里打开
- **重装后没出现欢迎页？** 删除 App 不会删除它的设置，所以它记得你看过了。想再看一次，先退出 Deckfold，运行下面这行，再打开：

```bash
defaults delete io.github.jockerxb.Deckfold guideDone
```

也可以自己编译。

## 编译

需要 Xcode 或 Command Line Tools。没有 Xcode 工程，是一个普通的 Swift Package。

```bash
./make-app.sh
```

产物在 `dist/Deckfold.app`。`./make-app.sh --universal` 同时编译两种芯片。

运行自检：

```bash
swift run -c release DeckfoldCheck all
```

## 使用

| | |
|---|---|
| ⌥Space | 打开／关闭 |
| 直接打字 | 搜索 |
| ↩ | 打开选中的 App |
| 方向键 | 移动选择 |
| ⌘← / ⌘→ | 上一页／下一页 |
| Esc | 清空搜索 → 收起文件夹 → 关闭 |
| 图标上右键 | 在访达中显示、从主屏幕移除／添加、移到废纸篓、重命名文件夹 |
| 右上角“⋯” | 设置和退出 |

### 四指捏合

在“⋯”菜单里打开。然后到“系统设置 → 触控板 → 更多手势”里关掉“App”，否则系统的也会同时弹出。

它用 macOS 的私有框架（MultitouchSupport）读取触摸，系统升级后可能失效，不影响其他功能。

## 你的数据

都在 `~/Library/Application Support/Deckfold/`：

- `layout.json`：布局
- `backups/`：自动备份
- `config.json`：快捷键（改过才有）

“从主屏幕移除”只是隐藏。“移到废纸篓”和访达一样，只是移进废纸篓，清空废纸篓才会真的删除；系统自带的 App 不能移。属于管理员的 App 会通过访达移动，访达会要求输入密码；系统会询问一次是否允许 Deckfold 控制访达。App 装的后台服务不会被移除。

## 已知不足

- 航拍类动态壁纸的背景依赖未公开的系统配置，找不到时退回系统毛玻璃
- 只能用鼠标或触控板整理布局

## 许可

[GPL-3.0](LICENSE)

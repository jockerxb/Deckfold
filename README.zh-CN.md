<p align="center"><img src="design/banner/banner.zh-CN.png" alt="Deckfold" width="100%"></p>

<p align="center"><a href="README.md">English</a> · <b>简体中文</b></p>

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

目前没有经过 Apple 公证，首次打开会被系统拦下：

1. 从 [Releases](https://github.com/jockerxb/Deckfold/releases/latest) 下载 `Deckfold.zip`，解压，把 `Deckfold.app` 移到“应用程序”
2. 打开一次，系统会提示无法打开
3. 到“系统设置 → 隐私与安全性”，往下找到“仍要打开”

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

# Deckfold

[简体中文](README.zh-CN.md)

A full-screen app launcher for macOS, for people who miss Launchpad.

> Deckfold is an independent open-source project. It is not affiliated with Apple.

## Features

- Paged 7×5 grid with smooth swiping
- Folders: drop one icon on another, rename, reorder, drag out
- Drag and drop between pages, with automatic layout backups
- Search by name, English name, pinyin or initials
- Imports your old Launchpad layout on first launch, if it is still on your Mac
- Background matches your wallpaper
- New, updated and removed apps are picked up right away
- Open with ⌥Space (customizable), the Dock icon, or a four-finger pinch
- Works over full-screen apps and on multiple displays
- English and Chinese, switchable in the “⋯” menu

No accounts, no network access, no analytics.

## Requirements

macOS 14 or later, Apple silicon or Intel.

**Only tested on macOS 27 with Apple silicon.** Other versions and Intel Macs build fine but have not been tested. Reports are welcome.

## Install

Builds are not notarized by Apple yet, so macOS blocks the first launch:

1. Unzip and move `Deckfold.app` to `Applications`.
2. Open it once. macOS says it cannot be opened.
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

If you prefer, build it yourself instead.

## Build

You need Xcode or the Command Line Tools. There is no Xcode project; it is a plain Swift package.

```bash
./make-app.sh
```

The app is written to `dist/Deckfold.app`. Use `./make-app.sh --universal` for both architectures.

Run the checks:

```bash
swift run -c release DeckfoldCheck all
```

## Usage

| | |
|---|---|
| ⌥Space | Open / close |
| Type | Search |
| ↩ | Open the selected app |
| Arrow keys | Move the selection |
| ⌘← / ⌘→ | Previous / next page |
| Esc | Clear search → close folder → close |
| Right-click an icon | Show in Finder, remove from or add to the Home Screen, move to Trash, rename a folder |
| “⋯” at the top right | Settings and Quit |

### Four-finger pinch

Turn it on in the “⋯” menu. Then turn off **Apps** in **System Settings > Trackpad > More Gestures**, or the system one opens too.

It uses a private macOS framework (MultitouchSupport) to read touches. It may stop working after a macOS update; nothing else depends on it.

## Your data

Everything stays in `~/Library/Application Support/Deckfold/`:

- `layout.json` – your layout
- `backups/` – automatic backups
- `config.json` – the shortcut, if you changed it

Removing an app from the Home Screen only hides it. **Move to Trash** moves the app to the Trash, the same as Finder; it is only deleted when you empty the Trash. System apps cannot be moved. Apps that belong to an administrator are moved through Finder, which asks for your password; macOS asks once whether Deckfold may control Finder. Background services an app installed are not removed.

## Known limitations

- The wallpaper background relies on undocumented settings for aerial wallpapers. If it cannot find the image, it falls back to a system blur.
- Your layout can only be arranged with the mouse or trackpad.

## License

[GPL-3.0](LICENSE)

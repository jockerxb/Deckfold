<p align="center"><img src="design/banner/banner.png" alt="Deckfold" width="100%"></p>

<p align="center"><b>English</b> · <a href="README.zh-CN.md">简体中文</a></p>

<p align="center">
  <a href="https://github.com/jockerxb/Deckfold/releases/latest/download/Deckfold.zip"><img src="design/banner/download.png" alt="Download for macOS" width="320"></a>
</p>
<p align="center">
  <a href="https://github.com/jockerxb/Deckfold/releases/latest"><img src="https://img.shields.io/github/v/release/jockerxb/Deckfold?label=version" alt="version"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-lightgrey" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20silicon%20%2B%20Intel-lightgrey" alt="Apple silicon + Intel">
  <img src="https://img.shields.io/github/license/jockerxb/Deckfold" alt="GPL-3.0">
</p>

# Deckfold

**Deckfold** brings back the full-screen launcher that macOS Tahoe removed.

Press ⌥Space and it looks and works the way Launchpad did: paged grid, drag to rearrange, drop one app on another to make a folder. On first launch it imports your old Launchpad layout, so there's nothing to set up again.

- **Familiar**: 7×5 pages, folders, drag and drop, background matches your wallpaper
- **Fast to find**: start typing to search, including pinyin and initials for Chinese names
- **Easy to open**: ⌥Space (customizable), the Dock icon, or a four-finger pinch
- **Low maintenance**: new apps appear automatically, layouts are backed up, right-click to hide or move to Trash
- **Lightweight**: runs in the background, stays out of the Dock and ⌘Tab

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

<p align="center"><img src="design/banner/install.png" alt="How to install" width="100%"></p>

1. **[Download Deckfold.zip](https://github.com/jockerxb/Deckfold/releases/latest/download/Deckfold.zip)** and double-click it to unzip.
2. **Drag `Deckfold.app` into the `Applications` folder.** Don't open it from Downloads: macOS would run it from a temporary location, and it won't show up in the launcher.
3. Open it from `Applications`.

### Allow it to open (first launch only)

Deckfold isn't notarized by Apple yet, so the first time you open it macOS says it can't verify the app.

1. Click **Done** in that dialog. Don't click Move to Trash.
2. Open **System Settings > Privacy & Security** and scroll down to **Security**.
3. Next to “Deckfold was blocked…”, click **Open Anyway**, enter your password, then click **Open Anyway** again.

You only need to do this once. If you're comfortable with Terminal, this does the same thing:

```bash
xattr -dr com.apple.quarantine /Applications/Deckfold.app
```

### First use

- **Welcome screen**: the first launch shows one page to set the shortcut, **Open at Login** (recommended, so the shortcut works after a restart) and four-finger pinch. You can change all of them later in the “⋯” menu at the top right.
- **Not in the Dock?** Deckfold runs in the background, so it gets no Dock icon while running. To keep one there, drag Deckfold from `Applications` to the Dock.
- **Deckfold isn't in its own grid, or isn't in `Applications`?** It was probably opened straight from Downloads. Quit it from the “⋯” menu, drag it into `Applications`, and open it from there.
- **Reinstalled and the welcome screen didn't show?** Deleting the app keeps its settings, so it remembers you've seen it. To see it again, quit Deckfold, run the command below, then open it:

```bash
defaults delete io.github.jockerxb.Deckfold guideDone
```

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

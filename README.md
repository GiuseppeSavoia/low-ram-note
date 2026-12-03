# Low RAM Note

**Capture a thought from anywhere with ⌥Space, in ~10 MB of RAM.**

Press **⌥Space**, type, press **Enter**: the line is appended to the end of a Markdown file (for example the Inbox note of your Obsidian vault). No app to open, no window to manage.

| | RAM |
|---|---|
| **Low RAM Note** | **~10 MB** |

## Features

- ⌨️ Global hotkey **⌥Space** (falls back to **⌃⌥Space** if another app already uses it)
- ↩️ **Enter** saves, **⇧Enter** adds a new line, **Esc** cancels
- 📄 Appends to a single Markdown file without ever rewriting it (adds a missing trailing newline first)
- 🛟 If the file can't be written, the note is saved to `~/Library/Application Support/MiniNote/pending.md` and you get an alert: nothing is lost
- 💻 From the terminal: `MiniNote.app/Contents/MacOS/MiniNote --aggiungi "your note"`
- 🪶 Menu bar only, no Dock icon, zero dependencies, one Swift file

## Configure the file

By default notes go to `~/Documents/Inbox.md` (created if missing). To use another file, e.g. your Obsidian inbox:

```bash
defaults write local.mininote inbox "$HOME/path/to/your/vault/Inbox.md"
```

Then restart the app.

## Download

Prefer not to build it? Download `MiniNote.zip` from the [latest release](https://github.com/GiuseppeSavoia/low-ram-note/releases/latest), unzip it and move `MiniNote.app` to Applications.

The app is not notarized by Apple, so the first time macOS blocks it: open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. Building from source (below) avoids this.

## Install

Requires macOS 13+ on Apple Silicon and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/GiuseppeSavoia/low-ram-note.git
cd low-ram-note
./build.sh
open build/MiniNote.app
```

If the file is in a protected folder (Desktop, Documents), macOS asks for permission the first time.

The interface is in Italian.

## See also

- [Low RAM Clip](https://github.com/GiuseppeSavoia/low-ram-clip) · [Low RAM Monitor](https://github.com/GiuseppeSavoia/low-ram-monitor) · [Low RAM Awake](https://github.com/GiuseppeSavoia/low-ram-awake) · [Low RAM X](https://github.com/GiuseppeSavoia/low-ram-x)

## License

MIT

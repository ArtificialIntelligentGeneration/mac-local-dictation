# Mac Local Dictation (Free SuperWhisper Alternative)

🎁 **A Gift to the Community:** This is a completely free, open-source alternative to paid, subscription-based dictation apps (like SuperWhisper). Use it for free, forever! It excellently recognizes mixed languages (e.g., Runglish) and works entirely offline.

## 🤖 AI-Friendly (Agent-Driven Installation)
This repository is designed for "lazy" installation via AI agents (Cursor, Windsurf, Claude Code, Gemini CLI, Aider, etc.).
You don't need to understand the code or run terminal commands manually. Clone the repo, open it in your favorite AI IDE, and give it the prompt:

> *"Read AGENTS.md, install and run this dictation app, then verify that both the native app and DictationApp.py are running. Do not modify DictationApp.py."*

The project contains strict, standardized agent instructions (`.cursorrules`, `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`). Your agent will read them, correctly compile the Swift helper, set up the background process, and most importantly, **will not break** the fragile macOS Accessibility permissions by trying to "improve" the code.

## Features
- **Local & Private**: No data ever goes to the cloud (Whisper runs locally on the Apple Silicon GPU).
- **Native macOS App**: A SwiftUI desktop app with a status window, app icon,
  and a draggable floating microphone that stays above other windows.
- **Hold-to-Talk or Toggle**: Use `Cmd + Control + Option + D`, or click the
  floating microphone. The text is automatically typed into your active window.
- **Native Swift Injection**: The app uses native macOS `CGEvent` to emulate keystrokes, bypassing the clipboard. This allows dictation to work smoothly even in input fields where `Cmd+V` is blocked or buggy.
- **MLX Metal OOM Protection**: Includes a built-in workaround for the known `SIGABRT` bug in older MLX versions. GPU memory is forcefully cleared (`mlx.core.clear_cache()`) after every transcribed phrase to prevent crashes.

## 🏗 Architecture & Security (Audit Notes)
This app was originally built for personal use. A recent security audit highlighted the following architectural choices you should be aware of:
- **Use of `/tmp`**: The temporary audio file (`hs_dictation.wav`) is stored in the system's `/tmp` directory. The compiled Swift helper is bundled inside the signed app.
- **Python environment**: Dependencies are isolated in `~/Library/Application Support/MacLocalDictation/venv`; the app always uses this environment after installation.

## Requirements
- Mac with Apple Silicon (M1/M2/M3/M4, etc.)
- macOS 15 or newer
- An internet connection during installation and the first model download

## Native App Installation

Clone the repository and run the single installer:

```bash
git clone https://github.com/ArtificialIntelligentGeneration/mac-local-dictation.git
cd mac-local-dictation
./build_and_install.sh
```

The installer sets up Homebrew when needed, installs the pinned dependencies in
an isolated virtual environment, builds the signed native app, installs it at
`~/Applications/MacLocalDictation.app`, and opens it.

On first launch, macOS asks for **Accessibility** and microphone permission.
Grant them to MacLocalDictation. The first transcription downloads the Whisper
model; speech recognition is local after that.

## Crucial: Accessibility Permissions
For the app to intercept the global `Cmd + Control + Option + D` hotkey and type
text autonomously, it requires macOS Accessibility permissions.
1. Go to **System Settings** -> **Privacy & Security** -> **Accessibility**.
2. Grant permission to MacLocalDictation.
3. **WARNING:** Permissions are strictly tied to the binary's signature. If you or an AI agent modify the `DictationApp.py` file, macOS will silently revoke typing permissions. **Fix:** Remove the app from the Accessibility list (using the `-` button) and add it back (using the `+` button).

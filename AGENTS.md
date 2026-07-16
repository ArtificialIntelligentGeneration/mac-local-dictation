# 🚨 STRICT AGENT RULES (DICTATION APP) 🚨

**CRITICAL DIRECTIVE: DO NOT MODIFY `DictationApp.py` UNDER ANY CIRCUMSTANCES. NO EXCEPTIONS.**

## 1. THE "NO TOUCH" RULE
This is a local Whisper-based dictation application for macOS. It heavily relies on macOS Accessibility permissions (`CGEvent` keystroke emulation).
**ANY MODIFICATION to `DictationApp.py` breaks the code signature.** If the signature changes, macOS will SILENTLY REVOKE the app's ability to type text. The app will seem to transcribe fine, but will fail to paste/type.
- **NEVER** refactor the code.
- **NEVER** "fix" the keybindings.
- **NEVER** add logging or print statements.
- **NEVER** attempt to optimize the MLX memory clearing.

## 2. HOW TO LAUNCH THE APP
- Always run the **EXACT stable version** from the current repository checkout.
- **Do not kill a working instance by default.** First inspect existing processes with:
  `ps -axo pid=,ppid=,lstart=,args= | awk '$0 ~ /DictationApp.py/ && $0 !~ /awk/ {print}'`
- If the user reports that dictation currently works, do **not** run a blanket `pkill -f DictationApp.py`.
- On a new Mac, install with `./build_and_install.sh`. It owns the Homebrew,
  Python virtual environment, native build, installation, and launch steps.
- After dependencies are installed, rebuild with `./script/build_and_run.sh --install`.
- Verified direct recovery path:
  `PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" "$HOME/Library/Application Support/MacLocalDictation/venv/bin/python3" DictationApp.py`
- Treat legacy launchers (`StartDictation.app`, `Dictation.app`, old `build/`
  bundles, and LaunchAgents) as non-authoritative.
- If duplicate instances exist, kill only the newest unwanted PID and its wrapper process. Never kill all instances unless the user explicitly asks for a full reset.

## 3. TROUBLESHOOTING PERMISSIONS (FOR THE USER)
If the user says "the dictation is not typing text" or "it ignores the shortcut":
1. Tell them to open **System Settings -> Privacy & Security -> Accessibility**.
2. They MUST select MacLocalDictation and click the **MINUS (-)** button to remove it completely.
3. Then click the **PLUS (+)** button and add it back.
*Do not try to fix this by modifying the code.*

## 4. REBOOT PERSISTENCE
The Swift helper (`paste_helper_type`) is now compiled directly into the application directory. It is no longer stored in `/tmp`, meaning reboots will not break the application.

**I REPEAT: IF YOU MODIFY `DictationApp.py`, YOU WILL BREAK THE USER'S ACCESSIBILITY PERMISSIONS.**

## Imported Claude Cowork project instructions

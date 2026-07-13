#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="$HOME/Library/Application Support/MacLocalDictation/venv"

if [[ "$(uname -m)" != "arm64" ]]; then
    echo "Mac Local Dictation requires an Apple Silicon Mac." >&2
    exit 1
fi

if ! command -v brew >/dev/null 2>&1; then
    echo "Installing Homebrew..."
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

echo "Installing system dependencies..."
brew install sox ffmpeg python@3.13

PYTHON_BIN="$(brew --prefix python@3.13)/bin/python3.13"

echo "Creating the private Python environment..."
"$PYTHON_BIN" -m venv "$VENV_DIR"
"$VENV_DIR/bin/python3" -m pip install --upgrade pip
"$VENV_DIR/bin/python3" -m pip install -r "$ROOT_DIR/requirements.txt"

echo "Verifying Python dependencies..."
"$VENV_DIR/bin/python3" -c "import mlx.core, mlx_whisper, pynput, pyperclip, rumps"

echo "Building, installing, and opening the native app..."
"$ROOT_DIR/script/build_and_run.sh" --install

echo "Mac Local Dictation is installed in $HOME/Applications."

import os

import mlx.core as mx
import mlx_whisper

from DictationApp import DictationApp


DEFAULT_MODEL = "mlx-community/whisper-small-mlx"
SUPPORTED_MODELS = {
    "mlx-community/whisper-tiny-mlx",
    "mlx-community/whisper-base-mlx",
    "mlx-community/whisper-small-mlx",
    "mlx-community/whisper-medium-mlx",
    "mlx-community/whisper-large-v3-mlx",
}
MODEL_CONFIG_PATH = os.path.expanduser(
    "~/Library/Application Support/MacLocalDictation/model.txt"
)


def selected_model():
    try:
        with open(MODEL_CONFIG_PATH, "r", encoding="utf-8") as config_file:
            model = config_file.read().strip()
    except OSError:
        return DEFAULT_MODEL

    return model if model in SUPPORTED_MODELS else DEFAULT_MODEL


def transcribe_and_paste(self):
    self.set_status("TRANSCRIBING")
    try:
        with self.transcribe_lock:
            result = mlx_whisper.transcribe(
                self.audio_file,
                path_or_hf_repo=selected_model(),
            )
            mx.clear_cache()
        self.paste_text(result.get("text", "").strip())
    except Exception as error:
        print(f"Error: {error}")
        self.set_status("IDLE")


DictationApp.transcribe_and_paste = transcribe_and_paste


if __name__ == "__main__":
    app = DictationApp()
    app.run()

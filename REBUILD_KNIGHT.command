#!/bin/bash
# Пересборка и установка Mac Local Dictation с новым маскотом.
cd "$(dirname "$0")" || exit 1
./script/build_and_run.sh --install
echo
echo "=== Готово. Рыцарь на посту. Окно можно закрыть. ==="

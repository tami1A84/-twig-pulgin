#!/bin/bash
# 入れたものを全部外して、入れる前に戻す。このリポジトリのファイルは消さない。
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
bash "$here/theme/theme.sh" back
bash "$here/plugins/home.sh" back
bash "$here/plugins/ghost.sh" back
bash "$here/apps/dock.sh" back
if grep -qsxF -- "-- @twigのキー ここから" "$HOME/.config/hypr/bindings.lua"; then bash "$here/apps/keys.sh" back || true; fi
bash "$here/apps/apps.sh" remove
python3 "$here/calendar/calendar.py" back

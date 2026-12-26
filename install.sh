#!/bin/bash
# テーマ、ランチャーのアプリ、バーの左端、隅のゴーストを、まとめて入れる。
# 前の版が入っていても、そのまま新しくなる。1つずつ入れたいときは、README の「1つずつ」を見る。
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
bash "$here/theme/theme.sh"
bash "$here/apps/apps.sh"
bash "$here/plugins/home.sh"
bash "$here/plugins/ghost.sh"
# 前にキーを足していれば、その分も新しくする
if grep -qsxF -- "-- @twigのキー ここから" "$HOME/.config/hypr/bindings.lua"; then bash "$here/apps/keys.sh" || true; fi

echo
# もう@twigのテーマなら refresh を勧める。同じテーマに theme set をもう一度すると、壁紙が次の1枚に替わるため
case $(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true) in
twig | twig-dark)
  echo "入りました。画面に反映するには（壁紙はそのまま）："
  echo "  omarchy theme refresh && omarchy restart shell"
  ;;
*)
  echo "入りました。見た目を変えるには："
  echo "  omarchy theme set twig-dark   黒"
  echo "  omarchy theme set twig        白"
  ;;
esac

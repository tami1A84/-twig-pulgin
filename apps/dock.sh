#!/bin/bash
# ドックに、@twigの8つのアプリを家族の順で、ゴーストを最後に並べる。
#   bash dock.sh        ブラウザ、ターミナル、8つのアプリ、ゴーストにする
#   bash dock.sh back   並べる前のドックに戻す
set -euo pipefail

state="$HOME/.local/state/twig-omarchy"
mkdir -p "$state"

if [[ ${1:-} == "back" ]]; then
  [[ -f $state/dock-before ]] || { echo "控えがないので、何もしませんでした"; exit 0; }
  mapfile -t pins <"$state/dock-before"
  if (( ${#pins[@]} > 0 )); then omarchy-dock pinned "${pins[@]}"; else omarchy-dock defaults; fi
  rm -f "$state/dock-before"
  echo "ドックを元に戻しました"
  exit 0
fi

[[ -f $state/dock-before ]] || omarchy-dock pinned >"$state/dock-before"
omarchy-dock pinned omarchy-browser omarchy-terminal 連絡先 メッセージ ポスト リレー カレンダー 写真 招待状 絵文字 ゴースト
echo "ドックに並べました（戻すには bash dock.sh back）"

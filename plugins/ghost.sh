#!/bin/bash
# 画面の右下に、頭を地面に入れて待つゴーストを置く。
#   bash ghost.sh          置く（入れ直しても同じ）
#   bash ghost.sh window   Super + Ctrl + G で呼び、大きい画面も小さく浮かぶようにする
#   bash ghost.sh back     外して、足した設定も消す
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
plugins="$HOME/.config/omarchy/plugins"
state="$HOME/.local/state/twig-omarchy"
hypr="$HOME/.config/hypr/hyprland.lua"
mkdir -p "$plugins" "$state"

known() { omarchy-plugin-list --json | jq -e --arg id "$1" "any(.[]; .id == \$id ${2:-})" >/dev/null; }

case ${1:-} in
back)
  if [[ -d $plugins/atwig.ghost ]]; then
    omarchy-shell shell setPluginEnabled atwig.ghost false >/dev/null || true
    rm -r "${plugins:?}/atwig.ghost"
    rm -f "$state/ghost-quiet"
    omarchy-shell shell rescanPlugins >/dev/null || true
    echo "隅のゴーストを外しました"
  fi
  # window で足した行だけを消す
  if grep -qsF 'chrome-ghost' "$hypr"; then
    sed -i '/^-- ゴースト$/d; /atwig\.ghost open/d; /chrome-ghost/d' "$hypr"
    hyprctl reload >/dev/null
    echo "キーと小さい窓の設定を消しました"
  fi
  # ここで休ませた日本語のClippyだけを起こす
  if [[ -f $state/clippy-was-on ]]; then
    omarchy-plugin-enable n.clippy-ja >/dev/null || true
    rm -f "$state/clippy-was-on"
    echo "日本語のClippyを戻しました"
  fi
  ;;

window)
  [[ -f $hypr ]] || { echo "止めました：$hypr がありません。何も変えていません"; exit 1; }
  if grep -qF 'chrome-ghost' "$hypr"; then
    echo "もう入っています。何も変えていません"
    exit 0
  fi
  taken=$(hyprctl binds | awk '
    function out() { if (m == 68 && (toupper(k) == "G" || c == 42) && d !~ /ゴースト$/) print "  Super + Ctrl + G：" (d == "" ? "（名前なし）" : d) }
    /^bind/ { out(); m = k = c = d = ""; next }
    /^\tmodmask: / { m = $2 } /^\tkeycode: / { c = $2 }
    /^\tkey: / { k = $0; sub(/^\tkey: /, "", k); sub(/^.* \+ /, "", k) }
    /^\tdescription: / { d = $0; sub(/^\tdescription: /, "", d) }
    END { out() }')
  [[ -z $taken ]] || { printf '止めました：もう使われているキーです。何も変えていません\n%s\n' "$taken"; exit 1; }
  cp "$hypr" "$hypr.before-twig"
  cat >>"$hypr" <<'LUA'

-- ゴースト
o.bind("SUPER + CTRL + G", "ゴースト", "omarchy-shell atwig.ghost open")
o.window("^chrome-ghost\\.atwig\\.xyz__-.*$", { tag = "-chromium-based-browser" })
o.window("^chrome-ghost\\.atwig\\.xyz__-.*$", { float = true, size = { 500, 640 }, move = { "(monitor_w-524)", "(monitor_h-704)" } })
LUA
  hyprctl reload >/dev/null
  echo "Super + Ctrl + G でゴーストを呼べます。大きい画面も小さく浮かびます（開いているものは、閉じて開き直すと浮かびます）"
  ;;

"")
  # 同じ隅にいる日本語のClippyが動いていれば休ませる。ファイルは消さない
  if known n.clippy-ja 'and .enabled'; then
    omarchy-plugin-disable n.clippy-ja >/dev/null
    touch "$state/clippy-was-on"
    echo "同じ隅にいる日本語のClippyを休ませました"
  fi
  mkdir -p "$plugins/atwig.ghost"
  cp -r "$here/atwig.ghost/." "$plugins/atwig.ghost/"
  omarchy-shell shell rescanPlugins >/dev/null
  for (( i = 0; i < 40; i++ )); do
    known atwig.ghost && break
    sleep 0.1
  done
  omarchy-plugin-enable atwig.ghost >/dev/null
  echo "右下にゴーストを置きました（戻すには bash ghost.sh back）"
  ;;

*) echo "使い方：bash ghost.sh [window|back]"; exit 1 ;;
esac

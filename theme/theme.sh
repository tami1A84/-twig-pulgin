#!/bin/bash
# @twigテーマを入れる。いまの見た目は変えず、選べるようにするだけ。
#   bash theme.sh        入れる（入れ直しても同じ）
#   bash theme.sh back   外して、入れる前のテーマに戻す
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
themes="$HOME/.config/omarchy/themes"
state="$HOME/.local/state/twig-omarchy"
now=$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)

if [[ ${1:-} == "back" ]]; then
  before=$(cat "$state/theme-before" 2>/dev/null || true)
  if [[ $now == twig || $now == twig-dark ]]; then
    if [[ -z $before ]]; then
      echo "前のテーマの控えがありません。先に omarchy theme set で好きなテーマを選んでから、もう一度どうぞ"
      exit 1
    fi
    omarchy-theme-set "$before"
  fi
  for theme in twig twig-dark; do
    if [[ -f $themes/$theme/.twig-omarchy ]]; then
      rm -r "${themes:?}/$theme"
      echo "外しました：$theme"
    fi
  done
  rm -f "$state/theme-before"
  exit 0
fi

mkdir -p "$themes" "$state"

# 元に戻すときのために、いまのテーマの名前を控える（2回目からは上書きしない）
if [[ ! -s $state/theme-before ]]; then
  [[ $now == twig || $now == twig-dark ]] || printf '%s\n' "$now" >"$state/theme-before"
fi

for theme in twig twig-dark; do
  # 同じ名前のテーマがすでにあって、これが入れたものでなければ、名前を変えて残す
  if [[ -e $themes/$theme && ! -f $themes/$theme/.twig-omarchy ]]; then
    mv "$themes/$theme" "$state/$theme-before-$(date +%Y%m%d-%H%M%S)"
    echo "前からあった $theme は $state に移して残しました"
  fi
  mkdir -p "$themes/$theme"
  cp -r "$here/$theme/." "$themes/$theme/"
  touch "$themes/$theme/.twig-omarchy"
done
echo "テーマを入れました：twig（白）、twig-dark（黒）"

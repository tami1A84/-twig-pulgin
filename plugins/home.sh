#!/bin/bash
# バーの左端を@twigのワードマークにする。押すと、8つのアプリとゴーストが並ぶ。
#   bash home.sh        Omarchyの印と入れ替える
#   bash home.sh back   Omarchyの印に戻す
# SUPER + SPACE のメニューは、どちらでも変わらない。
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
plugins="$HOME/.config/omarchy/plugins"
state="$HOME/.local/state/twig-omarchy"
mkdir -p "$state" "$plugins"

if [[ ${1:-} == "back" ]]; then
  [[ -d $plugins/atwig.home ]] || exit 0
  # 入れ替える前に印があったときだけ、同じ場所に戻す
  if [[ -f $state/menu-was-on-bar ]]; then
    omarchy-bar put omarchy.menu --before atwig.home >/dev/null
    rm -f "$state/menu-was-on-bar"
  fi
  omarchy-shell shell setPluginEnabled atwig.home false >/dev/null || true
  rm -r "${plugins:?}/atwig.home"
  omarchy-shell shell rescanPlugins >/dev/null || true
  echo "バーを元に戻しました"
  exit 0
fi

mkdir -p "$plugins/atwig.home"
cp -r "$here/atwig.home/." "$plugins/atwig.home/"
omarchy-shell shell rescanPlugins >/dev/null
for (( i = 0; i < 40; i++ )); do
  omarchy-plugin-list --json | jq -e 'any(.[]; .id == "atwig.home")' >/dev/null && break
  sleep 0.1
done

if jq -e '[.bar.layout[]?[]? | if type == "object" then .id else . end] | index("omarchy.menu") != null' "$HOME/.config/omarchy/shell.json" >/dev/null 2>&1; then
  omarchy-bar put atwig.home --before omarchy.menu >/dev/null
  omarchy-plugin-disable omarchy.menu >/dev/null
  touch "$state/menu-was-on-bar"
else
  omarchy-bar put atwig.home --section left --index 0 >/dev/null
fi
echo "バーの左端を@twigにしました（戻すには bash home.sh back）"

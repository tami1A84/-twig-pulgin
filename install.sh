#!/bin/bash
# テーマ、ランチャーのアプリ、バーの左端、隅のゴーストを、まとめて入れる。
# 前の版が入っていても、そのまま新しくなる。1つずつ入れたいときは、README の「1つずつ」を見る。
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
bash "$here/theme/theme.sh"
bash "$here/apps/apps.sh"
bash "$here/plugins/home.sh"
bash "$here/plugins/ghost.sh"

echo
echo "入りました。見た目を変えるには："
echo "  omarchy theme set twig-dark   黒"
echo "  omarchy theme set twig        白"

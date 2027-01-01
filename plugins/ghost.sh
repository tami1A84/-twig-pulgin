#!/bin/bash
# 画面の右下に、眠って待ち、ときどき歩き回るゴースト（電脳ぺんぎん）を置く。
#   bash ghost.sh          置く（入れ直しても同じ）
#   bash ghost.sh window   Super + Ctrl + G で呼び、大きい画面も小さく浮かぶようにする
#   bash ghost.sh ear      「ねえねえ」と声をかけても呼べるようにする（ear try で調子を見る、ear back で外す）
#   bash ghost.sh back     外して、足した設定も消す
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
plugins="$HOME/.config/omarchy/plugins"
state="$HOME/.local/state/twig-omarchy"
hypr="$HOME/.config/hypr/hyprland.lua"
ear="$HOME/.local/share/twig-omarchy/ghost-ear"
mkdir -p "$plugins" "$state"

known() { omarchy-plugin-list --json | jq -e --arg id "$1" "any(.[]; .id == \$id ${2:-})" >/dev/null; }

case ${1:-} in
back)
  if [[ -d $plugins/atwig.ghost ]]; then
    omarchy-shell shell setPluginEnabled atwig.ghost false >/dev/null || true
    rm -r "${plugins:?}/atwig.ghost"
    rm -f "$state/ghost-quiet" "$state/ghost-ear" "$state/ghost-walk"
    rm -rf "${ear:?}"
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

ear)
  model=sherpa-onnx-moonshine-tiny-ja-quantized-2026-02-27
  case ${2:-} in
  back)
    omarchy-shell atwig.ghost ear off >/dev/null 2>&1 || true
    rm -f "$state/ghost-ear"
    rm -rf "${ear:?}"
    echo "「ねえねえ」の耳を外しました。画面に反映するには：omarchy restart shell"
    exit 0
    ;;
  try)
    [[ -s $state/ghost-ear ]] || { echo "まだ入っていません：bash ghost.sh ear"; exit 1; }
    echo "話すと、聞き取った文字がここに出ます。◯が付けば「ねえねえ」です。終わるには Ctrl + C（文字も音も残しません）"
    exec "$ear/venv/bin/python" "$here/atwig.ghost/ear.py" "$ear/model" --show
    ;;
  "") ;;
  *) echo "使い方：bash ghost.sh ear [try|back]"; exit 1 ;;
  esac

  known atwig.ghost || { echo "止めました：先に bash ghost.sh で、隅のゴーストを置いてください"; exit 1; }
  [[ $(uname -m) == x86_64 ]] || { echo "止めました：x86_64 のパソコンだけで使えます"; exit 1; }
  for need in /usr/bin/python3 parec pactl curl bzip2; do
    command -v "$need" >/dev/null || { echo "止めました：$need がありません。何も変えていません"; exit 1; }
  done

  if [[ ! -s $ear/model/tokens.txt ]]; then
    cat <<'TEXT'
「ねえねえ」を聞き取る部品を、このパソコンに入れます。~/.local/share/twig-omarchy/ghost-ear の中だけに入り、sudo は使いません。

  sherpa-onnx 2.0.4          聞き取りを動かす部品（Apache-2.0）    約17MB
  Moonshine tiny 日本語      声を文字にするモデル                  約48MB（広げると約72MB）

モデルの使用条件は Moonshine AI Community License です。個人で使うなら無料です。
商売で使うときは Moonshine AI への登録がいります。入れて使うと、この条件に同意したことになります。
  https://www.moonshine.ai/license   https://moonshine.ai/use-policy

TEXT
    answer=""
    read -rp "条件を読んで、同意して入れますか？ [y/N] " answer </dev/tty || true
    [[ $answer == [yY] ]] || { echo "やめました。何も入れていません"; exit 1; }
  fi

  # 途中で失敗しても、前のものを壊さないように、別の場所で作ってから入れ替える
  mkdir -p "$ear"
  work=$(mktemp -d "$ear/.new-XXXXXX")
  trap 'rm -rf "$work"' EXIT
  if [[ ! -s $ear/model/tokens.txt ]]; then
    echo "モデルを取りに行きます…"
    curl -fL --progress-bar -o "$work/model.tar.bz2" "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/$model.tar.bz2"
    echo "880305c9a6c33572ab269ff9731977ea42ca34c8cffcdd5d99558a9ea2b47cc2  $work/model.tar.bz2" | sha256sum -c --quiet - || { echo "止めました：届いたモデルが、確かめたものと違います"; exit 1; }
    mkdir "$work/model"
    tar -xjf "$work/model.tar.bz2" -C "$work/model" --strip-components=1 "$model"/{encoder_model.ort,decoder_model_merged.ort,tokens.txt,LICENSE}
    rm "$work/model.tar.bz2"
    rm -rf "${ear:?}/model"
    mv "$work/model" "$ear/model"
  fi
  # Python が新しくなると動かなくなるので、毎回作り直す。動くか確かめてから入れ替える
  /usr/bin/python3 -m venv "$work/venv"
  "$work/venv/bin/python" -m pip install --quiet --disable-pip-version-check --no-deps --only-binary :all: --require-hashes -r "$here/atwig.ghost/ear.txt"
  "$work/venv/bin/python" "$here/atwig.ghost/ear.py" "$ear/model" --check || { echo "止めました：このパソコンでは、聞き取りの部品が動きませんでした"; exit 1; }
  rm -rf "${ear:?}/venv"
  mv "$work/venv" "$ear/venv"
  echo on >"$state/ghost-ear"
  echo "「ねえねえ」で呼べるようになりました。画面に反映するには：omarchy restart shell"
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
  # 前の版の絵（ダチョウ）は、もう使わない
  rm -f "$plugins/atwig.ghost/art/ostrich.png"
  omarchy-shell shell rescanPlugins >/dev/null
  for (( i = 0; i < 40; i++ )); do
    known atwig.ghost && break
    sleep 0.1
  done
  omarchy-plugin-enable atwig.ghost >/dev/null
  echo "右下にゴーストを置きました（戻すには bash ghost.sh back）"
  ;;

*) echo "使い方：bash ghost.sh [window|ear|back]"; exit 1 ;;
esac

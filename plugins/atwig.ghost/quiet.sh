#!/bin/bash
# いま、自分から声を出したり、歩き回ったりしてよいか。よければ 0、じっとしているほうがよければ 1。
# 話す直前と、歩き出す直前に1回だけ動く。見るのは「使われているか」だけで、中身は読まない。

# 通知を止めている
[[ $(omarchy-shell notifications isDnd 2>/dev/null) != on ]] || exit 1

# いまの画面のどれかが、全画面（最大化は数えない）
if spaces=$(hyprctl monitors -j 2>/dev/null) && windows=$(hyprctl clients -j 2>/dev/null); then
  jq -en --argjson m "$spaces" --argjson w "$windows" \
    '[$m[].activeWorkspace.id] as $on | any($w[]; (.fullscreen >= 2) and (.workspace.id as $id | any($on[]; . == $id))) | not' >/dev/null || exit 1
fi

# マイクが使われている（通話、録音）。「ねえねえ」を待つ自分の耳は数えない
if mics=$(LC_ALL=C.UTF-8 pactl -f json list source-outputs 2>/dev/null); then
  jq -e 'any(.[]; .properties["application.name"] != "atwig-ghost-ear") | not' <<<"${mics:-[]}" >/dev/null || exit 1
fi

# カメラや画面の映像が、どこかに渡っている（ビデオ通話、画面の共有）
if nodes=$(pw-dump 2>/dev/null); then
  jq -e 'any(.[]; .info.props["media.class"]? == "Stream/Input/Video") | not' <<<"$nodes" >/dev/null || exit 1
fi

# 画面を録画している
! omarchy-capture-screenrecording --status >/dev/null 2>&1 || exit 1

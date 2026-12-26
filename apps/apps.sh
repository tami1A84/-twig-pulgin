#!/bin/bash
# @twigの8つのアプリとゴーストを、Omarchyのランチャーに並べる。
#   bash apps.sh          並べる
#   bash apps.sh remove   外す（このスクリプトが足したものだけ）
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
icons="$HOME/.local/share/icons/hicolor/256x256/apps"
desktop="$HOME/.local/share/applications"
mark="X-Twig=true"

# 名前|場所|アイコン|ひと言|英字でも探せる言葉
apps=(
  "連絡先|https://contact.atwig.xyz/|twig-contact|つながっている人を、ひとまとめに。|contact;renrakusaki;"
  "メッセージ|https://message.atwig.xyz/|twig-message|会話は、暗号化して届ける。|message;dm;"
  "ポスト|https://post.atwig.xyz/|twig-post|届いた投稿を、手紙のように読む。|post;"
  "リレー|https://relay.atwig.xyz/|twig-relay|自分のリレーを、ひと目で整える。|relay;"
  "カレンダー|https://calendar.atwig.xyz/|twig-calendar|予定を、いつものカレンダーにも並べる。|calendar;"
  "写真|https://photo.atwig.xyz/|twig-photos|写真を、自分の場所に並べる。|photo;shashin;"
  "招待状|https://invitation.atwig.xyz/|twig-invitation|招待状を出して、出欠を集める。|invitation;shotaijo;"
  "絵文字|https://emoji.atwig.xyz/|twig-emoji|自分の絵文字を、つくって使う。|emoji;"
  "ゴースト|https://ghost.atwig.xyz/|twig-ghost|8つのアプリに、声で話しかける。|ghost;"
)

for app in "${apps[@]}"; do
  IFS='|' read -r name url icon line words <<<"$app"
  file="$desktop/$name.desktop"

  # 同じ名前のものがすでにあって、これが足したものでなければ触らない
  if [[ -e $file ]] && ! grep -qxF "$mark" "$file"; then
    echo "そのまま：$name（同じ名前のアプリがすでにあります）"
    continue
  fi

  if [[ ${1:-} == "remove" ]]; then
    rm -f "$file" "$icons/$icon.png"
    echo "外しました：$name"
    continue
  fi

  mkdir -p "$icons"
  cp "$here/icons/$icon.png" "$icons/$icon.png"
  omarchy-webapp-install "$name" "$url" "$icon" >/dev/null
  sed -i "s|^Comment=.*|Comment=$line|" "$file"
  printf 'Keywords=twig;%s\n%s\n' "$words" "$mark" >>"$file"
  echo "並べました：$name"
done

gtk-update-icon-cache "$HOME/.local/share/icons/hicolor" &>/dev/null || true

#!/bin/bash
# @twigの9つのアプリを、キーで開く。もう開いていれば、その窓に移る。
#   bash keys.sh        キーを足す（貼り直しても増えない）
#   bash keys.sh back   足したキーを消す
main() {
  local f="$HOME/.config/hypr/bindings.lua" top='-- @twigのキー ここから' end='-- @twigのキー ここまで' tmp taken i
  [[ -f $f ]] || { echo "止めました：$f がありません。何も変えていません"; return 1; }
  [[ $(grep -cxF -- "$top" "$f") == $(grep -cxF -- "$end" "$f") ]] || { echo "止めました：$f の@twigの印が片方だけです。何も変えていません"; return 1; }

  # いま効いているキー：修飾、キー、キー番号、名前
  binds() {
    hyprctl binds | awk '
      function out() { if (n) print m "|" toupper(k) "|" c "|" d }
      /^bind/ { out(); n = 1; m = k = c = d = ""; next }
      /^\tmodmask: / { m = $2 } /^\tkeycode: / { c = $2 }
      /^\tkey: / { k = $0; sub(/^\tkey: /, "", k); sub(/^.* \+ /, "", k) }
      /^\tdescription: / { d = $0; sub(/^\tdescription: /, "", d) }
      END { out() }'
  }
  others() { awk -v a="$top" -v b="$end" '$0 == a { s = 1 } !s; $0 == b { s = 0 }' "$f"; }

  if [[ ${1:-} != back ]]; then
    [[ -n $(binds) ]] || { echo "止めました：Hyprlandのキーを読めません。何も変えていません"; return 1; }
    taken=$(binds | grep -v '|@twig ' | awk -F'|' '
      BEGIN { split("C54 M58 P33 R27 D40 A38 I31 E26", x, " "); for (i in x) code[substr(x[i], 2)] = substr(x[i], 1, 1) }
      $1 == 72 { k = $2 ~ /^[CMPRDAIE]$/ ? $2 : code[$3]; if (k) print "  Super + Alt + " k "：" ($4 == "" ? "（名前なし）" : $4) }
      $1 == 68 && ($2 == "G" || $3 == 42) && $4 != "ゴースト" { print "  Super + Ctrl + G：" ($4 == "" ? "（名前なし）" : $4) }')
    [[ -z $taken ]] || { printf '止めました：もう使われているキーがあります。何も変えていません\n%s\n' "$taken"; return 1; }
  fi

  tmp=$(mktemp -d) && cp "$f" "$tmp/before" && others >"$tmp/new" || return 1
  if [[ ${1:-} == back ]]; then
    cat "$tmp/new" >"$f"; hyprctl reload >/dev/null; rm -r "$tmp"; echo "@twigのキーを消しました"; return
  fi
  grep -qxF -- "$top" "$f" || cp "$f" "$f.before-twig"
  { echo "$top"; cat <<'LUA'
do
  local function app(keys, name, host)
    o.bind(keys, "@twig " .. name, "omarchy-launch-or-focus-webapp '" .. host .. "\\.atwig\\.xyz__-\\w+' https://" .. host .. ".atwig.xyz/")
  end
  app("SUPER + ALT + C", "連絡先", "contact")
  app("SUPER + ALT + M", "メッセージ", "message")
  app("SUPER + ALT + P", "ポスト", "post")
  app("SUPER + ALT + R", "リレー", "relay")
  app("SUPER + ALT + D", "カレンダー", "calendar")
  app("SUPER + ALT + A", "写真", "photo")
  app("SUPER + ALT + I", "招待状", "invitation")
  app("SUPER + ALT + E", "絵文字", "emoji")
  -- ゴーストのキーが hyprland.lua にあれば、そちらに任せる
  local file = io.open(os.getenv("HOME") .. "/.config/hypr/hyprland.lua")
  local text = file and file:read("*a") or ""
  if file then file:close() end
  if not text:find('\no.bind("SUPER + CTRL + G"', 1, true) then
    -- 隅のゴーストがいれば呼ぶ。いなければ、アプリを開く
    o.bind("SUPER + CTRL + G", "@twig ゴースト", "omarchy-shell atwig.ghost open || omarchy-launch-or-focus-webapp 'ghost\\.atwig\\.xyz__-\\w+' https://ghost.atwig.xyz/")
  end
end
LUA
    echo "$end"; } >>"$tmp/new"
  cat "$tmp/new" >"$f"
  hyprctl reload >/dev/null

  for i in {1..20}; do
    if [[ $(binds | grep -c '^72|[CMPRDAIE]|.*|@twig ') == 8 ]] && binds | grep -q '^68|G|.*ゴースト$'; then
      rm -r "$tmp"; echo "9つのキーを足しました。Super + K で一覧が見られます"; return
    fi
    sleep 0.2
  done
  cat "$tmp/before" >"$f"; hyprctl reload >/dev/null; rm -r "$tmp"
  echo "キーが効かなかったので、元に戻しました"; return 1
}
main "$@"

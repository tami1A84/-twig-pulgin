.pragma library

// 声の会話をする小窓（ghost.atwig.xyz/corner）を、Hyprlandに頼んで出し入れする Lua。
// 小窓とのやり取りは2つだけ：Pauseキーをその窓にだけ送り、窓の題で様子を見る。
//   Ctrl+Pause       呼ぶ。画面のロックを見張っているので、パスキーで開けた鍵を、ロックまで開けておいてよい
//   Ctrl+Alt+Pause   同じ。ただし、ロックを挟んだか、見張りの切れ目があったので、前の鍵は捨ててから
//   Pause            呼ぶ。見張れないので、鍵はいつもどおり1分で消す
//   Shift+Pause      終える
//   Shift+Alt+Pause  画面をロックした。終えて、鍵も捨てる
// 題のことばは、tami1A84/ghost の src/lib/corner.ts と同じにする。

var url = "https://ghost.atwig.xyz/corner"
// 隠しておくところ。Omarchyのスクラッチパッドとは別
var den = "special:atwig-ghost"

var words = {
  "待機": "idle",
  "聞いています": "listening",
  "考えています": "thinking",
  "話しています": "speaking",
  "確認": "ask",
  "操作": "open"
}

// Chromium系のブラウザが、このURLのWebアプリの窓に付ける名前
function isCorner(appId) {
  return /^[a-z-]+-ghost\.atwig\.xyz__corner-/i.test(String(appId || ""))
}

function modeOf(title) {
  var found = String(title || "").match(/ゴースト・(\S+)/)
  return (found && words[found[1]]) || ""
}

// 鍵をロックまで開けて持っているか
function holds(title) {
  return /ゴースト・\S+ 鍵/.test(String(title || ""))
}

// 話すだけなら小さく、確認は読める高さに、パスキーやキーの入力は大きく
function sizeOf(mode) {
  if (mode === "ask") return { w: 380, h: 340 }
  if (mode === "open") return { w: 460, h: 560 }
  return { w: 380, h: 220 }
}

// 小窓を探す。パスキーの確認のような、同じ名前の小さな窓が開いていても、題で見分ける
var find = `local w
  for _, c in ipairs(hl.get_windows()) do
    if c.class:lower():find("ghost.atwig.xyz__corner-", 1, true) and (not w or c.title:find("ゴースト・", 1, true)) then w = c end
  end
  if not w then return end
  local at = "address:" .. w.address`

// 開いたときの決まり。隠したまま読み込み、用意ができてから出す。名前を付けておくと、何度頼んでも1つのまま
function rule() {
  return `hl.window_rule({ name = "atwig-ghost-corner", enabled = true, match = { class = [[^[A-Za-z-]+-ghost\\.atwig\\.xyz__corner-.*$]] },
    float = true, size = { 380, 220 }, workspace = "${den} silent", no_initial_focus = true, suppress_event = "activatefocus" })`
}
// 小窓が出たら、決まりは休ませる。パスキーの確認などの窓まで隠さないように
var ruleOff = 'hl.window_rule({ name = "atwig-ghost-corner", enabled = false })'

// キーは、押してから少しおいて離す（Omarchyの clipboard.lua と同じ形。続けて送ると押したままになることがある）
function key(mods) {
  return `hl.dispatch(hl.dsp.send_key_state({ mods = "${mods}", key = "code:127", state = "down", window = at }))
    hl.timer(function()
      if hl.get_window(at) then hl.dispatch(hl.dsp.send_key_state({ mods = "${mods}", key = "code:127", state = "up", window = at })) end
    end, { timeout = 50, type = "oneshot" })`
}

// place: { monitor, x, y, width, height, edge, side, r, b, w, h, neck }。
// side はぺんぎんのどちら側に出すか（top、left、right）。r と b は、使える範囲の右下から測ったぺんぎんの場所（Walk.js）、
// w と h はその大きさ、neck は顔の高さ、edge は画面の端とのすきま
function put(mode, place) {
  var size = sizeOf(mode)
  var top = place.side === "top"
  var right = top ? `math.max(${place.edge}, math.min(${Math.round(place.r + place.w / 2)} - ww // 2, uw - ww - ${place.edge}))`
    : place.side === "left" ? `${Math.round(place.r + place.w) - 1}` : `${Math.round(place.r) + 1} - ww`
  var bottom = top ? `${Math.round(place.b + place.h) - 1}`
    : `math.max(8, math.min(${Math.round(place.b + place.neck)} - wh // 2, uh - wh - 8))`
  return `local m = hl.get_monitor("${place.monitor}")
  local r = m and m.reserved or {}
  local sw, sh = ${place.width}, ${place.height}
  local uw, uh = sw - (r.left or 0) - (r.right or 0), sh - (r.top or 0) - (r.bottom or 0)
  local ww = math.floor(math.min(${size.w}, uw - ${2 * place.edge}))
  local wh = math.floor(math.min(${size.h}, uh - ${top ? Math.round(place.b + place.h) + 7 : 16}))
  hl.dispatch(hl.dsp.window.resize({ x = ww, y = wh, window = at }))
  hl.dispatch(hl.dsp.window.move({ x = ${place.x} + sw - (r.right or 0) - (${right}) - ww, y = ${place.y} + sh - (r.bottom or 0) - (${bottom}) - wh, window = at }))`
}

// ぺんぎんのそばに出す。どの画面へ移っても付いてくる（pin）。ポインタは動かさない
// call は、呼ぶキーに付ける印（""、"CTRL"、"CTRL ALT"）。null なら呼ばずに出すだけ
function show(mode, place, call) {
  return `function()
  ${find}
  ${ruleOff}
  local before = hl.get_active_window()
  if before and before.address ~= w.address then atwig_ghost_before = before.address end
  if not w.pinned then
    local m = hl.get_monitor("${place.monitor}") or hl.get_active_monitor()
    local here = m and m.active_workspace
    if not here then return end
    hl.dispatch(hl.dsp.window.move({ workspace = here.id > 0 and tostring(here.id) or ("name:" .. here.name), follow = false, window = at }))
    hl.dispatch(hl.dsp.window.float({ action = "on", window = at }))
    hl.dispatch(hl.dsp.window.pin({ action = "on", window = at }))
  end
  ${put(mode, place)}
  local still = hl.get_config("cursor.no_warps")
  if not still then hl.config({ cursor = { no_warps = true } }) end
  pcall(hl.dispatch, hl.dsp.focus({ window = at }))
  if not still then hl.config({ cursor = { no_warps = false } }) end
  ${call !== null ? `atwig_ghost_calling = true
  hl.timer(function()
    if not atwig_ghost_calling or not hl.get_window(at) then return end
    ${key(call)}
  end, { timeout = 120, type = "oneshot" })` : ""}
end`
}

// 出ているあいだに、様子に合わせて大きさだけ変える
function fit(mode, place) {
  return `function()
  ${find}
  if not w.pinned then return end
  ${put(mode, place)}
end`
}

// 隠れている小窓に、画面をロックしたことだけを伝える。ロック中も、このキーは小窓に届く
function lock() {
  return `function()
  atwig_ghost_calling = false
  ${find}
  ${key("SHIFT ALT")}
end`
}

// 終える合図を送ってから隠す。窓は閉じない（鍵を開けなおさずに、次もすぐ話せるように）。
// locked なら、鍵も捨ててもらう。送る前の「呼ぶ」があれば、取り消す
function hide(locked) {
  return `function()
  atwig_ghost_calling = false
  ${find}
  ${key(locked ? "SHIFT ALT" : "SHIFT")}
  hl.timer(function()
    local now = hl.get_window(at)
    if not now then return end
    local active = hl.get_active_window()
    local mine = active and active.address == now.address
    hl.dispatch(hl.dsp.window.pin({ action = "off", window = at }))
    hl.dispatch(hl.dsp.window.move({ workspace = "${den}", follow = false, window = at }))
    local back = mine and atwig_ghost_before and hl.get_window("address:" .. atwig_ghost_before)
    local here = hl.get_active_workspace()
    if back and here and back.workspace and back.workspace.id == here.id then
      local still = hl.get_config("cursor.no_warps")
      if not still then hl.config({ cursor = { no_warps = true } }) end
      pcall(hl.dispatch, hl.dsp.focus({ window = "address:" .. back.address }))
      if not still then hl.config({ cursor = { no_warps = false } }) end
    end
  end, { timeout = 120, type = "oneshot" })
end`
}

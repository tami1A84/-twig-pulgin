.pragma library

// 電脳ぺんぎんの歩き方。どこへ行くか、どこに窓を置くか、小窓をどちら側に出すかを決める。
// 場所は、使える範囲（バーやドックを除いた画面）の右端と下端から、絵の右端と下端までの長さ { r, b } で表す。
// { r: 0, b: 0 } が、いつもの右下の隅。

// 散歩の間隔（分）。歩きっぱなしだと気が散るし、描き直しも続くので、ときどきだけ
function gapMinutes(random) {
  return 3 + random * 3
}

function clamp(value, low, high) {
  return Math.max(low, Math.min(Math.max(low, high), value))
}

// hyprctl monitors の reserved（左、上、右、下）を除いた広さ
function area(width, height, reserved) {
  var r = reserved && reserved.length === 4 ? reserved : [0, 0, 0, 0]
  return { w: width - r[0] - r[2], h: height - r[1] - r[3] }
}

// 散歩の行き先。窓がなければ、着いたところで眠る。窓があれば、使っている人のじゃまにならないよう、少し立ち止まって隅へ帰る。
// 近すぎると歩いた気がしないので、画面の幅の4分の1より遠くへ（far なら半分より遠くへ）
function plan(at, bird, room, busy, far, random) {
  var most = { r: Math.max(0, room.w - bird.w), b: Math.max(0, room.h - bird.h) }
  var least = most.r * (far ? 0.5 : 0.25)
  var to = { r: 0, b: Math.round(random() * most.b) }
  // 左右に取れる分だけを1本につないで、その上の1点を選ぶ
  var right = Math.max(0, at.r - least)
  var left = Math.max(0, most.r - at.r - least)
  var pick = random() * (right + left)
  to.r = Math.round(pick < right ? pick : at.r + least + (pick - right))
  to.r = clamp(to.r, 0, most.r)
  return busy ? [to, { r: 0, b: 0 }] : [to]
}

// 1度に描き直すのは、ぺんぎんのまわりの小さな窓だけにしたい。窓の中を range だけ歩けるので、
// 行き先が遠いときは、まっすぐな道を窓に収まる長さに切る。返すのは次に止まらず通る場所
function reach(at, to, range) {
  var dr = to.r - at.r, db = to.b - at.b
  var part = Math.min(1, range.r / Math.max(1, Math.abs(dr)), range.b / Math.max(1, Math.abs(db)))
  return part === 1 ? { r: to.r, b: to.b } : { r: Math.round(at.r + dr * part), b: Math.round(at.b + db * part) }
}

// at から to まで歩ける窓の置き場所。いまの場所 now のままで足りるなら、動かさない
// （Hyprlandは、レイヤーの窓を動かすたびに画面全体を描き直すので、動かす回数を減らす）
function stage(now, at, to, range, bird, room) {
  function axis(stay, a, b, slack, size, all) {
    var low = Math.min(a, b), high = Math.max(a, b)
    if (low >= stay && high <= stay + slack) return stay
    // 進む先にゆとりを取る
    return Math.round(clamp(b >= a ? low : high - slack, 0, all - size - slack))
  }
  return { r: axis(now.r, at.r, to.r, range.r, bird.w, room.w), b: axis(now.b, at.b, to.b, range.b, bird.h, room.h) }
}

// 1コマぶん進む。着いたら done
function step(at, to, pace) {
  var dr = to.r - at.r, db = to.b - at.b
  var left = Math.hypot(dr, db)
  if (left <= pace) return { r: to.r, b: to.b, done: true }
  return { r: at.r + dr * pace / left, b: at.b + db * pace / left, done: false }
}

// 小窓と吹き出しを出す側。上に need だけ空いていれば上、なければ広く空いている横
function side(at, bird, room, need, width) {
  if (room.h - at.b - bird.h >= need || (at.r === 0 && at.b === 0)) return "top"
  return room.w - at.r - bird.w >= width ? "left" : "right"
}

// 吹き出し（幅 w、高さ h）の置き場所。neck は、横に出すときに高さを合わせる顔の位置（下端から）
function beside(where, at, bird, room, neck, w, h, edge) {
  if (where === "top") return { r: Math.round(clamp(at.r + bird.w / 2 - w / 2, edge, room.w - w - edge)), b: Math.round(at.b + bird.h - 1) }
  return {
    r: Math.round(where === "left" ? at.r + bird.w - 1 : at.r - w + 1),
    b: Math.round(clamp(at.b + neck - h / 2, edge, room.h - h - edge))
  }
}

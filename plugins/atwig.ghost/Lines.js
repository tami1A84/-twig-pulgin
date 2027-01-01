.pragma library

// ゴーストのひとりごと。押さなくても、ときどきこの中から1つ話す。
// ここにある文のほかは話さない。画面や予定を見て話しているようには書かない（見ていないので）。
// id は声のファイルの名前（voice/<id>.wav）。文を変えたら id も新しくする（前の声が、違う文で鳴らないように）。
// from と to は、話してよい時刻（24時間）。なければ、起きているあいだいつでも。
var all = [
  { id: "p01", text: "触角がゆれているときは、だいたい元気です。" },
  { id: "a02", text: "呼びました？　気のせいでした。" },
  { id: "p02", text: "安心してください。目は大きいけど、画面は見えていません。" },
  { id: "p03", text: "ペンギンは飛べません。投稿なら、飛ばせます。" },
  { id: "p04", text: "水、飲みました？　泳げるくらいあると、うれしいですよね。" },
  { id: "p05", text: "肩の力、抜いてみませんか。わたしは肩がないので、いつも抜けてます。" },
  { id: "a07", text: "用がなくても、押していいですよ。" },
  { id: "p06", text: "いま、頭の中が粘土でいっぱいです。たとえ話ではなくて。" },
  { id: "a09", text: "ゴーストなのに、足が2本あります。" },
  { id: "p07", text: "ヒゲペンギンは、4秒の居眠りを1日に1万回するそうです。わたしはまとめて寝ます。" },
  { id: "a11", text: "ちょっとだけ、遠くを見ませんか。20秒でいいので。" },
  { id: "a12", text: "ひとりごとです。お返事はいりません。" },
  { id: "a13", text: "言いかけてやめたこと、あったら聞きますよ。" },
  { id: "p08", text: "ペンギンにも、ひざがあるそうです。わたしのは見あたりません。" },
  { id: "p09", text: "予定が気になったら、聞いてください。ぺたぺた見てきます。" },
  { id: "a16", text: "「はい」と言われるまで、勝手には送りません。そこは堅いんです。" },
  { id: "a17", text: "……いま、寝てませんでしたよ。" },
  { id: "p10", text: "泳ぐと速いんです。ここ、水がないだけで。" },
  { id: "pm1", text: "おはようございます。床、まだ冷たいです。", from: 5, to: 11 },
  { id: "m02", text: "今日の1つめ、何からにします？", from: 5, to: 11 },
  { id: "pn1", text: "お昼、食べました？　わたしは魚の夢を見てました。", from: 12, to: 14 },
  { id: "pe1", text: "もう夕方ですね。足が冷えてきました。", from: 17, to: 19 },
  { id: "py1", text: "そろそろ店じまいにしませんか。わたしは先に目を閉じます。", from: 20, to: 24 },
  { id: "y02", text: "きょうもおつかれさまでした。", from: 20, to: 24 }
]

// 話す時間帯。夜中と早朝は黙っている
var wakes = 9
var sleeps = 22

function awake(hour) {
  return hour >= wakes && hour < sleeps
}

// いま話せるものから1つ。その時刻だけのひとことは、少し選ばれやすくする。最近話したものは避ける。
function pick(hour, recent, random) {
  var fit = all.filter(function(line) {
    return line.from === undefined || (hour >= line.from && hour < line.to)
  })
  var fresh = fit.filter(function(line) { return recent.indexOf(line.id) < 0 })
  var pool = []
  ;(fresh.length > 0 ? fresh : fit).forEach(function(line) {
    pool.push(line)
    if (line.from !== undefined) pool.push(line, line)
  })
  return pool[Math.min(pool.length - 1, Math.floor(random * pool.length))]
}

// 次に話すまで。短いと気が散るので、40分から80分
function gapMinutes(random) {
  return 40 + Math.floor(random * 41)
}

.pragma library

// ゴーストのひとりごと。押さなくても、ときどきこの中から1つ話す。
// ここにある文のほかは話さない。画面や予定を見て話しているようには書かない（見ていないので）。
// id は声のファイルの名前（voice/<id>.wav）。文を変えたら、声も録りなおす。
// from と to は、話してよい時刻（24時間）。なければ、起きているあいだいつでも。
var all = [
  { id: "a01", text: "砂の中って、けっこう静かなんですよ。" },
  { id: "a02", text: "呼びました？　気のせいでした。" },
  { id: "a03", text: "安心してください。頭は砂の中なので、画面は見えていません。" },
  { id: "a04", text: "ダチョウは飛べません。投稿なら、飛ばせます。" },
  { id: "a05", text: "水、飲みました？　首が長いと、のどが気になるんです。" },
  { id: "a06", text: "肩の力、抜いてみませんか。わたしは首ごと抜いてます。" },
  { id: "a07", text: "用がなくても、押していいですよ。" },
  { id: "a08", text: "いま、頭の中が砂でいっぱいです。たとえ話ではなくて。" },
  { id: "a09", text: "ゴーストなのに、足が2本あります。" },
  { id: "a10", text: "ダチョウの目は、脳より大きいそうです。わたしの話ではないと思いたいです。" },
  { id: "a11", text: "ちょっとだけ、遠くを見ませんか。20秒でいいので。" },
  { id: "a12", text: "ひとりごとです。お返事はいりません。" },
  { id: "a13", text: "言いかけてやめたこと、あったら聞きますよ。" },
  { id: "a14", text: "砂に頭を入れるのは、迷信だそうです。わたしは入れてますけど。" },
  { id: "a15", text: "予定が気になったら、聞いてください。首を伸ばして見てきます。" },
  { id: "a16", text: "「はい」と言われるまで、勝手には送りません。そこは堅いんです。" },
  { id: "a17", text: "……いま、寝てませんでしたよ。" },
  { id: "a18", text: "走ると速いんです。ここ、走る場所がないだけで。" },
  { id: "m01", text: "おはようございます。砂、まだ冷たいです。", from: 5, to: 11 },
  { id: "m02", text: "今日の1つめ、何からにします？", from: 5, to: 11 },
  { id: "n01", text: "お昼、食べました？　わたしは砂でした。", from: 12, to: 14 },
  { id: "e01", text: "もう夕方ですね。砂の色が変わってきました。", from: 17, to: 19 },
  { id: "y01", text: "そろそろ店じまいにしませんか。わたしは先に埋まります。", from: 20, to: 24 },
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

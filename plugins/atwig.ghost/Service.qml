import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.Commons
import "Corner.js" as Corner
import "Lines.js" as Lines
import "Walk.js" as Walk

// ゴースト：電脳ぺんぎんが、画面の右下で眠って待つ。ときどき起きて、デスクトップを歩き回る（Walk.js）。
// 押すと目を覚まし、すぐそばに小窓が開いて、その場で声で話せる。もう一度押すと終わる。
// 呼ばなくても、ときどき自分からひとこと話す（Lines.js）。
// 「ねえねえ」と声をかけても呼べる（ear.py）。入れたとき（ghost.sh ear）だけで、いつでも切れる。
//
// 声・サインイン・鍵は Webアプリ（ghost.atwig.xyz/corner）の中にある。
// このプラグインが小窓から知るのは、窓の題（聞いている、話している、鍵を持っている、など）だけ（Corner.js）。
// 待っているあいだは絵が1枚あるだけで、くり返すタイマーもアニメーションもない。
Item {
  id: root

  // omarchy-shell が入れる
  property var shell: null
  readonly property bool locked: !!shell && shell.sessionLocked === true

  readonly property string page: "https://ghost.atwig.xyz/"
  readonly property string pagePattern: "ghost\\.atwig\\.xyz__-\\w+"

  function dispatch(lua) { Hyprland.dispatch(lua) }

  // ── 小窓（声の会話） ──

  // パスキーの確認のような、小窓から開いた窓（parent がある）は数えない
  readonly property var corner: {
    var windows = ToplevelManager.toplevels.values
    for (var i = 0; i < windows.length; i++) if (Corner.isCorner(windows[i].appId) && !windows[i].parent) return windows[i]
    return null
  }
  // 小窓の様子。まだ読み込めていなければ空
  readonly property string mode: corner ? Corner.modeOf(corner.title) : ""

  // 呼ばれているか。小窓が出ているか、出てくるところ
  property bool called: false
  property bool waking: false
  // 呼ばれたときに使っていた画面。終わったら、いつもの画面に戻る
  property var stand: null

  function place() {
    var s = nest.screen
    return { monitor: s.name, x: s.x, y: s.y, width: s.width, height: s.height, edge: edge, side: side, r: at.r, b: at.b, w: tall.w, h: tall.h, neck: neck }
  }

  function focusedScreen() {
    var monitor = Hyprland.focusedMonitor
    for (var i = 0; monitor && i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === monitor.name) return Quickshell.screens[i]
    return null
  }

  function call() {
    if (locked || waking) return
    if (called) return end()
    fall()
    stand = focusedScreen()
    called = true
    if (corner && mode !== "") return Qt.callLater(root.show)
    // はじめてか、閉じられたあと。読み込みが済んで題が付いたら出す（onModeChanged）
    waking = true
    late.restart()
    say("いま行きます。", "", false)
    if (!corner) Quickshell.execDetached(["bash", "-c", 'hyprctl eval "$1" >/dev/null; exec omarchy-launch-webapp "$2"', "atwig-ghost", Corner.rule(), Corner.url])
  }

  function show() {
    waking = false
    late.stop()
    fall()
    dispatch(Corner.show(mode, place(), mode !== "idle" ? null : !guarding ? "" : unbroken ? "CTRL" : "CTRL ALT"))
    if (guarding && mode === "idle") unbroken = true
  }

  function end(locking) {
    called = waking = false
    late.stop()
    rest.stop()
    fall()
    dispatch(Corner.hide(!!locking))
    stand = null
  }

  onModeChanged: {
    if (!called || mode === "") return
    if (waking) return Qt.callLater(root.show)
    dispatch(Corner.fit(mode, place()))
    // 会話が終わって、そのままなら引っ込む。返事を読む間はおく
    if (mode === "idle") rest.restart()
    else rest.stop()
  }
  onCornerChanged: {
    // 小窓を閉じられた
    if (corner || !called || waking) return
    called = false
    rest.stop()
    stand = null
  }
  onLockedChanged: {
    if (!locked) return
    var talking = called
    if (talking) end(true)
    settle()
    forget(!talking)
    fall()
  }

  // ── 鍵（ロックまで、パスキーを1回で済ませる） ──
  // 鍵そのものは小窓の中にあり、ここへは来ない。ここがするのは、画面のロックを見張って、捨てさせること。
  // 捨てたことを題で確かめ、確かめられなければ小窓を閉じる（閉じれば、鍵も消える）。

  // ロックを見張れるか。分からない版の omarchy-shell なら、小窓はいつもどおり1分で鍵を捨てる
  readonly property bool guarding: !!shell && typeof shell.sessionLocked === "boolean"
  // 前に呼んでから、ずっと見張っていて、ロックもなかったか
  property bool unbroken: false

  function forget(tell) {
    // 先に見張りを動かす（unbroken を先に変えると、stale がもう一度ここを呼ぶ）
    seal.tries = 0
    seal.restart()
    unbroken = false
    if (corner && tell) dispatch(Corner.lock())
  }
  Timer {
    id: seal
    property int tries: 0
    interval: 1000
    onTriggered: {
      if (!root.corner || !Corner.holds(root.corner.title)) return
      root.corner.close()
      if (++tries < 10) restart()
    }
  }
  // omarchy-shell を起動しなおすと、見張りが切れる。残っている小窓が鍵を持っていたら、捨てさせる
  readonly property bool stale: !unbroken && !called && !!corner && Corner.holds(corner.title)
  onStaleChanged: if (stale && !seal.running) forget(true)
  Component.onDestruction: if (corner) dispatch(Corner.lock())

  Timer { id: rest; interval: 20000; onTriggered: if (root.called) root.end() }
  Timer {
    id: late
    interval: 20000
    onTriggered: {
      root.waking = false
      // 何が起きているか見えるように、読み込めた分は出す
      if (root.corner) return root.show()
      root.called = false
      root.stand = null
      root.say("うまく起きられませんでした。もう一度押してください。", "", true)
    }
  }

  // ── 耳（「ねえねえ」） ──

  // ghost.sh ear で入れてあれば "on" か "off"。空なら入っていない
  property string earing: ""
  // 聞く用意ができているか
  property bool earReady: false
  // 続けて止まった回数。何度も止まるなら、あきらめて知らせる
  property int earFalls: 0
  readonly property string earHome: Quickshell.env("HOME") + "/.local/share/twig-omarchy/ghost-ear"
  FileView {
    id: earFile
    path: Quickshell.env("HOME") + "/.local/state/twig-omarchy/ghost-ear"
    printErrors: false
    onLoaded: root.earing = text().trim()
  }
  function listenFor(on) {
    if (!earing) return
    earing = on ? "on" : "off"
    earFalls = 0
    earFile.setText(earing + "\n")
  }
  // 会話のあいだとロック中は、マイクを放して休む
  Process {
    id: ear
    running: root.earing === "on" && !root.called && !root.locked && !earRest.running && root.earFalls < 4
    command: [root.earHome + "/venv/bin/python", Qt.resolvedUrl("ear.py").toString().replace(/^file:\/\//, ""), root.earHome + "/model"]
    stdout: SplitParser { onRead: function(word) { root.hear(word.trim()) } }
    onExited: {
      root.earReady = false
      heard.stop()
      if (root.earing !== "on" || root.called || root.locked) return
      // 先に休みに入る（数を先に変えると、すぐ動き直そうとする）
      earRest.restart()
      root.earFalls++
    }
  }
  Timer { id: earRest; interval: 10000 }
  // 目を覚まして、言い終わるのを待っているあいだ
  Timer { id: heard; interval: 6000 }
  function hear(word) {
    if (earing !== "on" || called || locked) return
    if (word === "ready") {
      earReady = true
      earFalls = 0
    } else if (word === "heard") {
      fall()
      heard.restart()
    } else if (word === "call") {
      heard.stop()
      call()
    }
  }

  // ── ひとりごと ──

  // 空なら話す。日付ならその日は黙り、always ならずっと黙る
  property string hushedUntil: ""
  readonly property string hushPath: Quickshell.env("HOME") + "/.local/state/twig-omarchy/ghost-quiet"
  FileView {
    id: hushFile
    path: root.hushPath
    printErrors: false
    onLoaded: root.hushedUntil = text().trim()
  }
  function today() { return Qt.formatDate(new Date(), "yyyy-MM-dd") }
  function isHushed() { return hushedUntil === "always" || hushedUntil === today() }
  function hush(until) {
    hushedUntil = until
    hushFile.setText(until + "\n")
    fall()
  }

  property var recent: []

  // 次に話す時刻まで、1回だけ鳴るタイマー。くり返し見張らない
  Timer { id: next; onTriggered: root.wonder() }
  function plan(minutes) {
    next.interval = minutes * 60000
    next.restart()
  }
  Component.onCompleted: plan(4)

  // 離席しているあいだは話さない
  IdleMonitor { id: away; timeout: 180; respectInhibitors: false }

  function wonder() {
    var hour = new Date().getHours()
    if (isHushed() || !Lines.awake(hour)) return plan(30)
    if (called || locked || away.isIdle || spoken) return plan(10)
    check.running = true
  }
  Process {
    id: check
    command: ["bash", Qt.resolvedUrl("quiet.sh").toString().replace(/^file:\/\//, "")]
    onExited: function(code) {
      if (code !== 0 || root.called || root.spoken || root.locked) return root.plan(10)
      root.mutter()
      root.plan(Lines.gapMinutes(Math.random()))
    }
  }
  function mutter() {
    var line = Lines.pick(new Date().getHours(), recent, Math.random())
    recent = recent.concat([line.id]).slice(-12)
    say(line.text, line.id, true)
  }

  // 吹き出しに出している文。null なら吹き出しはない
  property var spoken: null
  // 声が鳴っているか、文を出している途中。口を動かすあいだ
  readonly property bool talking: !!spoken && (voice.running || (bubble.item && bubble.item.typing))

  function say(text, id, leaves) {
    fall()
    spoken = { text: text, choices: [], leaves: leaves }
    // 録った声があれば鳴らす（voice/<id>.wav）。なければ文だけ
    if (id) {
      voice.command = ["bash", "-c", '[[ -f $1 ]] && exec pw-play "$1"', "atwig-ghost", Quickshell.env("HOME") + "/.local/share/twig-omarchy/ghost-voice/" + id + ".wav"]
      voice.running = true
    }
  }
  function fall() {
    voice.running = false
    spoken = null
  }
  Process { id: voice }
  // 言い終わって少ししたら消える。読んでいる途中（ポインタが上にある）なら待つ
  Timer {
    id: leave
    interval: 7000
    running: !!root.spoken && root.spoken.leaves && !root.talking && !(bubble.item && bubble.item.hovered)
    onTriggered: root.fall()
  }

  function menu() {
    if (called) return
    fall()
    var quiet = isHushed()
    spoken = {
      text: earing === "on" && earFalls >= 4 ? "耳がうまく動いていません。" : quiet ? "いまは黙っています。" : "なんでしょう。",
      leaves: true,
      choices: [{ label: "大きい画面で開く", run: function() { root.fall(); root.openPage() } }].concat(quiet
        ? [{ label: "また話して", run: function() { root.hush(""); root.mutter() } }]
        : [{ label: "今日は静かに", run: function() { root.hush(root.today()) } }, { label: "ずっと静かに", run: function() { root.hush("always") } }]).concat(!earing ? []
        : earing === "on" ? [{ label: "呼びかけを切る", run: function() { root.listenFor(false); root.say("はい。もう聞いていません。", "", true) } }]
        : [{ label: "呼びかけを聞く", run: function() { root.listenFor(true); root.say("耳をすませておきます。", "", true) } }]).concat(Style.reduceMotion ? []
        : roams ? [{ label: "隅にいて", run: function() { root.fall(); root.roam(false) } }]
        : [{ label: "歩いていいよ", run: function() { root.fall(); root.roam(true); root.stroll(false) } }])
    }
  }

  function openPage() {
    Quickshell.execDetached(["omarchy-launch-or-focus-webapp", root.pagePattern, root.page])
  }

  LazyLoader {
    id: bubble
    active: !!root.spoken
    Bubble {
      screen: nest.screen
      spot: Walk.beside(root.side, root.at, root.tall, root.room, root.neck, width, height, root.edge)
      text: root.spoken ? root.spoken.text : ""
      choices: root.spoken ? root.spoken.choices : []
      hushable: !root.waking
      perChar: voice.running ? 120 : 55
      onPressed: if (!root.waking) root.call()
      onHushed: root.hush(root.today())
    }
  }

  // omarchy-shell atwig.ghost <名前>
  IpcHandler {
    target: "atwig.ghost"
    // 呼ぶ。呼ばれているあいだは、終える（Super + Ctrl + G）
    function open(): string { root.call(); return "ok" }
    // いつもの大きい画面で開く
    function page(): string { root.openPage(); return "ok" }
    // いますぐ、ひとりごとを1つ
    function mutter(): string { if (!root.called) root.mutter(); return "ok" }
    // 「ねえねえ」を聞く、聞かない（on / off）。いまの様子だけ知りたいときは status
    function ear(turn: string): string {
      if (!root.earing) return "入っていません（bash ghost.sh ear）"
      if (turn === "on" || turn === "off") root.listenFor(turn === "on")
      else if (turn !== "status") return "on / off / status"
      return root.earing === "off" ? "off" : root.earFalls >= 4 ? "broken" : root.earReady ? "listening" : "resting"
    }
    // 歩き回る、隅にいる（on / off）。now はいますぐ遠くまで散歩に出る。いまの様子だけ知りたいときは status
    function walk(turn: string): string {
      if (turn === "now") return root.stroll(true) ? "ok" : "いまは歩けません"
      if (turn === "on" || turn === "off") root.roam(turn === "on")
      else if (turn !== "status") return "on / off / now / status"
      return root.way.length > 0 ? "walking" : root.roams ? "resting" : "off"
    }
    // 今日は黙る、ずっと黙る、また話す
    function quiet(until: string): string {
      if (["today", "always", "off"].indexOf(until) < 0) return "today / always / off"
      root.hush(until === "today" ? root.today() : until === "always" ? until : "")
      return "ok"
    }
  }

  // ── 散歩 ──
  // 行き先と道は Walk.js が決める。場所は、使える範囲の右下から測る（{ r: 0, b: 0 } が、いつもの隅）

  // 歩き回ってよいか。「隅にいて」と言われたら、また頼まれるまで隅にいる
  property bool roams: true
  FileView {
    id: roamFile
    path: Quickshell.env("HOME") + "/.local/state/twig-omarchy/ghost-walk"
    printErrors: false
    onLoaded: root.roams = text().trim() !== "off"
  }
  function roam(on) {
    roams = on
    roamFile.setText(on ? "on\n" : "off\n")
    if (!on) way = at.r === 0 && at.b === 0 ? [] : [home]
  }

  readonly property var home: ({ r: 0, b: 0 })
  property var at: home
  // これから行くところ。空なら、いまいるところで休む
  property var way: []
  property bool leftward: false
  property int stride: 0

  readonly property var monitor: nest.screen ? Hyprland.monitorFor(nest.screen) : null
  readonly property var room: Walk.area(nest.screen ? nest.screen.width : 0, nest.screen ? nest.screen.height : 0, monitor && monitor.lastIpcObject ? monitor.lastIpcObject.reserved : null)
  // いま見えているワークスペースに、窓があるか
  readonly property bool busy: !!monitor && !!monitor.activeWorkspace && monitor.activeWorkspace.toplevels.values.length > 0

  // 透明な窓は2枚。休むとき用の、ぺんぎんの大きさの窓（nest）と、歩くあいだだけ道に敷く窓（path）。
  // Hyprlandは、置いてある窓を動かすと0.3秒ほどかけてすべらせる。ぺんぎんを載せたまま動かすと、一瞬飛んで見える。
  // だから、動かすのは空の窓だけ。落ち着くのを待ってから、ぺんぎんが立ち止まっているあいだに、同じ場所で載せ替える。
  //   rest     nest に載っている
  //   laying   道に窓を敷いて、落ち着くのを待っている（まだ nest に載っている）
  //   path     path に載っている。歩けるのはこのときだけ
  //   landing  空の nest を足もとへ運んで、落ち着くのを待っている（まだ path に載っている）
  property string stage: "rest"
  property var trail: null
  property var perch: home
  // 載せ替えた直後の少しのあいだは、両方に同じ絵を出しておく。片方だけが先に消えて、ちらつかないように
  readonly property bool onNest: stage === "rest" || stage === "laying" || (seam.running && stage === "path")
  readonly property bool onPath: stage === "path" || stage === "landing" || (seam.running && stage === "rest")
  Timer { id: seam; interval: 150; onTriggered: root.shift() }
  Timer { id: calm; interval: 800; onTriggered: root.shift() }

  function shift() {
    if (seam.running || calm.running) return
    var fits = Walk.holds(trail, at, way, tall)
    if (stage === "laying" && way.length > 0 && fits) {
      stage = "path"
      return seam.restart()
    }
    if (stage === "landing") {
      stage = "rest"
      return seam.restart()
    }
    if (stage === "path") {
      if (way.length > 0 && fits) return
      at = perch = { r: Math.round(at.r), b: Math.round(at.b) }
      stage = "landing"
      return calm.restart()
    }
    // 道の大きさが変わるときも、窓は動かさずに作り直す
    trail = null
    stage = "rest"
    if (way.length === 0) return
    trail = Walk.trail(at, way, tall)
    stage = "laying"
    calm.restart()
  }
  onWayChanged: shift()

  // 話しかけられているあいだは、その場で立ち止まる
  readonly property bool halted: called || !!spoken || heard.running
  readonly property bool walking: way.length > 0 && stage === "path" && !seam.running && !halted && !glance.running && !locked
  onWalkingChanged: if (walking && way[0].r !== at.r) leftward = way[0].r > at.r

  function stroll(far) {
    if (way.length > 0 || halted || locked || Style.reduceMotion) return false
    way = Walk.plan(at, bird, room, busy, far, Math.random)
    return true
  }
  // 見えていないあいだ（ロック、画面の切り替え）に、隅へ戻す
  function settle() {
    seam.stop()
    calm.stop()
    glance.stop()
    stage = "rest"
    trail = null
    at = perch = home
    way = []
  }
  function step() {
    var now = Walk.step(at, way[0], bird.w * 27 / 780)
    at = { r: now.r, b: now.b }
    stride = (stride + 1) % strides
    if (!now.done) return
    stride = 0
    glance.restart()
    way = way.slice(1)
  }
  Timer {
    interval: 62
    repeat: true
    running: root.walking && root.facing === 2
    onTriggered: root.step()
  }
  // 着いたら、少しあたりを見る
  Timer { id: glance; interval: 2500 }

  // 次の散歩まで、1回だけ鳴るタイマー
  Timer {
    id: outing
    interval: Walk.gapMinutes(Math.random()) * 60000
    running: true
    onTriggered: {
      interval = Walk.gapMinutes(Math.random()) * 60000
      restart()
      if (!root.roams || Style.reduceMotion || UPower.onBattery || away.isIdle || root.locked || root.up) return
      Hyprland.refreshMonitors()
      look.running = true
    }
  }
  Process {
    id: look
    command: check.command
    onExited: function(code) { if (code === 0 && root.roams && !root.up) root.stroll(false) }
  }
  // 窓のないところで休んでいて、あとから窓が開いたら、じゃまにならない隅へ帰る
  Timer {
    interval: 4000
    running: root.busy && !root.up && !root.locked && (root.at.r !== 0 || root.at.b !== 0)
    onTriggered: if (Style.reduceMotion) root.settle(); else root.way = [root.home]
  }

  // ── ぺんぎん ──

  readonly property bool up: hovered || linger.running || heard.running || called || !!spoken || way.length > 0 || stage !== "rest" || glance.running

  // 絵（art/penguin.png）のコマ。0が眠る姿、last が立つ姿で、その間が起きる途中。続けて、話す、聞く、横を向く途中、歩く（右向き）
  readonly property int last: 5
  readonly property int chat: 6
  readonly property int listen: 8
  readonly property int aside: 9
  readonly property int pace: 10
  readonly property int strides: 12
  readonly property int count: pace + strides
  readonly property var bird: ({ w: Style.space(104), h: Math.round(Style.space(104) * 251 / 208) })
  // 吹き出しのしっぽの分だけ、絵より高い
  readonly property int tail: Style.space(9)
  // 吹き出しのしっぽまで入れた大きさと、顔の高さ（足もとから）
  readonly property var tall: ({ w: bird.w, h: bird.h + tail })
  readonly property int neck: Math.round(bird.h * 0.62)
  readonly property int edge: Style.space(12)
  // 小窓と吹き出しを、ぺんぎんのどちら側に出すか
  readonly property string side: Walk.side(at, tall, room, 348, 380 + edge)

  // 向き。0が正面、1が横を向く途中、2が横。歩くときだけ横を向く
  property int facing: 0
  Timer {
    interval: 70
    repeat: true
    running: root.shown === root.last && root.facing !== (root.walking ? 2 : 0)
    onTriggered: root.facing += root.walking ? 1 : -1
  }

  readonly property bool hovered: nest.hovered || (path.item !== null && path.item.hovered)
  property int shown: 0
  // 起きているあいだのしぐさ。聞いているあいだは首をかしげ、話すあいだは頭を振る
  property int beat: 0
  readonly property bool chatty: !Style.reduceMotion && (talking || (called && (mode === "speaking" || mode === "thinking")))
  readonly property int pose: {
    if (shown !== last) return shown
    if (facing > 0) return facing === 1 ? aside : pace + stride
    if (chatty) return [last, chat, last, chat + 1][beat % 4]
    return (called && mode === "listening") || heard.running ? listen : last
  }
  readonly property int goal: up ? last : 0

  Timer {
    interval: root.up ? 60 : 70
    repeat: true
    running: root.shown !== root.goal && root.facing === 0
    triggeredOnStart: true
    // 動きを減らす設定では、間のコマを飛ばす。
    onTriggered: root.shown = Style.reduceMotion ? root.goal : root.shown + (root.up ? 1 : -1)
  }
  Timer {
    interval: root.mode === "thinking" && !root.talking ? 420 : 130
    repeat: true
    running: root.chatty && root.shown === root.last
    onTriggered: root.beat++
  }
  Timer { id: linger; interval: 600 }
  function leaveSoon() { linger.restart() }

  Perch {
    id: nest
    ghost: root
    screen: root.stand || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    visible: screen !== null
    onScreenChanged: root.settle()
    box: ({ r: root.perch.r, b: root.perch.b, w: root.tall.w, h: root.tall.h })
    here: root.onNest
  }
  LazyLoader {
    id: path
    active: root.trail !== null
    Perch {
      ghost: root
      screen: nest.screen
      box: root.trail || ({ r: 0, b: 0, w: root.tall.w, h: root.tall.h })
      here: root.onPath
    }
  }

  // ぺんぎんを載せる、透明な窓。載っていないあいだ（here が false）は、何も描かず、何も押せない。
  component Perch: PanelWindow {
    id: win
    required property var ghost
    property var box: ({ r: 0, b: 0, w: 1, h: 1 })
    property bool here: false
    readonly property bool hovered: here && touch.containsMouse

    // キーボードは受け取らない。ふだんは全画面のウィンドウの下。呼ばれているあいだだけ、その上に出る。
    anchors { right: true; bottom: true }
    margins { right: win.box.r; bottom: win.box.b }
    implicitWidth: win.box.w
    implicitHeight: win.box.h
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "atwig-ghost"
    WlrLayershell.layer: win.ghost.called ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // ぺんぎんだけが押せる。ほかは後ろのウィンドウへ通す。
    // （item を渡すだけだと、親ごと動いたときに付いてこないので、場所を渡す）
    mask: Region { x: figure.x + touch.x; y: figure.y + touch.y; width: win.here ? touch.width : 0; height: win.here ? touch.height : 0 }

    Item {
      id: figure
      visible: win.here
      x: Math.round(win.box.r + win.box.w - win.ghost.tall.w - win.ghost.at.r)
      y: Math.round(win.box.b + win.box.h - win.ghost.tall.h - win.ghost.at.b)
      width: win.ghost.tall.w
      height: win.ghost.tall.h

      MouseArea {
        id: touch
        x: Math.round(parent.width * 0.13)
        width: parent.width - x * 2
        y: win.ghost.tail + Math.round(win.ghost.bird.h * (win.ghost.shown === 0 ? 0.22 : 0.05))
        height: parent.height - y
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onExited: win.ghost.leaveSoon()
        onClicked: function(mouse) { mouse.button === Qt.RightButton ? win.ghost.menu() : win.ghost.call() }
      }

      Item {
        y: win.ghost.tail
        width: win.ghost.bird.w
        height: win.ghost.bird.h
        clip: true
        // 横向きのコマは右向きだけなので、左へは裏返す
        transform: Scale { origin.x: win.ghost.bird.w / 2; xScale: win.ghost.facing > 0 && win.ghost.leftward ? -1 : 1 }

        // コマを横に並べた1枚の絵を、コマの幅ずつずらす。
        Image {
          x: -win.ghost.pose * win.ghost.bird.w
          width: win.ghost.count * win.ghost.bird.w
          height: win.ghost.bird.h
          source: Qt.resolvedUrl("art/penguin.png")
          sourceSize.width: Math.ceil(width * win.devicePixelRatio)
          sourceSize.height: Math.ceil(height * win.devicePixelRatio)
          asynchronous: true
        }
      }

      // 吹き出しのしっぽ。小窓にも、ひとりごとの吹き出しにも、同じ場所でつながる
      Item {
        readonly property string side: win.ghost.side
        readonly property int tail: win.ghost.tail
        visible: (!!win.ghost.spoken || (win.ghost.called && !win.ghost.waking)) && win.ghost.shown === win.ghost.last
        x: side === "top" ? Math.round((parent.width - width) / 2) : side === "left" ? 0 : parent.width - width
        y: side === "top" ? 0 : parent.height - win.ghost.neck - Math.round(height / 2)
        width: side === "top" ? tail * 2 : tail
        height: side === "top" ? tail : tail * 2
        clip: true
        Rectangle {
          width: parent.tail * 1.42
          height: width
          x: (parent.side === "left" ? 0 : parent.side === "right" ? parent.width : parent.width / 2) - width / 2
          y: (parent.side === "top" ? 0 : parent.height / 2) - height / 2
          rotation: 45
          color: "#000000"
          border { width: 1; color: Qt.rgba(1, 1, 1, 0.22) }
        }
      }
    }
  }
}

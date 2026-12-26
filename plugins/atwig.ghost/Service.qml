import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "Corner.js" as Corner
import "Lines.js" as Lines

// ゴースト：画面の右下で、ダチョウが地面に頭を入れて待つ。
// 押すと頭を出し、すぐ上に小窓が開いて、その場で声で話せる。もう一度押すと終わる。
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
  // 呼ばれたときにいた画面。終わったら、いつもの画面に戻る
  property var stand: null

  function place() {
    var s = win.screen
    return { monitor: s.name, x: s.x, y: s.y, width: s.width, height: s.height, right: Style.space(12), raise: win.implicitHeight - 1 }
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
  // 頭を上げて、言い終わるのを待っているあいだ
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
  // 声が鳴っているか、文を出している途中。口（首）を動かすあいだ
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
        : [{ label: "呼びかけを聞く", run: function() { root.listenFor(true); root.say("耳をすませておきます。", "", true) } }])
    }
  }

  function openPage() {
    Quickshell.execDetached(["omarchy-launch-or-focus-webapp", root.pagePattern, root.page])
  }

  LazyLoader {
    id: bubble
    active: !!root.spoken
    Bubble {
      screen: win.screen
      lift: win.implicitHeight - 1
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
    // 今日は黙る、ずっと黙る、また話す
    function quiet(until: string): string {
      if (["today", "always", "off"].indexOf(until) < 0) return "today / always / off"
      root.hush(until === "today" ? root.today() : until === "always" ? until : "")
      return "ok"
    }
  }

  // ── ダチョウ ──

  readonly property bool up: touch.containsMouse || linger.running || heard.running || called || !!spoken

  // いま見せているコマ。0が頭を入れた姿、最後が頭を出した姿。
  readonly property int last: 10
  property int shown: 0
  // 頭を出したあとのしぐさ。聞いているあいだは首をかしげ、話すあいだは首を振る
  property int beat: 0
  readonly property bool chatty: !Style.reduceMotion && (talking || (called && (mode === "speaking" || mode === "thinking")))
  readonly property int pose: {
    if (chatty) return [last, last - 1, last - 2, last - 1][beat % 4]
    return called && mode === "listening" ? last - 2 : last
  }
  readonly property int goal: up ? last : 0

  Timer {
    interval: root.up ? 45 : 35
    repeat: true
    running: root.shown !== root.goal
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

  PanelWindow {
    id: win
    screen: root.stand || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    visible: screen !== null

    readonly property int birdHeight: Math.round(implicitWidth * 231 / 280)
    // 吹き出しのしっぽの分だけ、絵より高い
    readonly property int tail: Style.space(9)

    // 頭を出した大きさで固定し、動きは中だけで行う。キーボードは受け取らない。
    // ふだんは全画面のウィンドウの下。呼ばれているあいだだけ、その上に出る。
    anchors { right: true; bottom: true }
    implicitWidth: Style.space(140)
    implicitHeight: birdHeight + tail
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "atwig-ghost"
    WlrLayershell.layer: root.called ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // 見えているところだけが押せる。ほかは後ろのウィンドウへ通す。
    mask: Region { item: touch }

    MouseArea {
      id: touch
      width: win.width
      height: win.height - y
      y: win.tail + (root.shown === 0 ? Math.round(win.birdHeight * 0.46) : 0)
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onExited: linger.restart()
      onClicked: function(mouse) { mouse.button === Qt.RightButton ? root.menu() : root.call() }
    }

    Item {
      y: win.tail
      width: win.width
      height: win.birdHeight
      clip: true

      // 11コマを横に並べた1枚の絵を、コマの幅ずつずらす。
      Image {
        x: -(root.shown === root.last ? root.pose : root.shown) * win.width
        width: (root.last + 1) * win.width
        height: win.birdHeight
        source: Qt.resolvedUrl("art/ostrich.png")
        sourceSize.width: Math.ceil(width * win.devicePixelRatio)
        sourceSize.height: Math.ceil(height * win.devicePixelRatio)
        asynchronous: true
      }
    }

    // 吹き出しのしっぽ。小窓にも、ひとりごとの吹き出しにも、同じ場所でつながる
    Item {
      visible: (!!root.spoken || (root.called && !root.waking)) && root.shown === root.last
      x: Math.round(win.width * 0.34) - width / 2
      width: win.tail * 2
      height: win.tail
      clip: true
      Rectangle {
        width: win.tail * 1.42
        height: width
        x: (parent.width - width) / 2
        y: -height / 2
        rotation: 45
        color: "#000000"
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.22) }
      }
    }
  }
}

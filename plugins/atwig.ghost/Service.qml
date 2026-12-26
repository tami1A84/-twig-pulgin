import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

// ゴースト：画面の右下で、ダチョウが地面に頭を入れて待つ。
// ポインタを重ねると頭を出し、押すとゴーストの画面（Webアプリ）が開く。
//
// ここがするのは、待つことと、開くことだけ。声・サインイン・鍵は Webアプリの中にあり、
// このプラグインは何も読まず、何も保存しない。
// 待っているあいだは絵が1枚あるだけで、くり返すタイマーもアニメーションもない。
// 頭を出し入れするときだけ、粘土のコマ撮りのように11枚の絵を順に見せる。
Item {
  id: root

  readonly property string url: "https://ghost.atwig.xyz/"

  // Chromium系のブラウザが、このURLのWebアプリに付けるウィンドウの名前。
  // もう開いていれば、2つ目を作らずにそこへ移る。
  readonly property string windowPattern: "ghost\\.atwig\\.xyz__-\\w+"

  readonly property bool up: touch.containsMouse || linger.running || calling.running

  // いま見せているコマ。0が頭を入れた姿、最後が頭を出した姿。
  readonly property int last: 10
  property int shown: 0
  readonly property int goal: up ? last : 0

  Timer {
    interval: root.up ? 45 : 35
    repeat: true
    running: root.shown !== root.goal
    triggeredOnStart: true
    // 動きを減らす設定では、間のコマを飛ばす。
    onTriggered: root.shown = Style.reduceMotion ? root.goal : root.shown + (root.up ? 1 : -1)
  }

  function open() {
    // ウィンドウが出る前に続けて押しても、2つ開かない。
    if (calling.running) return
    calling.start()
    Quickshell.execDetached(["omarchy-launch-or-focus-webapp", root.windowPattern, root.url])
  }

  Timer { id: calling; interval: 2500 }
  Timer { id: linger; interval: 600 }

  // omarchy-shell atwig.ghost open
  IpcHandler {
    target: "atwig.ghost"
    function open(): string { root.open(); return "ok" }
  }

  PanelWindow {
    id: win
    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    visible: screen !== null

    // 頭を出した大きさで固定し、動きは中だけで行う。
    // 全画面のウィンドウの下に入り、キーボードは受け取らない。
    anchors { right: true; bottom: true }
    implicitWidth: Style.space(140)
    implicitHeight: Math.round(implicitWidth * 231 / 280)
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "atwig-ghost"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // 見えているところだけが押せる。ほかは後ろのウィンドウへ通す。
    mask: Region { item: touch }

    MouseArea {
      id: touch
      width: win.width
      height: win.height - y
      y: root.shown === 0 ? Math.round(win.height * 0.46) : 0
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onExited: linger.restart()
      onClicked: root.open()
    }

    Item {
      width: win.width
      height: win.height
      clip: true

      // 11コマを横に並べた1枚の絵を、コマの幅ずつずらす。
      Image {
        x: -root.shown * win.width
        width: (root.last + 1) * win.width
        height: win.height
        source: Qt.resolvedUrl("art/ostrich.png")
        sourceSize.width: Math.ceil(width * win.devicePixelRatio)
        sourceSize.height: Math.ceil(height * win.devicePixelRatio)
        asynchronous: true
      }
    }
  }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

// ゴーストが自分で出す吹き出し。ひとりごとと、右クリックのときの選択肢。
// 話しているあいだだけ作られて、終わると窓ごと消える（Service.qml）。声の会話は、ここではなくWebアプリの小窓が出す。
PanelWindow {
  id: bubble

  property string text: ""
  // [{ label, run }] を並べる。空なら文だけ
  property var choices: []
  // 文を1文字ずつ出す。声があるときは、声の長さに合わせる
  property int perChar: 55
  // 置き場所。画面の右下から測る（Walk.js の beside）
  property var spot: ({ r: 0, b: 0 })
  property bool hushable: true
  readonly property bool typing: shown < text.length
  readonly property bool hovered: hover.hovered
  signal pressed()
  signal hushed()

  property int shown: 0
  onTextChanged: shown = Style.reduceMotion ? text.length : 0
  Component.onCompleted: shown = Style.reduceMotion ? text.length : 0

  Timer {
    interval: bubble.perChar
    repeat: true
    running: bubble.typing
    onTriggered: bubble.shown++
  }

  // Webアプリの小窓（src/corner.css）と同じ色。テーマが白でも黒でも、ゴーストの吹き出しは黒
  readonly property color ink: "#ffffff"
  readonly property color quiet: "#a9b3b7"
  readonly property color tint: "#e8f2b8"

  anchors { right: true; bottom: true }
  margins { right: spot.r; bottom: spot.b }
  implicitWidth: card.width
  implicitHeight: card.height
  exclusiveZone: 0
  color: "transparent"
  WlrLayershell.namespace: "atwig-ghost-bubble"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Rectangle {
    id: card
    readonly property int pad: Style.space(14)
    width: Math.min(Style.space(320), Math.max(Style.space(150), Math.ceil(whole.implicitWidth) + pad * 2))
    height: body.implicitHeight + pad * 2
    radius: Style.space(12)
    color: "#000000"
    border { width: 1; color: Qt.rgba(1, 1, 1, 0.22) }

    HoverHandler { id: hover }
    MouseArea {
      anchors.fill: parent
      enabled: bubble.choices.length === 0
      cursorShape: Qt.PointingHandCursor
      onClicked: bubble.pressed()
    }

    // 出しきったときの大きさで、先に場所を取る。1文字ごとに吹き出しが伸び縮みしない
    Text {
      id: whole
      visible: false
      text: bubble.text
      font: line.font
    }

    Column {
      id: body
      x: card.pad
      y: card.pad
      width: card.width - card.pad * 2
      spacing: Style.space(8)

      Item {
        width: parent.width
        height: room.implicitHeight
        Text { id: room; width: parent.width; visible: false; text: bubble.text; font: line.font; wrapMode: line.wrapMode; lineHeight: line.lineHeight }
        Text {
          id: line
          width: parent.width
          text: bubble.text.slice(0, bubble.shown)
          textFormat: Text.PlainText
          color: bubble.ink
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.title
          wrapMode: Text.WrapAnywhere
          lineHeight: 1.25
        }
      }

      Repeater {
        model: bubble.choices
        Text {
          required property var modelData
          text: modelData.label
          color: tap.containsMouse ? bubble.ink : bubble.tint
          font: line.font
          MouseArea {
            id: tap
            anchors.fill: parent
            anchors.margins: -Style.space(3)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: modelData.run()
          }
        }
      }

      Text {
        visible: bubble.hushable && bubble.choices.length === 0
        text: "しーっ"
        color: hush.containsMouse ? bubble.ink : bubble.quiet
        font.family: Style.font.menuFamily
        font.pixelSize: Style.font.body
        MouseArea {
          id: hush
          anchors.fill: parent
          anchors.margins: -Style.space(4)
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: bubble.hushed()
        }
      }
    }
  }
}

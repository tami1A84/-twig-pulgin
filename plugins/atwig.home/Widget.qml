import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// @twig：バーのワードマーク。押すと、8つのアプリが家族の順に並び、下の帯にゴーストがいる。
// 右クリックは Omarchy のメニュー（SUPER + SPACE と同じ）。
//
// 待っているあいだは絵が1枚あるだけ。タイマーも通信もなく、何も読まず、何も保存しない。
Panel {
  id: root
  moduleName: "atwig.home"
  ipcTarget: "atwig.home"   // omarchy-shell atwig.home toggle

  // 順番は .ghost/foundation.family。入れ替えない。最後のゴーストだけ、別の帯に置く。
  readonly property var apps: [
    { name: "連絡先", icon: "contact", host: "contact" },
    { name: "メッセージ", icon: "message", host: "message" },
    { name: "ポスト", icon: "post", host: "post" },
    { name: "リレー", icon: "relay", host: "relay" },
    { name: "カレンダー", icon: "calendar", host: "calendar" },
    { name: "写真", icon: "photos", host: "photo" },
    { name: "招待状", icon: "invitation", host: "invitation" },
    { name: "絵文字", icon: "emoji", host: "emoji" },
    { name: "ゴースト", icon: "ghost", host: "ghost" }
  ]
  readonly property int columns: 4
  readonly property int ghostIndex: apps.length - 1

  // キーボードで選んでいる場所。使い始めるまでは出さない。
  property int cursor: -1
  onOpenedChanged: cursor = -1

  // もう開いていれば、2つ目を作らずにそこへ移る。
  function launch(index) {
    var app = apps[index]
    if (!app) return
    close()
    Quickshell.execDetached(["omarchy-launch-or-focus-webapp", app.host + "\\.atwig\\.xyz__-\\w+", "https://" + app.host + ".atwig.xyz/"])
  }

  function move(dx, dy) {
    if (cursor < 0) { cursor = 0; return }
    if (dx !== 0) { cursor = Math.max(0, Math.min(ghostIndex, cursor + dx)); return }
    if (dy > 0) cursor = cursor + columns < ghostIndex ? cursor + columns : ghostIndex
    else if (cursor === ghostIndex) cursor = ghostIndex - columns
    else if (cursor >= columns) cursor -= columns
  }

  function omarchyMenu() {
    close()
    Quickshell.execDetached(["omarchy-menu", "toggle", "root"])
  }

  // 文字が明るければ地は暗い。ワードマークの5色も、地に合わせて選ぶ。
  readonly property bool onDark: barForeground.hslLightness > 0.5

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.bar && root.bar.vertical ? -1 : mark.width + Style.space(20)
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.omarchyMenu()
      else root.toggle()
    }

    Image {
      id: mark
      anchors.centerIn: parent
      height: root.bar && root.bar.vertical ? Math.round(width / 3) : Style.space(14)
      width: root.bar && root.bar.vertical ? root.bar.barSize - Style.space(4) : Math.round(height * 3)
      sourceSize: Qt.size(width * 2, height * 2)
      fillMode: Image.PreserveAspectFit
      source: Qt.resolvedUrl(root.onDark ? "mark-dark.svg" : "mark-light.svg")
      scale: button.pressScale
      smooth: true
      Accessible.name: "@twig"
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(392))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keys
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) { root.move(dx, dy) }
      onActivateRequested: if (root.cursor >= 0) root.launch(root.cursor)
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        width: parent.width
        spacing: Style.space(12)

        Grid {
          columns: root.columns
          width: parent.width

          Repeater {
            model: root.ghostIndex

            Item {
              id: cell
              required property int index
              readonly property var app: root.apps[index]
              width: Math.floor(column.width / root.columns)
              height: Style.space(100)

              Rectangle {
                anchors.fill: parent
                radius: Style.cornerRadius
                color: Commons.Color.popups.text
                opacity: root.cursor === cell.index ? 0.10 : (touch.containsMouse ? 0.05 : 0)
              }

              Column {
                anchors.centerIn: parent
                spacing: Style.space(8)
                scale: touch.pressed ? 0.97 : 1

                Behavior on scale {
                  NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
                }

                Image {
                  anchors.horizontalCenter: parent.horizontalCenter
                  width: Style.space(56)
                  height: width
                  sourceSize: Qt.size(144, 144)
                  asynchronous: true
                  smooth: true
                  mipmap: true
                  source: Qt.resolvedUrl("icons/" + cell.app.icon + ".png")
                }

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  textFormat: Text.PlainText
                  text: cell.app.name
                  color: Commons.Color.popups.text
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body
                }
              }

              MouseArea {
                id: touch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launch(cell.index)
              }
            }
          }
        }

        // ゴーストの舞台。黒い地は、明るい版でも変わらない。
        Rectangle {
          width: parent.width
          height: Style.space(76)
          radius: Style.cornerRadius
          color: "#000000"
          border.width: 1
          border.color: root.cursor === root.ghostIndex ? "#FFFFFF" : Qt.rgba(1, 1, 1, ghostTouch.containsMouse ? 0.4 : 0.14)

          Row {
            anchors.verticalCenter: parent.verticalCenter
            x: Style.space(16)
            spacing: Style.space(14)
            scale: ghostTouch.pressed ? 0.97 : 1

            Behavior on scale {
              NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
            }

            Image {
              width: Style.space(48)
              height: width
              sourceSize: Qt.size(144, 144)
              asynchronous: true
              smooth: true
              mipmap: true
              source: Qt.resolvedUrl("icons/ghost.png")
            }

            Column {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(4)

              Text {
                textFormat: Text.PlainText
                text: "ゴースト"
                color: "#FFFFFF"
                font.family: Style.font.family
                font.pixelSize: Style.font.subtitle
                font.bold: true
              }
              Text {
                textFormat: Text.PlainText
                text: "8つのアプリに、声で話しかける。"
                color: "#A9B3B7"
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }
            }
          }

          MouseArea {
            id: ghostTouch
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.launch(root.ghostIndex)
          }
        }
      }
    }
  }
}

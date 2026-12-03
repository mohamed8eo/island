import QtQuick
import QtQuick.Layouts
import "../../components"

// One playing app in the Sound card: mute, its own volume, and a one-click
// return to 100%. `app` is a plain value from AppAudio, never a live Pipewire
// node, so a stream disappearing can't pull the row out from under a click.
Item {
  id: row
  required property var center
  required property var app
  readonly property var audio: row.center.host.appAudio

  Layout.fillWidth: true
  Layout.preferredHeight: 30

  RowLayout {
    anchors.fill: parent
    spacing: 8

    Rectangle {
      Layout.preferredWidth: 22
      Layout.preferredHeight: 22
      radius: 11
      color: muteTip.hovered || muteMouse.pressed ? row.center.well : "transparent"
      Tooltip { id: muteTip; theme: row.center.host.theme; text: row.app.muted ? "Unmute" : "Mute" }
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: row.app.muted || row.app.volume <= 0 ? "󰖁" : "󰕾"
        color: row.app.muted ? row.center.host.theme.system.red : row.center.textMuted
        font.family: row.center.iconFont
        font.pixelSize: row.center.host.theme.px(14)
      }
      MouseArea {
        id: muteMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.audio.setMuted(row.app.index, !row.app.muted)
      }
    }

    Text {
      textFormat: Text.PlainText
      Layout.fillWidth: true
      Layout.maximumWidth: 180
      text: row.app.name
      elide: Text.ElideRight
      color: row.center.text
      font.family: row.center.host.theme.textFontFamily
      font.letterSpacing: row.center.host.theme.tracking(row.center.host.theme.textFontFamily, row.center.host.theme.size.footnote)
      font.pixelSize: row.center.host.theme.size.footnote
    }

    Text {
      textFormat: Text.PlainText
      Layout.preferredWidth: 36
      horizontalAlignment: Text.AlignRight
      text: Math.round(row.app.volume * 100) + "%"
      color: row.center.textMuted
      font.family: row.center.host.theme.textFontFamily
      font.features: { "tnum": 1 }
      font.pixelSize: row.center.host.theme.size.footnote
    }

    CcSlider {
      center: row.center
      Layout.fillWidth: false
      Layout.preferredWidth: 110
      Layout.preferredHeight: 30
      // Same ceiling as the parent Sound slider (150% when overdrive is on),
      // so a stream above 100% can be shown and adjusted instead of being
      // clamped to 100% while it actually plays louder.
      max: row.center.host.volumeMax
      value: row.app.volume
      onMoved: function(v) { row.audio.setVolume(row.app.index, v) }
    }

    Rectangle {
      Layout.preferredWidth: 40
      Layout.preferredHeight: 22
      radius: 8
      color: resetTip.hovered || resetMouse.pressed ? row.center.well : "transparent"
      Tooltip { id: resetTip; theme: row.center.host.theme; text: "Reset this app to 100%" }
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "100%"
        color: row.center.textMuted
        font.family: row.center.host.theme.textFontFamily
        font.features: { "tnum": 1 }
        font.pixelSize: row.center.host.theme.size.footnote
      }
      MouseArea {
        id: resetMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.audio.reset(row.app.index)
      }
    }
  }
}

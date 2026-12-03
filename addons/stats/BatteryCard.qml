pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../components"

// Battery health, as the other Stats cards show it: the capacity left of the
// design capacity on the ring, with cycles and capacities underneath.
Card {
  id: card
  property var battery: null
  property int padding: 14

  readonly property bool present: !!card.battery
  readonly property real health: card.battery && card.battery.health !== null ? card.battery.health : 0
  readonly property color statusColor: !card.present ? card.view.host.theme.system.gray
    : card.health >= 80 ? card.view.host.theme.system.green
    : card.health >= 60 ? card.view.host.theme.system.yellow
    : card.view.host.theme.system.red
  readonly property string status: !card.present ? "No battery"
    : card.health >= 80 ? "Good" : card.health >= 60 ? "Fair" : "Poor"

  readonly property var rows: !card.present ? [] : [
    { label: "Cycles", value: card.battery.cycles !== null ? String(card.battery.cycles) : "—" },
    { label: "Capacity", value: card.battery.full + " / " + card.battery.design + " Wh" }
  ]

  flat: true
  implicitHeight: body.implicitHeight + 2 * card.padding

  ColumnLayout {
    id: body
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: card.padding
    spacing: 12

    RowLayout {
      Layout.fillWidth: true
      Layout.minimumHeight: 22
      spacing: 8
      Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        text: "Battery"
        elide: Text.ElideRight
        color: card.view.text
        font.family: card.view.host.theme.textFontFamily
        font.letterSpacing: card.view.host.theme.tracking(card.view.host.theme.textFontFamily, card.view.detailFontSize)
        font.pixelSize: card.view.detailFontSize
        font.weight: Font.DemiBold
      }
      Rectangle {
        visible: card.status !== ""
        Layout.preferredHeight: 20
        Layout.preferredWidth: statusRow.implicitWidth + 16
        radius: 10
        color: card.view.host.theme.withAlpha(card.statusColor, 0.16)
        Row {
          id: statusRow
          anchors.centerIn: parent
          spacing: 5
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: card.statusColor
          }
          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: card.status
            color: card.statusColor
            font.family: card.view.host.theme.textFontFamily
            font.letterSpacing: card.view.host.theme.tracking(card.view.host.theme.textFontFamily, card.view.detailCaptionFontSize)
            font.pixelSize: card.view.detailCaptionFontSize
            font.weight: Font.DemiBold
          }
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 16
      Ring {
        view: card.view
        value: card.health
        color: card.statusColor
        thickness: 8
        text: card.present ? Math.round(card.health) + "%" : "—"
        caption: "of design"
        Layout.preferredWidth: 78
        Layout.preferredHeight: 78
      }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 0
        Repeater {
          model: card.rows.length
          delegate: Item {
            id: figure
            required property int index
            readonly property var modelData: card.rows[index] || ({})
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            Text {
              textFormat: Text.PlainText
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              text: figure.modelData.label
              color: card.view.host.theme.withAlpha(card.view.text, 0.85)
              font.family: card.view.host.theme.textFontFamily
              font.letterSpacing: card.view.host.theme.tracking(card.view.host.theme.textFontFamily, card.view.detailFontSize)
              font.features: { "tnum": 1 }
              font.pixelSize: card.view.detailFontSize
            }
            Text {
              textFormat: Text.PlainText
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: figure.modelData.value
              color: figure.modelData.color || card.view.text
              font.family: card.view.host.theme.textFontFamily
              font.letterSpacing: card.view.host.theme.tracking(card.view.host.theme.textFontFamily, card.view.detailFontSize)
              font.pixelSize: card.view.detailFontSize
              font.features: { "tnum": 1 }
            }
          }
        }
      }
    }
  }
}

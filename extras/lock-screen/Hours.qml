import QtQuick
import QtQuick.Effects

// The time in the wordmark's letters, the minute filling up under it, the date.
Item {
  id: hours
  // The storm whose colours and light it takes; null is fine.
  property var storm: null
  property bool running: true
  property color accent: "#63ad59"
  property color foreground: "#d0dccb"
  property var locale: Qt.locale()
  property string fontFamily: "JetBrainsMono Nerd Font"
  readonly property color gold: storm ? storm.gold : "#ffd98a"
  readonly property real lit: storm ? Math.max(storm.divine, storm.blaze) : 0
  readonly property color tone: Qt.tint(accent, Qt.alpha(gold, lit))
  width: digits.width
  height: digits.height + 60

  // Its own soft light, which keeps it readable in front of the rain.
  PixelClock {
    id: digits
    text: Qt.formatTime(clock.now, "HH:mm")
    bands: hours.storm ? hours.storm.bands : [hours.accent, hours.accent, hours.accent, hours.accent, hours.accent]
    lit: hours.lit
    gold: hours.gold
    beat: 0.45 + 0.55 * Math.pow(Math.cos((hours.storm ? hours.storm.age : 0) * Math.PI / 2), 2)
    layer.enabled: true
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: hours.tone
      shadowOpacity: 0.75
      shadowBlur: 1
      shadowHorizontalOffset: 0
      shadowVerticalOffset: 0
      blurMax: 40
    }
  }

  // The minute filling up.
  Rectangle {
    id: minute
    y: digits.height + 18
    width: parent.width
    height: 2
    color: Qt.alpha(hours.tone, 0.22)
    Rectangle {
      width: parent.width * clock.now.getSeconds() / 59
      height: 2
      color: hours.tone
      Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
      Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        rotation: 45
        color: Qt.lighter(hours.tone, 1.4)
      }
    }
  }
  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    y: minute.y + 16
    text: clock.now.toLocaleDateString(hours.locale, "dddd d MMMM").toLocaleUpperCase()
    textFormat: Text.PlainText
    font.family: hours.fontFamily
    font.pixelSize: 16
    font.letterSpacing: 5
    color: hours.foreground
    opacity: 0.9
  }

  Timer {
    id: clock
    property date now: new Date()
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: hours.visible && hours.running
    onTriggered: now = new Date()
  }
}

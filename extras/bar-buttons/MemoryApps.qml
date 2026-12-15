import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The applications using the most memory, each with a button to end it.
Column {
  id: root

  required property var strings
  // Measured only while this is looked at.
  property bool active: false
  // Memory in use overall, in bytes, to show what the applications don't explain.
  property real used: 0

  property var apps: []
  property bool loaded: false
  // What is happening to an application, by id: "confirm", "closing", "stuck",
  // "confirmForce" or "forcing". Missing: nothing.
  property var steps: ({})

  readonly property string helper: Qt.resolvedUrl("apps.py").toString().replace(/^file:\/\//, "")
  readonly property int rows: 6
  readonly property real rowHeight: Style.space(38)
  readonly property var listed: apps.slice(0, rows)
  readonly property real rest: {
    var sum = 0
    for (var i = 0; i < listed.length; i++) sum += listed[i].bytes
    return Math.max(0, used - sum)
  }

  spacing: Style.space(10)

  function size(bytes) {
    return bytes >= 1073741824
      ? strings.t("gigabytes").arg(Commons.I18n.formatNumber(bytes / 1073741824, 1))
      : strings.t("megabytesPlain").arg(Commons.I18n.formatNumber(Math.round(bytes / 1048576)))
  }

  function entryFor(app) {
    var ready = DesktopEntries.applications.values.length
    return app.appId ? DesktopEntries.heuristicLookup(app.appId) : null
  }

  function setStep(id, step) {
    var next = Object.assign({}, steps)
    if (step) next[id] = step
    else delete next[id]
    steps = next
  }

  function take(text) {
    var fresh
    try { fresh = JSON.parse(text) } catch (error) { return }
    if (!Array.isArray(fresh)) return
    // Rows keep their place under the pointer, so a click can't land on another
    // application than the one aimed at.
    if (hover.hovered) {
      var before = apps.map(function(app) { return app.id })
      fresh.sort(function(a, b) {
        var i = before.indexOf(a.id), j = before.indexOf(b.id)
        return (i < 0 ? 99 : i) - (j < 0 ? 99 : j)
      })
    }
    apps = fresh
    loaded = true
    var kept = {}
    for (var k = 0; k < fresh.length; k++)
      if (steps[fresh[k].id]) kept[fresh[k].id] = steps[fresh[k].id]
    steps = kept
  }

  function press(app) {
    var step = steps[app.id]
    if (!step || step === "stuck") {
      setStep(app.id, step ? "confirmForce" : "confirm")
      confirmTimer.restart()
    } else if (step === "confirm") {
      setStep(app.id, "closing")
      Quickshell.execDetached(["python3", helper, "close", app.id])
      closingTimer.restart()
    } else if (step === "confirmForce") {
      setStep(app.id, "forcing")
      Quickshell.execDetached(["python3", helper, "force", app.id])
      closingTimer.restart()
    }
  }

  function replaceSteps(changes) {
    var next = {}
    for (var id in steps) {
      var step = changes[steps[id]] === undefined ? steps[id] : changes[steps[id]]
      if (step) next[id] = step
    }
    steps = next
  }

  onActiveChanged: if (!active) { steps = ({}); confirmTimer.stop(); closingTimer.stop() }

  HoverHandler { id: hover }

  Process {
    id: lister
    command: ["python3", root.helper, "list"]
    stdout: StdioCollector { onStreamFinished: root.take(text) }
  }

  Timer {
    interval: 2000
    running: root.active
    repeat: true
    triggeredOnStart: true
    onTriggered: lister.running = true
  }

  // An unanswered question goes away.
  Timer {
    id: confirmTimer
    interval: 5000
    onTriggered: root.replaceSteps({ confirm: "", confirmForce: "stuck" })
  }

  // Still listed by now: it is asking about unsaved work, or not responding.
  Timer {
    id: closingTimer
    interval: 6000
    onTriggered: root.replaceSteps({ closing: "stuck", forcing: "stuck" })
  }

  // Always as tall as a full list: the card would stretch its picture while
  // resizing, and the buttons would move under the pointer.
  Column {
    width: parent.width
    height: root.rows * root.rowHeight + (root.rows - 1) * spacing
    spacing: Style.space(6)

    Repeater {
      model: root.listed.length

      Item {
        id: line
        required property int index
        readonly property var app: root.listed[index] || ({ id: "", name: "", appId: "", title: "", windows: 0, bytes: 0 })
        readonly property var entry: root.entryFor(app)
        readonly property string step: root.steps[app.id] || ""
        width: root.width
        height: root.rowHeight

        Image {
          id: picture
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(24)
          height: width
          sourceSize: Qt.size(48, 48)
          source: (line.entry && line.entry.icon ? Quickshell.iconPath(line.entry.icon, true) : "")
            || Quickshell.iconPath("application-x-executable", true)
        }

        Column {
          id: labels
          anchors.left: picture.right
          anchors.leftMargin: Style.space(10)
          anchors.right: amount.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter

          Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            text: line.entry ? line.entry.name : line.app.name
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            text: line.step === "confirmForce" ? root.strings.t("unsaved")
              : line.step === "stuck" ? root.strings.t("stuck")
              : line.app.windows === 0 ? root.strings.t("background")
              : line.app.windows === 1 ? line.app.title
              : root.strings.tn("windows", line.app.windows).arg(Commons.I18n.formatNumber(line.app.windows))
            color: line.step === "confirmForce" ? Commons.Color.urgent : Commons.Color.popups.text
            opacity: line.step === "confirmForce" ? 1 : 0.6
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }

        Text {
          id: amount
          textFormat: Text.PlainText
          anchors.right: end.left
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          text: root.size(line.app.bytes)
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Button {
          id: end
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(96)
          bordered: true
          enabled: line.step !== "closing" && line.step !== "forcing"
          opacity: enabled ? 1 : 0.5
          fontSize: Style.font.bodySmall
          verticalPadding: Style.space(4)
          horizontalPadding: Style.space(6)
          foreground: line.step === "" || !enabled ? Commons.Color.popups.text : Commons.Color.urgent
          text: root.strings.t(line.step === "" ? "end"
            : line.step === "stuck" ? "force"
            : enabled ? "confirm" : "ending")
          onClicked: root.press(line.app)
        }
      }
    }

    Text {
      textFormat: Text.PlainText
      visible: root.listed.length === 0
      text: root.strings.t(root.loaded ? "noApps" : "measuring")
      color: Commons.Color.popups.text
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }

  Text {
    textFormat: Text.PlainText
    width: parent.width
    opacity: root.loaded ? 0.6 : 0
    text: root.strings.t("rest").arg(root.size(root.rest))
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Message.js" as Message

// A star that opens the wall of animated terminals (~/.local/bin/rice), goes to
// it, or closes it.
BarWidget {
  id: root
  moduleName: "itsnotjalan.star"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // The workspace the wall is on, followed live from Hyprland's windows.
  readonly property var wallTiles: Hyprland.toplevels.values.filter(function(window) {
    var appId = window.wayland ? window.wayland.appId : ""
    return String(appId || "").indexOf("rice-") === 0
  })
  readonly property int wallWorkspace: {
    for (var i = 0; i < wallTiles.length; i++) {
      var workspace = wallTiles[i].workspace
      if (workspace && workspace.id > 0) return workspace.id
    }
    return -1
  }
  property bool wallOpen: wallTiles.length > 0
  property bool wallHere: wallOpen && Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === wallWorkspace
  property bool opening: opener.running

  property bool cancelled: false
  property bool closeAgain: false
  property double lastClick: 0

  function rice(args) {
    return ["env", "-u", "MALLOC_CONF", "bash", Quickshell.env("HOME") + "/.local/bin/rice"].concat(args)
  }

  function click() {
    // The second half of a double click would undo the first.
    var now = Date.now()
    var again = now - lastClick < Qt.styleHints.mouseDoubleClickInterval
    lastClick = now
    if (again || opener.running || closer.running) return

    if (!wallOpen) {
      cancelled = false
      opener.running = true
    } else if (wallHere || wallWorkspace < 0) {
      closeWall()
    } else {
      Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + wallWorkspace + "\" })")
    }
  }

  function closeWall() {
    if (closer.running) return
    if (opener.running) {
      // Stop adding terminals first; the opener closes the wall as it ends.
      cancelled = true
      opener.running = false
    } else if (wallOpen) {
      closeAgain = true
      closer.running = true
    }
  }

  function opened(exitCode) {
    if (cancelled) {
      closeAgain = true
      closer.running = true
    } else if (exitCode !== 0) {
      explain(output.text || errors.text)
    }
  }

  function closed() {
    // A terminal that was still starting can turn up after the others closed.
    if (closeAgain && wallOpen) {
      closeAgain = false
      closer.running = true
    }
  }

  function explain(message) {
    // The card shows two lines under its title: one for each command.
    var commands = Message.installCommands(Message.missing(message))
    if (commands.length > 0)
      notify(strings.t("missingTitle"), commands.join("\n"))
    else
      notify(strings.t("failedTitle"), strings.t("failed").arg(Message.plain(message) || "?"))
  }

  // Each text is one argument; no shell reads it.
  function notify(title, body) {
    Util.execArgv(["omarchy-notification-send", "-g", "󰫢", "-u", "normal", "-t", "20000", title, body])
  }

  Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }

  Process {
    id: opener
    command: root.rice([])
    stdout: StdioCollector { id: output }
    stderr: StdioCollector { id: errors }
    // Deferred: the process still reports running while it signals exit.
    onExited: function(exitCode) { Qt.callLater(root.opened, exitCode) }
  }

  Process {
    id: closer
    command: root.rice(["stop"])
    onExited: Qt.callLater(root.closed)
  }

  // A double click falls through a widget to the bar, which changes its
  // background. This one, under the button, stops it.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton
    onDoubleClicked: function(mouse) { mouse.accepted = true }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.wallOpen ? "󰫢" : "󰫣"
    tooltipText: strings.t(root.opening ? "opening" : !root.wallOpen ? "open" : root.wallHere ? "close" : "go")
    // The bar copies the text as the pointer arrives; keep one on show current.
    onTooltipTextChanged: {
      if (root.bar && root.bar.tooltipShown && root.bar.tooltipTarget === button) root.bar.showTooltip(button, tooltipText)
    }

    // A quarter turn looks the same on a four-pointed star, so it twinkles as
    // the wall opens or closes and rests upright.
    textRotation: root.wallOpen ? 90 : 0
    Behavior on textRotation {
      NumberAnimation { duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.closeWall()
      else if (mouseButton === Qt.LeftButton) root.click()
    }
  }
}

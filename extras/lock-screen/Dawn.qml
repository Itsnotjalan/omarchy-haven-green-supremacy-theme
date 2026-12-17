import QtQuick
import Quickshell
import Quickshell.Wayland

// The light that clears as the desktop comes back. It waits under the lock, which
// hides it, so that it is there on the first frame after the unlock. Clicks and
// keys go through it.
Variants {
  id: dawn
  property bool clearing: false
  model: Quickshell.screens

  PanelWindow {
    id: window
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hgs-lock-dawn"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
      anchors.fill: parent
      gradient: Gradient {
        GradientStop { position: 0; color: "#fffaf0" }
        GradientStop { position: 1; color: "#ffe2a0" }
      }
      opacity: 0.92
      NumberAnimation on opacity { running: dawn.clearing; to: 0; duration: 600; easing.type: Easing.OutQuad }
    }
  }
}

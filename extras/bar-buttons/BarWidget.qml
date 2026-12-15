import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Stats.js" as Stats

BarWidget {
  id: root
  moduleName: "itsnotjalan.system-stats"
  implicitWidth: vertical ? Math.max(memoryButton.implicitWidth, button.implicitWidth)
    : memoryButton.implicitWidth + split + button.implicitWidth
  implicitHeight: vertical ? memoryButton.implicitHeight + split + button.implicitHeight : button.implicitHeight
  // The gap that sets the memory apart, with a thin line in it.
  readonly property real split: Style.space(5)

  // What the bar underlines while the popup is open: the side it belongs to.
  readonly property Item openPanelIndicatorItem: underlined
  Item {
    id: underlined
    readonly property Item side: root.showApps ? memoryButton : button
    readonly property Item content: root.showApps ? memoryReading : row
    // The bar's line is 55% as long as the item it is given; this one is sized
    // for the line to run from the first icon to the last number.
    width: content.width / 0.55
    height: content.height / 0.55
    x: side.x + (side.width - width) / 2
    y: side.y + (side.height - height) / 2
  }

  // Percentages; -1 while unknown.
  property int cpu: -1
  property int gpu: -1
  property int ram: -1
  property int ssd: -1
  property int wifi: -1
  property var ramBytes: null
  property var ssdBytes: null
  property real downRate: 0
  property real upRate: 0

  // Seconds between readings, seconds that CPU, GPU and traffic are averaged
  // over, and the share from which a value turns urgent. All can be set in
  // shell.json with `omarchy bar set`.
  readonly property int interval: Math.max(1, Number(setting("interval", 2)) || 2)
  readonly property int average: Math.max(interval, Number(setting("average", 10)) || 10)
  readonly property int alertAt: Number(setting("alertAt", 90)) || 90

  property string gpuPath: ""
  // Counter readings spanning the averaged time, oldest first.
  property var readings: []
  // The last minute, one sample per reading, for the curves.
  property var samples: []
  readonly property int span: 60
  property string diskName: ""

  property bool popupOpen: false
  // The popup shows either every reading or the applications using the memory.
  property bool showApps: false
  function close() { popupOpen = false }

  function toggle(apps) {
    if (popupOpen) {
      // The two views differ in size, so the card closes before it changes.
      var other = showApps !== apps
      close()
      if (other) switchTimer.restart()
      return
    }
    switchTimer.stop()
    showApps = apps
    popupOpen = true
  }

  Timer {
    id: switchTimer
    interval: Style.duration(200)
    onTriggered: root.toggle(!root.showApps)
  }

  // Nothing is read while nobody can see it.
  readonly property bool watching: !underFullscreen && !(bar && (bar.barHidden || bar.sessionLocked))

  readonly property var memoryEntry: ({ key: "memory", icon: "\uefc5", value: ram, alert: ram >= alertAt })
  readonly property var entries: [
    { key: "cpu", icon: "󰻠", value: cpu, alert: cpu >= alertAt },
    { key: "gpu", icon: "󰆧", value: gpu, alert: gpu >= alertAt },
    { key: "disk", icon: "󰋊", value: ssd, alert: ssd >= alertAt },
    { key: "wifi", icon: wifi < 0 ? "󰖪" : "󰖩", value: wifi, alert: false }
  ]

  function shown(value) {
    return value < 0 ? "–" : Commons.I18n.formatNumber(value) + "%"
  }

  function gigabytes(amount) {
    if (!amount) return strings.t("unavailable")
    var digits = amount.total < 100e9 ? 1 : 0
    return strings.t("ofGigabytes")
      .arg(Commons.I18n.formatNumber(amount.used / 1073741824, digits))
      .arg(Commons.I18n.formatNumber(amount.total / 1073741824, digits))
  }

  function speed(bytes) {
    return bytes >= 1e6
      ? strings.t("megabytes").arg(Commons.I18n.formatNumber(bytes / 1e6, bytes < 1e7 ? 1 : 0))
      : strings.t("kilobytes").arg(Commons.I18n.formatNumber(Math.round(bytes / 1e3)))
  }

  function detail(key) {
    if (key === "memory") return gigabytes(ramBytes)
    return (key === "cpu" ? cpu : gpu) < 0 ? strings.t("unavailable")
      : strings.t("averaged").arg(Commons.I18n.formatNumber(average)).arg(shown(key === "cpu" ? cpu : gpu))
  }

  // The value beside a curve: the same moment as the curve's end.
  function current(key) {
    if (key === "disk") return gigabytes(ssdBytes)
    if (key === "wifi") return wifi < 0 ? strings.t("offline") : strings.t("signal").arg(shown(wifi))
    var last = samples.length > 0 ? samples[samples.length - 1] : null
    return last ? shown(last[key]) : "–"
  }

  function curves(key) {
    if (key === "disk") return [{ key: "read", label: strings.t("read") }, { key: "written", label: strings.t("written") }]
    if (key === "wifi") return [{ key: "down", label: "↓" }, { key: "up", label: "↑" }]
    return [{ key: key, label: "" }]
  }

  function read(file) {
    file.reload()
    return file.text()
  }

  function sample() {
    var sleptText = gpuPath === "" ? "" : String(read(gpuFile)).trim()
    var link = Stats.wireless(read(wirelessFile))
    var now = {
      time: Date.now(),
      cpu: Stats.cpuTimes(read(cpuFile)),
      slept: sleptText === "" ? -1 : Number(sleptText),
      traffic: link ? Stats.traffic(read(trafficFile), link.name) : null,
      drive: Stats.diskTraffic(read(driveFile), diskName)
    }
    var previous = readings.length > 0 ? readings[readings.length - 1] : null

    readings = Stats.keep(readings, now, average * 1000, interval * 1000)
    var first = readings[0]
    var elapsed = now.time - first.time
    if (elapsed > 0) {
      cpu = Stats.cpuPercent(first.cpu, now.cpu)
      gpu = Stats.gpuPercent(first.slept, now.slept, elapsed)
    }

    var sameLink = first.traffic && now.traffic && first.traffic.name === now.traffic.name
    downRate = sameLink ? Stats.rate(first.traffic.down, now.traffic.down, elapsed) : 0
    upRate = sameLink ? Stats.rate(first.traffic.up, now.traffic.up, elapsed) : 0

    ramBytes = Stats.memory(read(memoryFile))
    ram = ramBytes ? Stats.percent(ramBytes.used, ramBytes.total) : -1
    // Alone again after a pause: what happened meanwhile is no sample.
    samples = Stats.remember(samples, Stats.sample(readings.length > 1 ? previous : null, now, ram), span * 1000)
    wifi = link ? link.signal : -1
  }

  readonly property alias texts: strings
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView { id: cpuFile; path: "/proc/stat"; blockLoading: true; printErrors: false }
  FileView { id: memoryFile; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
  FileView { id: wirelessFile; path: "/proc/net/wireless"; blockLoading: true; printErrors: false }
  FileView { id: trafficFile; path: "/proc/net/dev"; blockLoading: true; printErrors: false }
  FileView { id: driveFile; path: "/proc/diskstats"; blockLoading: true; printErrors: false }
  FileView { id: gpuFile; path: root.gpuPath; blockLoading: true; printErrors: false }

  // The graphics card's number can change between boots.
  Process {
    running: true
    command: ["sh", "-c", "for f in /sys/class/drm/card*/gt/gt0/rc6_residency_ms; do [ -r \"$f\" ] && echo \"$f\" && break; done"]
    stdout: StdioCollector { onStreamFinished: root.gpuPath = text.trim() }
  }

  // The physical disk under the system, whatever encryption sits between.
  Process {
    running: true
    command: ["sh", "-c", "lsblk -nsro NAME,TYPE \"$(findmnt -vno SOURCE /)\" | awk '$2 == \"disk\" { print $1; exit }'"]
    stdout: StdioCollector { onStreamFinished: root.diskName = text.trim() }
  }

  Process {
    id: diskUsage
    command: ["df", "-B1", "--output=used,avail", "/"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.ssdBytes = Stats.disk(text)
        root.ssd = root.ssdBytes ? Stats.percent(root.ssdBytes.used, root.ssdBytes.total) : -1
      }
    }
  }

  Timer {
    interval: root.interval * 1000
    running: root.watching
    repeat: true
    triggeredOnStart: true
    onTriggered: root.sample()
  }

  // A disk fills slowly.
  Timer {
    interval: 60000
    running: root.watching
    repeat: true
    triggeredOnStart: true
    onTriggered: diskUsage.running = true
  }

  TextMetrics {
    id: usualValue
    font.family: root.bar ? root.bar.fontFamily : Style.font.family
    font.pixelSize: Style.font.bodySmall
    text: "00%"
  }

  component Reading: Grid {
    id: entry
    required property var stat
    readonly property color ink: stat.alert
      ? (root.bar ? root.bar.urgent : Commons.Color.urgent)
      : (root.bar ? root.bar.barForeground : Commons.Color.foreground)
    columns: root.vertical ? 1 : 2
    columnSpacing: Style.space(4)
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter

    Text {
      textFormat: Text.PlainText
      text: entry.stat.icon
      color: entry.ink
      font.family: usualValue.font.family
      font.pixelSize: Style.bar.iconFont
    }
    Text {
      textFormat: Text.PlainText
      // Room for two digits, so the bar doesn't shuffle at every reading.
      width: root.vertical ? implicitWidth : Math.max(implicitWidth, Math.ceil(usualValue.advanceWidth))
      text: root.shown(entry.stat.value)
      color: entry.ink
      font: usualValue.font
    }
  }

  // One side of the widget. Both sit next to each other, never overlapping: the
  // bar picks the button to click from the ones registered with it.
  component Side: WidgetButton {
    required property Item content
    property bool apps: false
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? -1 : content.implicitWidth + Style.space(14)
    fixedHeight: root.vertical ? content.implicitHeight + Style.space(12) : -1
    width: root.vertical ? root.width : implicitWidth
    height: root.vertical ? implicitHeight : root.height
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.close()
        if (root.bar) root.bar.run("omarchy-launch-or-focus-tui btop")
      } else {
        root.toggle(apps)
      }
    }
  }

  Side {
    id: memoryButton
    apps: true
    content: memoryReading
    tooltipText: root.popupOpen ? "" : strings.t("memoryTitle")

    Reading {
      id: memoryReading
      anchors.centerIn: parent
      stat: root.memoryEntry
    }
  }

  Rectangle {
    readonly property real length: Style.space(12)
    x: root.vertical ? (root.width - width) / 2 : memoryButton.width + (root.split - width) / 2
    y: root.vertical ? memoryButton.height + (root.split - height) / 2 : (root.height - height) / 2
    width: root.vertical ? length : 1
    height: root.vertical ? 1 : length
    color: root.bar ? root.bar.barForeground : Commons.Color.foreground
    opacity: 0.3
  }

  Side {
    id: button
    x: root.vertical ? 0 : memoryButton.width + root.split
    y: root.vertical ? memoryButton.height + root.split : 0
    content: row
    tooltipText: root.popupOpen ? "" : strings.t("tooltip")

    Grid {
      id: row
      anchors.centerIn: parent
      columns: root.vertical ? 1 : root.entries.length
      columnSpacing: Style.space(9)
      rowSpacing: Style.space(6)
      horizontalItemAlignment: Grid.AlignHCenter

      Repeater {
        // A count, so a new reading updates the texts instead of rebuilding them.
        model: root.entries.length

        Reading {
          required property int index
          stat: root.entries[index]
        }
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root.showApps ? memoryButton : button
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(root.showApps ? 430 : 580))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(12)

      Item {
        width: parent.width
        height: heading.implicitHeight

        Text {
          id: heading
          textFormat: Text.PlainText
          text: strings.t(root.showApps ? "memoryTitle" : "title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          anchors.right: parent.right
          anchors.baseline: heading.baseline
          text: strings.t("lastSeconds").arg(Commons.I18n.formatNumber(root.span))
          color: Commons.Color.popups.text
          opacity: 0.6
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Grid {
        id: graphs
        width: parent.width
        columns: root.showApps ? 1 : 2
        columnSpacing: Style.space(18)
        rowSpacing: Style.space(16)

        Repeater {
          model: root.showApps ? 1 : root.entries.length

          StatGraph {
            required property int index
            readonly property var stat: root.showApps ? root.memoryEntry : root.entries[index]
            readonly property bool traffic: stat.key === "disk" || stat.key === "wifi"
            width: (graphs.width - (graphs.columns - 1) * graphs.columnSpacing) / graphs.columns
            strings: root.texts
            icon: stat.icon
            name: strings.t(stat.key)
            value: root.current(stat.key)
            alert: stat.alert
            detail: traffic ? "" : root.detail(stat.key)
            // Nothing to draw while the popup is closed.
            samples: popup.visible ? root.samples : []
            series: root.curves(stat.key)
            span: root.span
            gap: root.interval * 3
            limit: traffic ? 0 : 100
            format: traffic ? root.speed : root.shown
          }
        }
      }

      MemoryApps {
        width: parent.width
        visible: root.showApps
        strings: root.texts
        active: root.popupOpen && root.showApps
        used: root.ramBytes ? root.ramBytes.used : 0
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.WordWrap
        text: strings.t(root.showApps ? "hintApps" : "hint")
        color: Commons.Color.popups.text
        opacity: 0.5
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}

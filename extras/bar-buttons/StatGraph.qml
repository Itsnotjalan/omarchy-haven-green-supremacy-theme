import QtQuick
import qs.Commons
import qs.Commons as Commons

// One reading over the last minute: name and value, the curve, and a line of
// detail, which gives the exact figures of the moment under the pointer.
Column {
  id: root

  required property var strings
  property string icon: ""
  property string name: ""
  property string value: ""
  property bool alert: false
  property string detail: ""
  // Samples, oldest first, each { time, ... }, and what to draw from them:
  // one or two { key, label }. The first is filled, the second a bare line.
  property var samples: []
  property var series: []
  // Seconds shown, and the longest silence still drawn as a line.
  property int span: 60
  property int gap: 6
  // Top of the scale; a limit of 0 follows the data, no lower than `least`.
  property real limit: 100
  property real least: 1e5
  property var format: function(amount) { return String(amount) }

  readonly property real ceiling: {
    if (limit > 0) return limit
    var peak = least
    for (var i = 0; i < samples.length; i++)
      for (var s = 0; s < series.length; s++)
        peak = Math.max(peak, samples[i][series[s].key] || 0)
    var unit = Math.pow(10, Math.floor(Math.log10(peak)))
    var steps = [1, 2, 5, 10]
    for (var k = 0; k < steps.length; k++) if (peak <= steps[k] * unit) return steps[k] * unit
    return peak
  }
  readonly property real latest: samples.length > 0 ? samples[samples.length - 1].time : 0

  readonly property color ink: Commons.Color.popups.text
  readonly property color firstColor: alert ? Commons.Color.urgent : Commons.Color.accent
  readonly property color secondColor: ink

  function known(sample, key) {
    var amount = sample[key]
    return amount !== undefined && amount !== null && amount >= 0
  }

  function across(time) {
    return plot.width * (1 - (latest - time) / (span * 1000))
  }

  // The sample nearest to the pointer.
  readonly property var pointed: {
    if (!hover.hovered || samples.length === 0) return null
    var best = null, distance = plot.width
    for (var i = 0; i < samples.length; i++) {
      var d = Math.abs(across(samples[i].time) - hover.point.position.x)
      if (d < distance) { distance = d; best = samples[i] }
    }
    return best
  }
  readonly property var described: pointed || (samples.length > 0 ? samples[samples.length - 1] : null)

  function figure(sample, key) {
    return sample && known(sample, key) ? format(sample[key]) : "–"
  }

  spacing: Style.space(5)

  Item {
    width: parent.width
    height: title.implicitHeight

    Text {
      id: title
      textFormat: Text.PlainText
      text: root.icon + "  " + root.name
      color: root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Text {
      textFormat: Text.PlainText
      anchors.right: parent.right
      text: root.value
      color: root.alert ? Commons.Color.urgent : root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
  }

  Rectangle {
    width: parent.width
    height: Style.space(84)
    color: Qt.alpha(root.ink, 0.04)
    border.width: 1
    border.color: Qt.alpha(root.ink, 0.15)
    radius: Math.min(Style.cornerRadius, Style.space(6))

    Canvas {
      id: plot
      anchors.fill: parent
      anchors.margins: 1

      readonly property var redrawOn: [root.samples, root.ceiling, root.firstColor, root.secondColor, width, height]
      onRedrawOnChanged: requestPaint()

      function trace(context, key, filled, color) {
        var head = Style.space(4)
        var run = []
        function flush() {
          if (run.length === 0) return
          context.beginPath()
          context.moveTo(run[0].x, run[0].y)
          for (var r = 1; r < run.length; r++) context.lineTo(run[r].x, run[r].y)
          context.strokeStyle = color
          context.lineWidth = filled ? 2 : 1.5
          context.lineJoin = "round"
          context.stroke()
          if (filled && run.length > 1) {
            context.lineTo(run[run.length - 1].x, height)
            context.lineTo(run[0].x, height)
            context.closePath()
            context.fillStyle = Qt.alpha(color, 0.18)
            context.fill()
          }
          run = []
        }
        var before = 0
        for (var i = 0; i < root.samples.length; i++) {
          var sample = root.samples[i]
          if (!root.known(sample, key) || (before && sample.time - before > root.gap * 1000)) flush()
          before = sample.time
          if (!root.known(sample, key)) continue
          var share = Math.min(1, sample[key] / root.ceiling)
          run.push({ x: root.across(sample.time), y: height - 1 - share * (height - 1 - head) })
        }
        flush()
      }

      onPaint: {
        var context = getContext("2d")
        context.reset()
        context.strokeStyle = Qt.alpha(root.ink, 0.1)
        context.lineWidth = 1
        for (var q = 1; q < 4; q++) {
          var x = Math.round(width * q / 4) + 0.5
          context.beginPath()
          context.moveTo(x, 0)
          context.lineTo(x, height)
          context.stroke()
        }
        var middle = Math.round(height / 2) + 0.5
        context.beginPath()
        context.moveTo(0, middle)
        context.lineTo(width, middle)
        context.stroke()
        if (root.series.length > 0) trace(context, root.series[0].key, true, root.firstColor)
        if (root.series.length > 1) trace(context, root.series[1].key, false, root.secondColor)
      }

      HoverHandler { id: hover }

      Rectangle {
        visible: root.pointed !== null
        x: root.pointed ? Math.min(plot.width - 1, Math.round(root.across(root.pointed.time))) : 0
        width: 1
        height: parent.height
        color: root.ink
        opacity: 0.5
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.margins: Style.space(4)
      text: root.format(root.ceiling)
      color: root.ink
      opacity: 0.5
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Item {
    width: parent.width
    height: figures.implicitHeight

    Row {
      id: figures
      spacing: Style.space(12)

      // With two curves, each figure carries the mark of its own.
      Repeater {
        model: root.series.length > 1 || root.pointed ? root.series.length : 0

        Row {
          id: figureRow
          required property int index
          spacing: Style.space(5)

          Rectangle {
            visible: root.series.length > 1
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(9)
            height: figureRow.index === 0 ? width : 2
            color: figureRow.index === 0 ? root.firstColor : root.secondColor
          }
          Text {
            textFormat: Text.PlainText
            text: (root.series[figureRow.index].label ? root.series[figureRow.index].label + " " : "")
              + root.figure(root.described, root.series[figureRow.index].key)
            color: root.ink
            opacity: 0.8
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        visible: root.series.length < 2 && !root.pointed
        text: root.detail
        color: root.ink
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.right: parent.right
      visible: root.pointed !== null
      text: root.pointed ? root.strings.t("ago").arg(Commons.I18n.formatNumber(Math.round((root.latest - root.pointed.time) / 1000))) : ""
      color: root.ink
      opacity: 0.6
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
}

import QtQuick

// The time in the wordmark's own square pixels and shading.
Item {
  id: clock

  property string text: ""
  property var bands: []
  property int cell: 6
  // 0 to 1: how much of the gold light falls on it.
  property real lit: 0
  // The colon's brightness, for a slow pulse.
  property real beat: 1
  property color gold: "#ffd98a"

  // Drawn after the wordmark's letters: thick sides, cut corners, tapered ends.
  readonly property var glyphs: ({
    "0": ["..#####..", ".#######.", "###...###", "###...###", "###...###", "###...###", "###...###", "###...###", "###...###", "###...###", "###...###", ".#######.", "..#####.."],
    "1": ["...###", "..####", ".#####", "##.###", "...###", "...###", "...###", "...###", "...###", "...###", "...###", "...##.", "...#.."],
    "2": ["..#####..", ".#######.", "###...###", "##....###", "#.....###", "......###", "..######.", ".######..", "###......", "###.....#", "###....##", ".########", "..#######"],
    "3": ["..#####..", ".#######.", "###...###", "##....###", "......###", "......###", "..######.", "......###", "......###", "##....###", "###...###", ".#######.", "..#####.."],
    "4": ["#.....#..", "##....##.", "###...###", "###...###", "###...###", "###...###", "###...###", ".########", "..#######", "......###", "......###", "......##.", "......#.."],
    "5": ["..#######", ".########", "###....##", "###.....#", "###......", "#######..", "########.", "......###", "#.....###", "##....###", "###...###", ".#######.", "..#####.."],
    "6": ["..#####..", ".#######.", "###...###", "###....##", "###.....#", "#######..", "########.", "###...###", "###...###", "###...###", "###...###", ".#######.", "..#####.."],
    "7": ["#######..", "########.", "##....###", "#.....###", "......###", ".....###.", "....###..", "...###...", "...###...", "...###...", "...###...", "...##....", "...#....."],
    "8": ["..#####..", ".#######.", "###...###", "###...###", "###...###", ".#######.", ".#######.", "###...###", "###...###", "###...###", "###...###", ".#######.", "..#####.."],
    "9": ["..#####..", ".#######.", "###...###", "###...###", "###...###", "###...###", ".########", "..#######", "#.....###", "##....###", "###...###", ".#######.", "..#####.."],
    ":": ["...", "...", "...", ".#.", "###", ".#.", "...", ".#.", "###", ".#.", "...", "...", "..."]
  })
  readonly property var cells: {
    const list = []
    let left = 0
    for (const sign of text) {
      const glyph = glyphs[sign]
      if (!glyph) continue
      for (let r = 0; r < 13; r++)
        for (let c = 0; c < glyph[r].length; c++)
          if (glyph[r][c] === "#") list.push({ x: left + c, y: r, colon: sign === ":" })
      left += glyph[0].length + 2
    }
    return { list: list, width: Math.max(0, left - 2) }
  }

  implicitWidth: cells.width * cell
  implicitHeight: 13 * cell

  Repeater {
    model: clock.cells.list
    Rectangle {
      required property var modelData
      readonly property color shade: clock.bands[modelData.y < 4 ? 0 : modelData.y < 6 ? 1 : modelData.y < 10 ? 2 : 3] ?? "white"
      x: modelData.x * clock.cell
      y: modelData.y * clock.cell
      opacity: modelData.colon ? clock.beat : 1
      width: clock.cell
      height: clock.cell
      color: Qt.tint(shade, Qt.alpha(Qt.lighter(clock.gold, 1.25 - modelData.y * 0.022), 0.92 * clock.lit))
    }
  }
}

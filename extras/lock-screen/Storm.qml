import QtQuick

// The Omarchy wordmark in a thunderstorm: rain splashes on it, lightning breaks
// it up bit by bit, and once nothing is left it comes back in a burst of light.
// The wordmark's pixels are rectangles; everything that moves is painted on one
// canvas at half resolution, which Qt's software renderer keeps up with: the boot
// screen has no graphics driver to lean on.
Item {
  id: storm

  property color color: "#63ad59"
  property color foreground: "#d0dccb"
  // Something below the logo that rain lands on too; no width for nothing.
  property rect shelf: Qt.rect(0, 0, 0, 0)
  property bool running: true

  readonly property int frameRate: 30
  readonly property real cycle: 30
  readonly property real firstStrike: 4
  readonly property real lastStrike: 26
  readonly property int strikes: 11
  // The rain gathers over the first seconds rather than starting at once.
  readonly property real gather: 6

  readonly property int columns: 81
  readonly property int lines: 19
  readonly property int cell: Math.max(1, Math.floor(Math.min(810, width - 80) / columns))
  readonly property int logoX: Math.round((width - columns * cell) / 2)
  readonly property int logoY: Math.round((height - lines * cell) / 2)

  readonly property var mask: [
    ".................###.............................................................",
    "..#####......###########......#######....#######....#######....#...#......#...#..",
    ".#######....#############....########...########...########...##...##....##...##.",
    "###...###..###...###...###..###...###..###...###..###...###..###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###...###..###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###...##...###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###...#....###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###........###...###..###...###",
    "###...###..###...###...###.##########.#########...###.......###########.#########",
    "###...###..###...###...###.##########.########....###......###########..#########",
    "###...###..###...###...###..###...###..###........###........###...###........###",
    "###...###..###...###...###..###...###.##########..###...#....###...###...##...###",
    "###...###..###...###...###..###...###.##########..###...##...###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###...###..###...###..###...###",
    "###...###..###...###...###..###...###..###...###..###...###..###...###..###...###",
    ".#######....##...###...##...###...##...###...###..########...###...##....#######.",
    "..#####......#...###...#....###...#....###...###..#######....###...#......#####..",
    ".......................................###...##..................................",
    ".......................................###...#..................................."
  ]

  // The five bands the packaged logo is shaded in (Logo.qml).
  readonly property var bands: {
    const h = Math.max(0, color.hslHue), s = color.hslSaturation
    const mid = Math.max(0.45, Math.min(0.72, color.hslLightness))
    return [
      Qt.hsla(h, s, Math.min(0.92, mid + (1 - mid) * 0.62), 1),
      Qt.hsla(h, s, Math.min(0.84, mid + (1 - mid) * 0.30), 1),
      Qt.hsla(h, s, mid, 1),
      Qt.hsla(h, s * 0.65, Math.max(0.28, mid * 0.66), 1),
      Qt.hsla(h, s * 0.50, Math.max(0.18, mid * 0.38), 1)
    ]
  }
  function bandOf(row) { return row < 5 ? 0 : row < 7 ? 1 : row < 11 ? 2 : row < 14 ? 3 : 4 }

  readonly property var places: {
    const list = []
    for (let r = 0; r < lines; r++)
      for (let c = 0; c < columns; c++)
        if (mask[r][c] === "#") list.push({ c: c, r: r })
    return list
  }

  // Simulation state, plain objects beside the rectangles that show them.
  property var blocks: []
  property var byColumn: []
  property var drops: []
  property var specks: []
  property int nextSpeck: 0
  property real time: 0
  property real age: 0
  property int struck: 0
  property real boltLeft: 0
  property real flashLeft: 0
  property real flashTime: 1
  property real flashPeak: 0
  property var boltBars: []
  property bool ready: false
  property int painted: 0
  // Pixels the rain drifts right for each one it falls; gusts move it around.
  readonly property real slant: 0.34
  property real wind: slant
  property var grid: []
  readonly property int dropCount: 560
  readonly property int speckCount: 420

  function between(low, high) { return low + Math.random() * (high - low) }

  function setUp() {
    blocks = places.map((place, i) => ({
      c: place.c, r: place.r, item: blockItems.itemAt(i), alive: true, flying: false,
      x: 0, y: 0, vx: 0, vy: 0, heat: 0, wait: 0, shown: "white"
    }))
    byColumn = Array.from({ length: columns }, () => [])
    grid = Array.from({ length: lines }, () => new Array(columns).fill(null))
    for (const block of blocks) {
      byColumn[block.c].push(block)
      grid[block.r][block.c] = block
    }

    // Sorted far to near, so the painter changes shade only a few times.
    drops = []
    for (let i = 0; i < dropCount; i++) {
      const shade = Math.floor(i * 5 / dropCount)
      const front = shade >= 2
      drops.push({ front: front, shade: shade, length: front ? between(26, 50) : between(12, 22),
        x: 0, y: 0, push: 0, vy: 0, rank: Math.random(), on: false })
    }
    specks = []
    for (let i = 0; i < speckCount; i++)
      specks.push({ life: 0, span: 1, x: 0, y: 0, vx: 0, vy: 0, fall: 1, size: 2, color: "" })
    ready = true
  }

  function launch(drop) {
    // Far enough left for the wind to bring rain to the bottom left corner too.
    drop.x = between(-height * (slant + 0.08), width)
    drop.y = -between(20, height * 0.25)
    drop.push = 0
    drop.vy = drop.front ? between(1450, 1900) : between(900, 1200)
    drop.on = true
  }

  function speck(x, y, vx, vy, span, size, color, fall) {
    const s = specks[nextSpeck]
    nextSpeck = (nextSpeck + 1) % specks.length
    s.x = x; s.y = y; s.vx = vx; s.vy = vy
    s.life = s.span = span
    s.fall = fall
    s.size = size
    s.color = String(color)
  }

  // `big` for the wordmark and the field, small along the bottom of the screen.
  function splash(x, y, big) {
    const count = big ? 4 + Math.floor(Math.random() * 3) : 2
    const force = big ? 1.5 : 1
    for (let i = 0; i < count; i++)
      speck(x, y - 3, (between(-115, 115) + 70) * force, between(-230, -90) * force, between(0.2, 0.38) * force,
        big ? Math.round(between(2, 4.4)) : 2, foreground, 1)
  }

  // How far down a drop gets on its way from one point to the next before it
  // meets the wordmark, the shelf or the ground, or -1 when nothing is there.
  function landing(fromX, fromY, toX, toY) {
    if (toY >= logoY && fromY < logoY + lines * cell) {
      const steps = Math.ceil((toY - fromY) / cell)
      for (let i = 1; i <= steps; i++) {
        const y = fromY + (toY - fromY) * i / steps
        const r = Math.floor((y - logoY) / cell)
        if (r < 0 || r >= lines) continue
        const block = grid[r][Math.floor((fromX + (toX - fromX) * i / steps - logoX) / cell)]
        if (block && block.alive) return logoY + r * cell
      }
    }
    if (shelf.width > 0 && toX >= shelf.x && toX <= shelf.x + shelf.width && shelf.y >= fromY && shelf.y < toY) return shelf.y
    return toY >= height ? height : -1
  }

  function rain(dt) {
    const share = Math.min(1, age / gather)
    const wanted = share * share * (3 - 2 * share)
    wind = slant + 0.05 * Math.sin(age * 0.9) + 0.03 * Math.sin(age * 2.3)
    for (const drop of drops) {
      if (!drop.on) {
        if (drop.rank < wanted) launch(drop)
        else continue
      }
      const fromX = drop.x, fromY = drop.y
      drop.push *= Math.max(0, 1 - 2.5 * dt)
      drop.x += (drop.vy * wind + drop.push) * dt
      drop.y += drop.vy * dt
      if (drop.x > width + 40 || drop.y > height + 60) {
        launch(drop)
      } else if (drop.front && drop.y > 0) {
        const hit = landing(fromX, fromY, drop.x, drop.y)
        if (hit >= 0) {
          splash(drop.x, hit, hit < height)
          launch(drop)
        }
      }
    }
  }

  function fadeSpecks(dt) {
    for (const s of specks) {
      if (s.life <= 0) continue
      s.life -= dt
      s.vy += 1100 * s.fall * dt
      s.x += s.vx * dt
      s.y += s.vy * dt
    }
  }

  function paint(block) {
    const base = bands[bandOf(block.r)], h = block.heat
    block.shown = h <= 0 ? base
      : Qt.rgba(base.r + (1 - base.r) * h, base.g + (1 - base.g) * h, base.b + (1 - base.b) * h, 1)
    if (block.alive) block.item.color = block.shown
  }

  function moveBlocks(dt) {
    for (const block of blocks) {
      if (block.wait > 0) {
        block.wait -= dt
        if (block.wait <= 0) block.item.visible = true
        continue
      }
      if (block.heat > 0) {
        block.heat = Math.max(0, block.heat - dt * 0.9)
        paint(block)
      }
      if (!block.flying) continue
      block.vy += 1300 * dt
      block.x += block.vx * dt
      block.y += block.vy * dt
      if (block.y > height) {
        block.flying = false
        if (Math.random() < 0.5) splash(block.x, height, false)
        continue
      }
    }
  }

  function flash(peak, span) {
    flashPeak = peak
    flashTime = flashLeft = span
  }

  // A square-cornered bolt, to match the wordmark's pixels.
  function drawBolt(targetX, targetY) {
    boltBars = []
    const bar = (x, y, w, h, thin) => boltBars.push({ x: x, y: y, w: w, h: h, thin: thin })
    const trace = (x, y, endX, endY, thick, branches) => {
      while (y < endY) {
        const step = Math.min(between(22, 58), endY - y)
        bar(x - thick / 2, y, thick, step + thick / 2, thick < 5)
        y += step
        const left = Math.max(0, (endY - y) / step)
        const aim = left < 1 ? endX : x + (endX - x) / left + between(-42, 42)
        bar(Math.min(x, aim) - thick / 2, y - thick / 2, Math.abs(aim - x) + thick, thick, thick < 5)
        x = aim
        if (branches > 0 && Math.random() < 0.28 && y < endY * 0.75) {
          branches--
          const side = Math.random() < 0.5 ? -1 : 1
          trace(x, y, x + side * between(70, 190), y + between(70, 170), 2, 0)
        }
      }
    }
    trace(targetX + between(-190, 190), 0, targetX, targetY, 5, 3)
    boltLeft = 0.32
  }

  function strike() {
    const standing = blocks.filter(block => block.alive)
    if (standing.length === 0) return
    // Lightning takes the top of whatever column it picks.
    const picked = standing[Math.floor(Math.random() * standing.length)]
    const target = byColumn[picked.c].find(block => block.alive)
    const x = logoX + (target.c + 0.5) * cell, y = logoY + target.r * cell
    drawBolt(x, y)
    flash(0.22, 0.3)

    const far = block => Math.hypot(block.c - target.c, (block.r - target.r) * 1.2)
    const order = standing.map(block => ({ block: block, far: far(block) + between(0, 3.5) })).sort((a, b) => a.far - b.far)
    const broken = Math.ceil(standing.length / Math.max(1, strikes - struck))
    order.forEach((entry, i) => {
      const block = entry.block
      if (i < broken) {
        block.alive = false
        block.flying = true
        block.x = block.item.x
        block.y = block.item.y
        const away = Math.max(1, entry.far), push = between(140, 420)
        block.vx = (block.c - target.c) / away * push + between(-60, 60)
        block.vy = (block.r - target.r) / away * push * 0.4 - between(120, 460)
        block.heat = 1
        block.item.visible = false
      } else if (i < broken * 1.6) {
        // What is left around the hole glows for a moment.
        block.heat = Math.max(block.heat, between(0.4, 0.9))
      }
      if (i < broken * 1.6) paint(block)
    })
    for (let i = 0; i < 26; i++)
      speck(x, y, between(-380, 380), between(-420, 60), between(0.3, 0.7), between(2, 5), "#ffffff", 0.8)
    struck++
  }

  // Light gathers in a line where the wordmark was, then bursts.
  function rebirth() {
    flash(0.96, 1.3)
    const middle = columns / 2
    for (const block of blocks) {
      block.alive = true
      block.flying = false
      block.heat = 1
      block.item.visible = false
      block.wait = 0.02 + Math.abs(block.c + 0.5 - middle) / middle * 0.28
      paint(block)
    }
    for (let i = 0; i < specks.length * 0.7; i++) {
      const angle = between(0, 2 * Math.PI), speed = between(250, 1100)
      speck(width / 2 + between(-250, 250), height / 2 + between(-30, 30), Math.cos(angle) * speed, Math.sin(angle) * speed * 0.7,
        between(0.5, 1.2), between(2, 6), Math.random() < 0.5 ? "#ffffff" : bands[0], 0.25)
    }
    // The blast blows the rain away from the middle.
    for (const drop of drops) {
      if (!drop.on || drop.y < 0) continue
      drop.push = (drop.x - width / 2) * between(1.5, 3.5)
    }
    struck = 0
  }

  function step(dt) {
    if (!ready || width <= 0) return
    age += dt
    const before = time
    time += dt

    if (struck < strikes && time >= firstStrike + struck * (lastStrike - firstStrike) / (strikes - 1)) strike()

    const dawn = (time - (cycle - 1.6)) / 1.6
    slit.visible = halo.visible = dawn > 0
    if (dawn > 0) {
      const grown = Math.min(1, dawn * dawn)
      slit.width = Math.round(columns * cell * grown)
      halo.width = slit.width + 40
      slit.opacity = halo.grown = grown
    }
    if (before < cycle && time >= cycle) {
      time -= cycle
      slit.visible = halo.visible = false
      rebirth()
    }

    rain(dt)
    moveBlocks(dt)
    fadeSpecks(dt)

    boltLeft = Math.max(0, boltLeft - dt)
    if (flashLeft > 0) {
      flashLeft = Math.max(0, flashLeft - dt)
      const left = flashLeft / flashTime
      sky.opacity = flashPeak * left * left
    }
    air.requestPaint()
  }

  // Half the screen's resolution, so every size is halved.
  function draw(context) {
    const box = (x, y, w, h) => context.fillRect(Math.round(x / 2), Math.round(y / 2), Math.max(1, Math.round(w / 2)), Math.max(1, Math.round(h / 2)))
    context.clearRect(0, 0, air.width, air.height)

    let shade = -1
    context.fillStyle = String(foreground)
    for (const drop of drops) {
      if (!drop.on || drop.y < 0) continue
      if (drop.shade !== shade) {
        shade = drop.shade
        context.globalAlpha = [0.2, 0.3, 0.45, 0.6, 0.75][shade]
      }
      // (x, y) is the drop's tip; its tail trails upwind in pixel steps.
      const pieces = drop.front ? 4 : 2, part = drop.length / pieces
      for (let i = 1; i <= pieces; i++) box(drop.x - i * part * wind, drop.y - i * part, 2, part)
    }

    context.globalAlpha = 1
    for (const block of blocks) {
      if (!block.flying) continue
      context.fillStyle = String(block.shown)
      box(block.x, block.y, cell, cell)
    }

    let ink = ""
    for (const s of specks) {
      if (s.life <= 0) continue
      if (s.color !== ink) context.fillStyle = ink = s.color
      // In steps, as each new alpha costs the painter a little.
      context.globalAlpha = Math.max(0.25, Math.round(Math.min(1, 1.4 * s.life / s.span) * 4) / 4)
      box(s.x, s.y, s.size, s.size)
    }

    if (boltLeft > 0) {
      const strength = Math.min(1, boltLeft / 0.18)
      context.fillStyle = String(bands[1])
      context.globalAlpha = 0.28 * strength
      for (const b of boltBars) if (!b.thin) box(b.x - 5, b.y - 5, b.w + 10, b.h + 10)
      context.globalAlpha = strength
      for (const b of boltBars) if (b.thin) box(b.x, b.y, b.w, b.h)
      context.fillStyle = "#ffffff"
      for (const b of boltBars) if (!b.thin) box(b.x, b.y, b.w, b.h)
    }
    context.globalAlpha = 1
  }

  Repeater {
    id: blockItems
    model: storm.places.length
    Rectangle {
      required property int index
      readonly property var place: storm.places[index]
      x: storm.logoX + place.c * storm.cell
      y: storm.logoY + place.r * storm.cell
      width: storm.cell
      height: storm.cell
      color: storm.bands[storm.bandOf(place.r)]
    }
  }

  Canvas {
    id: air
    width: Math.ceil(storm.width / 2)
    height: Math.ceil(storm.height / 2)
    scale: 2
    transformOrigin: Item.TopLeft
    smooth: false
    z: 2
    renderStrategy: Canvas.Immediate
    onPaint: {
      if (!storm.ready) return
      storm.draw(getContext("2d"))
      storm.painted++
    }
  }

  Rectangle {
    id: halo
    property real grown: 0
    visible: false
    anchors.centerIn: parent
    height: 46 * grown
    color: storm.bands[1]
    opacity: 0.25 * grown
    z: 3
  }
  Rectangle {
    id: slit
    visible: false
    anchors.centerIn: parent
    height: 6
    color: "white"
    z: 3
  }

  Rectangle {
    id: sky
    anchors.fill: parent
    z: 5
    color: "white"
    opacity: 0
    visible: opacity > 0
  }

  // Nothing moves until the first frame is on screen. The clock is the real one,
  // as a renderer that falls behind would otherwise slow the storm down.
  FrameAnimation {
    property real last: 0
    running: storm.running && storm.ready
    onTriggered: {
      const now = Date.now()
      if (last > 0 && now - last < 1000 / storm.frameRate - 4) return
      if (last > 0) storm.step(Math.min(0.05, (now - last) / 1000))
      last = now
    }
  }

  Component.onCompleted: setUp()
}

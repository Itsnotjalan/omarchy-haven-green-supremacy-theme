import QtQuick

// The Omarchy wordmark in a thunderstorm: rain splashes on it and lightning
// breaks it up bit by bit. Once nothing is left the storm holds its breath, a
// light opens above, and every fallen piece rises back into place.
// The sky is a shader; the wordmark's pixels are rectangles; rain, sparks and
// pieces in flight are painted on one canvas at half resolution.
Item {
  id: storm

  property color color: "#63ad59"
  property color foreground: "#d0dccb"
  // Something below the logo that rain lands on too; no width for nothing.
  property rect shelf: Qt.rect(0, 0, 0, 0)
  property bool running: true
  property color background: "#070f03"
  property color gold: "#ffd98a"

  readonly property int frameRate: 30
  readonly property real cycle: 30
  readonly property real firstStrike: 3
  readonly property real lastStrike: 18.5
  readonly property int strikes: 11
  // The rain stops in mid-air, the light comes down, the pieces rise, and the
  // wordmark is whole again at `reborn`; the rain is back at `returning`.
  readonly property real hush: 19.6
  readonly property real dawn: 20.6
  readonly property real rising: 21.6
  readonly property real reborn: 26.4
  readonly property real returning: 28.6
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
  property var ripples: []
  property int nextRipple: 0
  property real time: 0
  property real age: 0
  property int struck: 0
  property real boltLeft: 0
  property real boltX: 0.5
  property real flashLeft: 0
  property real flashTime: 1
  property real flashPeak: 0
  property var boltPaths: []
  readonly property real boltSpan: 0.55
  property real glare: 0
  property real hitX: 0
  property real hitY: 0
  // The glow where lightning hit, and the jolt it gives the wordmark.
  property real impact: 0
  property var arcs: []
  property real arcLeft: 0
  property real sheetLeft: 0
  property real sheetNext: 2.5
  property bool ready: false
  // How fast the rain's own time runs: 1 falls, 0 hangs, below 0 rises.
  property real tempo: 1
  property real rainAge: 0
  property real divine: 0
  property real crown: 0
  property real burst: 0
  property real blaze: 0
  // Gold while the light holds the wordmark, its own colours again after.
  readonly property real warmth: time >= rising && time < reborn ? 1 : Math.min(1, blaze * 1.2)
  property bool lifted: false
  property bool whole: true
  property int painted: 0
  // Pixels the rain drifts right for each one it falls; gusts move it around.
  readonly property real slant: 0.34
  property real wind: slant
  property var grid: []
  readonly property int dropCount: 560
  readonly property int speckCount: 700

  function between(low, high) { return low + Math.random() * (high - low) }

  function setUp() {
    blocks = places.map((place, i) => ({
      c: place.c, r: place.r, item: blockItems.itemAt(i), alive: true, flying: false,
      x: 0, y: 0, vx: 0, vy: 0, heat: 0, shown: "white",
      cool: 0.9, turn: 0, spin: 0, bounces: 0, lift: -1, wait: 0, span: 1, fromX: 0, fromY: 0, swing: 0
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
      drops.push({ front: front, shade: shade, floor: 0, length: shade === 4 ? between(64, 96) : front ? between(34, 60) : between(14, 26),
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
    // Drops land here and there on the ground, not along one line.
    drop.floor = height - Math.pow(Math.random(), 1.6) * 95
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
        big ? Math.round(between(2, 4.4)) : 2, Math.random() < 0.5 ? bands[0] : foreground, 1)
  }

  // How far down a drop gets on its way from one point to the next before it
  // meets the wordmark, the shelf or the ground, or -1 when nothing is there.
  function landing(fromX, fromY, toX, toY, floor) {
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
    return toY >= floor ? floor : -1
  }

  function rain(dt) {
    rainAge += dt
    const share = Math.max(0, Math.min(1, rainAge / gather))
    const wanted = tempo < 1 ? 0 : share * share * (3 - 2 * share)
    const pace = dt * tempo
    wind = slant + 0.05 * Math.sin(age * 0.9) + 0.03 * Math.sin(age * 2.3)
    for (const drop of drops) {
      if (!drop.on) {
        if (drop.rank < wanted) launch(drop)
        else continue
      }
      const fromX = drop.x, fromY = drop.y
      drop.push *= Math.max(0, 1 - 2.5 * dt)
      drop.x += drop.vy * wind * pace + drop.push * dt
      drop.y += drop.vy * pace
      if (tempo <= 0) {
        if (drop.y < 0) drop.on = false
      } else if (drop.x > width + 40 || drop.y > height + 60) {
        launch(drop)
      } else if (drop.front && drop.y > 0) {
        const hit = landing(fromX, fromY, drop.x, drop.y, drop.floor)
        if (hit >= 0) {
          const ground = hit === drop.floor
          splash(drop.x, hit, !ground)
          if (ground && drop.shade >= 3) {
            ripples[nextRipple] = { x: drop.x, y: hit, life: 1, size: between(16, 40) }
            nextRipple = (nextRipple + 1) % 90
          }
          launch(drop)
        }
      }
    }
  }

  function fadeSpecks(dt) {
    for (const ripple of ripples) if (ripple.life > 0) ripple.life -= dt / 0.55
    for (const s of specks) {
      if (s.life <= 0) continue
      s.life -= dt
      s.vy += 1100 * s.fall * dt
      s.x += s.vx * dt
      s.y += s.vy * dt
    }
  }

  function blend(a, b, share) {
    return Qt.rgba(a.r + (b.r - a.r) * share, a.g + (b.g - a.g) * share, a.b + (b.b - a.b) * share, 1)
  }

  // Hot is white; a piece the light has touched cools through gold.
  function paint(block) {
    const base = bands[bandOf(block.r)]
    const warm = warmth > 0 ? blend(base, blend(gold, base, 0.15), warmth) : base
    block.shown = block.heat > 0 ? blend(warm, Qt.rgba(1, 1, 1, 1), block.heat) : warm
    if (block.alive) block.item.color = block.shown
  }

  property bool wasWarm: false
  function moveBlocks(dt) {
    for (const block of blocks) {
      if (block.lift >= 0) {
        rise(block, dt)
        continue
      }
      if (block.heat > 0 || warmth > 0 || wasWarm) {
        block.heat = Math.max(0, block.heat - dt * block.cool)
        paint(block)
      }
      if (!block.flying) continue
      block.vy += 1300 * dt
      block.x += block.vx * dt
      block.y += block.vy * dt
      block.turn += block.spin * dt
      if (block.heat > 0.35 && Math.random() < 5 * dt) speck(block.x, block.y, between(-20, 20), between(-10, 40), between(0.25, 0.5), 2, bands[0], 0.2)
      // Pieces knock against the field and the ground on their way down.
      const onShelf = shelf.width > 0 && block.vy > 0 && block.x > shelf.x - cell && block.x < shelf.x + shelf.width
        && block.y + cell > shelf.y && block.y + cell - block.vy * dt <= shelf.y + 2
      if (onShelf || block.y + cell > height) {
        if (block.bounces > 0) {
          block.bounces--
          block.y = (onShelf ? shelf.y : height) - cell
          block.vy *= -between(0.22, 0.42)
          block.vx = block.vx * 0.6 + (onShelf ? between(-160, 160) : 0)
          block.spin *= -0.6
          if (Math.random() < 0.35) splash(block.x, block.y + cell, false)
        } else if (!onShelf && block.y > height) {
          block.flying = false
        }
      }
    }
    wasWarm = warmth > 0
  }

  // Every piece comes up from where the ground swallowed it, the middle of the
  // wordmark first, swinging wide before it settles.
  function lift() {
    const middle = columns / 2, room = reborn - rising
    for (const block of blocks) {
      block.flying = block.alive = false
      block.item.visible = false
      const out = Math.abs(block.c + 0.5 - middle) / middle
      block.lift = 0
      block.span = between(1.9, 2.5)
      block.wait = (room - 2.5) * (0.65 * out + 0.2 * (1 - block.r / lines) + 0.15 * Math.random())
      block.fromX = width / 2 + (block.c + 0.5 - middle) * cell * between(1.2, 2.4) + between(-120, 120)
      block.fromY = height + between(10, 60)
      block.swing = between(40, 130) * (Math.random() < 0.5 ? -1 : 1)
      block.heat = 0
    }
  }

  function rise(block, dt) {
    if (block.wait > 0) {
      block.wait -= dt
      return
    }
    block.lift = Math.min(1, block.lift + dt / block.span)
    const t = block.lift, ease = t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
    const homeX = logoX + block.c * cell, homeY = logoY + block.r * cell
    block.x = block.fromX + (homeX - block.fromX) * ease + Math.sin(t * Math.PI * 1.5) * block.swing * (1 - t)
    block.y = block.fromY + (homeY - block.fromY) * ease
    block.flying = true
    block.turn = (1 - ease) * block.swing * 0.05
    block.shown = blend(gold, Qt.rgba(1, 1, 1, 1), 0.25 + 0.5 * t)
    if (Math.random() < 1.6 * dt) speck(block.x, block.y, between(-14, 14), between(10, 50), between(0.5, 1.1), 2, gold, 0.02)
    if (t < 1) return
    block.lift = -1
    block.flying = false
    block.alive = true
    block.heat = 0.8
    block.cool = 0.9
    paint(block)
    block.item.visible = true
  }

  function flash(peak, span) {
    flashPeak = peak
    flashTime = flashLeft = span
  }

  // A jagged line between two points: each pass bends every piece in the middle.
  function jag(fromX, fromY, toX, toY, bend, finest) {
    let points = [{ x: fromX, y: fromY }, { x: toX, y: toY }]
    let reach = Math.hypot(toX - fromX, toY - fromY)
    let sway = reach * bend
    while (reach > finest) {
      const next = [points[0]]
      for (let i = 1; i < points.length; i++) {
        const a = points[i - 1], b = points[i]
        const along = between(0.4, 0.6), off = between(-sway, sway)
        const size = Math.max(1, Math.hypot(b.x - a.x, b.y - a.y))
        next.push({ x: a.x + (b.x - a.x) * along - (b.y - a.y) / size * off, y: a.y + (b.y - a.y) * along + (b.x - a.x) / size * off }, b)
      }
      points = next
      sway *= 0.52
      reach /= 2
    }
    return points
  }

  // The squares of a grid a line runs through, in order.
  readonly property int boltCell: 6
  function pixels(points, size) {
    const list = [], seen = {}
    for (let i = 1; i < points.length; i++) {
      const a = points[i - 1], b = points[i]
      const steps = Math.ceil(Math.hypot(b.x - a.x, b.y - a.y) / (size * 0.5))
      for (let k = 0; k <= steps; k++) {
        const x = Math.round((a.x + (b.x - a.x) * k / steps) / size), y = Math.round((a.y + (b.y - a.y) * k / steps) / size)
        const key = x + ":" + y
        if (!seen[key]) {
          seen[key] = true
          list.push({ x: x * size, y: y * size })
        }
      }
    }
    return list
  }

  function drawBolt(targetX, targetY) {
    const paths = []
    // Down one side of the clock, never across it, then in to the target.
    const side = Math.abs(targetX - width / 2) < 60 ? (Math.random() < 0.5 ? -1 : 1) : Math.sign(targetX - width / 2)
    const startX = width / 2 + side * Math.max(between(230, 330), Math.abs(targetX - width / 2) + between(-80, 80))
    const bendY = height * 0.24
    const trunk = jag(startX + side * between(-10, 90), -12, startX, bendY, 0.17, 75).concat(jag(startX, bendY, targetX, targetY, 0.19, 75).slice(1))
    paths.push({ points: trunk, wide: 1, cells: pixels(trunk, boltCell), from: 0 })
    const fork = (from, wide, long, depth) => {
      // Beside the clock, limbs only reach outwards.
      const way = from.y < bendY + 40 ? side : Math.random() < 0.5 ? -1 : 1
      const angle = way * between(0.45, 1.15), size = long * between(0.6, 1)
      const limb = jag(from.x, from.y, from.x + Math.sin(angle) * size, from.y + Math.cos(angle) * size, 0.2, 60)
      paths.push({ points: limb, wide: wide, cells: pixels(limb, boltCell), from: Math.max(0, from.y / targetY) })
      if (depth > 0) fork(limb[Math.floor(limb.length * between(0.35, 0.7))], wide * 0.6, long * 0.5, depth - 1)
    }
    for (let i = 0; i < 4; i++)
      fork(trunk[Math.floor(trunk.length * (0.14 + 0.17 * i + 0.1 * Math.random()))], 0.5, Math.max(90, targetY * 0.55), i % 2)
    boltPaths = paths
    boltLeft = boltSpan
    boltX = startX / width
    hitX = targetX
    hitY = targetY
  }

  // Lightning strikes twice down the same path, then dies away.
  function glareAt(left) {
    const t = boltSpan - left
    if (left <= 0) return 0
    if (t < 0.07) return 1
    if (t < 0.12) return 0.3
    if (t < 0.19) return 0.85
    return 0.7 * Math.pow(left / (boltSpan - 0.19), 1.6)
  }

  // Current crawling over what is left around the hole.
  function crawl() {
    arcs = []
    const near = blocks.filter(block => block.alive && block.heat > 0.12)
    for (let i = 0; i < 5 && near.length > 3; i++) {
      const a = near[Math.floor(Math.random() * near.length)], b = near[Math.floor(Math.random() * near.length)]
      const far = Math.hypot(a.c - b.c, a.r - b.r)
      if (far < 2 || far > 16) continue
      arcs.push(jag(logoX + (a.c + 0.5) * cell, logoY + (a.r + 0.5) * cell, logoX + (b.c + 0.5) * cell, logoY + (b.r + 0.5) * cell, 0.22, 24))
    }
  }

  function drawLightning(context) {
    context.clearRect(0, 0, bolt.width, bolt.height)
    context.lineJoin = "round"
    context.lineCap = "round"
    const stroke = (points, wide, color, alpha) => {
      context.beginPath()
      context.moveTo(points[0].x, points[0].y)
      for (let i = 1; i < points.length; i++) context.lineTo(points[i].x, points[i].y)
      context.lineWidth = wide
      context.strokeStyle = color
      context.globalAlpha = alpha
      context.stroke()
    }
    const tint = String(bands[2]), pale = String(bands[0])
    if (glare > 0) {
      // Shoots down in a blink, then glows out from white to the theme's colour.
      const grown = Math.min(1, (boltSpan - boltLeft + 0.034) / 0.07), g = boltCell
      for (const path of boltPaths) {
        const main = path.wide >= 1, reached = main ? grown : (grown - path.from) / Math.max(0.05, 1 - path.from)
        if (reached <= 0) continue
        const cells = path.cells, count = Math.ceil(cells.length * Math.min(1, reached))
        if (grown >= 1) {
          stroke(path.points, main ? 54 : 24, tint, 0.07 * glare)
          stroke(path.points, main ? 30 : 12, tint, 0.14 * glare)
        }
        // Edge, body, then core, each a solid run of squares.
        if (main) {
          context.fillStyle = tint
          context.globalAlpha = 0.75 * glare
          for (let i = 0; i < count; i++) {
            const thick = i < cells.length * 0.75 ? 2 : 1
            context.fillRect(cells[i].x - g * thick, cells[i].y, g * (2 * thick + 1), g)
          }
          context.fillStyle = pale
          context.globalAlpha = glare
          for (let i = 0; i < count * 0.9; i++) context.fillRect(cells[i].x - g, cells[i].y, g * 3, g)
          context.fillStyle = "#ffffff"
          for (let i = 0; i < count; i++) context.fillRect(cells[i].x, cells[i].y, g, g)
        } else {
          // Limbs thin out into separate sparks.
          for (let i = 0; i < count; i++) {
            const far = i / cells.length
            if (far > 0.6 && i % 3 === 0) continue
            context.fillStyle = far < 0.3 ? "#ffffff" : far < 0.65 ? pale : tint
            context.globalAlpha = glare * (1 - 0.65 * far)
            context.fillRect(cells[i].x, cells[i].y, g, g)
          }
        }
      }
    }
    if (arcLeft > 0)
      for (const arc of arcs) {
        stroke(arc, 9, tint, 0.22)
        context.globalAlpha = 0.95
        pixels(arc, 4).forEach((cell, i) => {
          context.fillStyle = i % 4 ? pale : "#ffffff"
          context.fillRect(cell.x, cell.y, 4, 4)
        })
      }
    context.globalAlpha = 1
  }

  function strike() {
    const standing = blocks.filter(block => block.alive)
    if (standing.length === 0) return
    // Lightning takes the top of whatever column it picks.
    const picked = standing[Math.floor(Math.random() * standing.length)]
    const target = byColumn[picked.c].find(block => block.alive)
    const x = logoX + (target.c + 0.5) * cell, y = logoY + target.r * cell
    drawBolt(x, y)
    flash(0.05, 0.25)
    impact = 1
    arcLeft = 0.75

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
        const away = Math.max(1, entry.far), push = between(160, 520) / (1 + away * 0.03)
        block.vx = (block.c - target.c) / away * push + between(-70, 70)
        block.vy = (block.r - target.r) / away * push * 0.4 - between(140, 520)
        block.turn = between(0, 6.28)
        block.spin = between(-9, 9)
        block.bounces = Math.random() < 0.6 ? 1 : 2
        block.heat = 1
        block.cool = between(0.7, 1.4)
        block.item.visible = false
        paint(block)
        // Splinters in the piece's own shade.
        if (Math.random() < 0.6)
          speck(block.x, block.y, block.vx * between(0.6, 1.6), block.vy * between(0.5, 1.2), between(0.5, 1), between(2, 4),
            bands[bandOf(block.r)], 0.9)
      } else if (i < broken * 1.9) {
        // The edge of the hole glows like embers, slow to go dark.
        block.heat = Math.max(block.heat, between(0.45, 1) * (1 - (i / broken - 1) * 0.6))
        block.cool = between(0.28, 0.6)
        paint(block)
      }
    })
    for (let i = 0; i < 46; i++) {
      const angle = between(-Math.PI, 0.25), speed = between(120, 760)
      speck(x, y, Math.cos(angle) * speed, Math.sin(angle) * speed, between(0.25, 0.85), between(2, 4.5),
        i % 3 ? "#ffffff" : bands[0], 0.9)
    }
    struck++
  }

  // The last piece is home: the light lets go.
  function rebirth() {
    flash(0.8, 1.5)
    burst = 0.001
    blaze = 1
    whole = true
    for (const block of blocks) {
      block.alive = true
      block.flying = false
      block.lift = -1
      block.heat = 1
      paint(block)
      block.item.visible = true
    }
    const middle = width / 2, centre = height / 2
    for (let i = 0; i < 260; i++) {
      const angle = between(0, 2 * Math.PI), speed = between(250, 1150)
      speck(middle + between(-300, 300), centre + between(-40, 40), Math.cos(angle) * speed, Math.sin(angle) * speed * 0.7,
        between(0.6, 1.3), between(2, 6), Math.random() < 0.4 ? "#ffffff" : gold, 0.2)
    }
    // Gold dust drifting down long after.
    for (let i = 0; i < 200; i++)
      speck(between(width * 0.12, width * 0.88), between(height * 0.05, height * 0.6), between(-18, 18), between(12, 46),
        between(1.6, 4.2), between(2, 4), gold, 0.008)
    for (const drop of drops) drop.on = false
    struck = 0
  }

  // Lightning on something other than the wordmark, which it leaves alone.
  function smite(x, y) {
    drawBolt(x, y)
    flash(0.05, 0.25)
    impact = 1
    for (let i = 0; i < 40; i++)
      speck(x, y, between(-420, 420), between(-420, 40), between(0.3, 0.7), between(2, 5), "#ffffff", 0.8)
  }

  // A key press: a crackle along the top edge of the field.
  function spark(x, y, across) {
    for (let i = 0; i < 7; i++)
      speck(x + between(0, across), y, between(-90, 90), between(-260, -90), between(0.18, 0.4), between(2, 4),
        Math.random() < 0.5 ? "#ffffff" : bands[1], 0.9)
  }

  // For the preview: break what is left and go on from there.
  function skipTo(moment) {
    if (time >= moment) return
    while (struck < strikes) strike()
    time = moment
  }

  function ramp(from, to) {
    const share = Math.max(0, Math.min(1, (time - from) / (to - from)))
    return share * share * (3 - 2 * share)
  }

  function step(dt) {
    if (!ready || width <= 0) return
    age += dt
    const before = time
    time += dt

    if (struck < strikes && before < hush && time >= firstStrike + struck * (lastStrike - firstStrike) / (strikes - 1)) strike()
    if (before < rising && time >= rising) lift()
    if (before < reborn && time >= reborn) rebirth()
    if (before < returning && time >= returning) rainAge = 0
    if (time >= cycle) time -= cycle

    // Falling, hanging, then drawn upward by the light.
    tempo = time < hush || time >= returning ? 1 : 1 - ramp(hush, hush + 1.3) - 0.22 * ramp(dawn + 0.6, rising + 2)
    const fading = 1 - ramp(reborn + 0.4, cycle - 0.1)
    divine = ramp(dawn, rising + 1.8) * fading
    crown = ramp(rising + 1.2, reborn) * fading
    if (burst > 0) burst = burst + dt / 1.5 >= 1 ? 0 : burst + dt / 1.5
    blaze = Math.max(0, blaze - dt / 3.2)

    rain(dt)
    moveBlocks(dt)
    fadeSpecks(dt)

    boltLeft = Math.max(0, boltLeft - dt)
    glare = glareAt(boltLeft)
    impact = Math.max(0, impact - dt / 0.7)
    if (arcLeft > 0) {
      arcLeft = Math.max(0, arcLeft - dt)
      crawl()
    }
    wordmark.x = impact > 0.55 ? between(-5, 5) * impact : 0
    wordmark.y = impact > 0.55 ? between(-3, 3) * impact : 0
    // Far-off lightning inside the clouds now and then.
    sheetLeft = Math.max(0, sheetLeft - dt)
    sheetNext -= dt
    if (sheetNext <= 0 && boltLeft <= 0 && time < hush) {
      sheetLeft = 0.4
      sheetNext = between(1.6, 4)
      boltX = between(0.05, 0.95)
    }
    const lit = glare > 0 || arcLeft > 0
    if (lit || bolt.dirty) bolt.requestPaint()
    bolt.dirty = lit
    if (flashLeft > 0) {
      flashLeft = Math.max(0, flashLeft - dt)
      const left = flashLeft / flashTime
      dazzle.opacity = flashPeak * left * left
    }
    air.requestPaint()
  }

  // Half the screen's resolution, so every size is halved.
  function draw(context) {
    const box = (x, y, w, h) => context.fillRect(Math.round(x / 2), Math.round(y / 2), Math.max(1, Math.round(w / 2)), Math.max(1, Math.round(h / 2)))
    context.clearRect(0, 0, air.width, air.height)

    // Rings on the wet ground, in pixels: four short sides moving apart.
    context.fillStyle = String(blend(bands[1], gold, divine))
    for (const ripple of ripples) {
      if (ripple.life <= 0) continue
      const wide = ripple.size * (1 - ripple.life * ripple.life), tall = wide * 0.26
      context.globalAlpha = 0.5 * ripple.life
      box(ripple.x - wide * 0.55, ripple.y - tall, wide * 1.1, 2)
      box(ripple.x - wide * 0.55, ripple.y + tall, wide * 1.1, 2)
      box(ripple.x - wide, ripple.y - tall * 0.5, 2, Math.max(2, tall))
      box(ripple.x + wide, ripple.y - tall * 0.5, 2, Math.max(2, tall))
    }

    // Each drop is a bright head with a tail that fades into the theme's colour:
    // deep and dim far away, long and luminous up close. Hanging drops shrink to
    // beads and catch the light. One pass per shade and piece, as each new colour
    // costs the painter a little.
    const stretch = Math.max(0.12, Math.min(1, Math.abs(tempo)))
    const turned = tempo < 1 ? Math.min(1, divine * 1.4) : 0
    const layer = dropCount / 5
    for (let shade = 0; shade < 5; shade++) {
      const pieces = stretch < 0.5 ? 1 : shade >= 3 ? 4 : shade === 2 ? 3 : 2
      const strength = [0.22, 0.32, 0.5, 0.7, 0.95][shade]
      for (let piece = 1; piece <= pieces; piece++) {
        const tail = (piece - 1) / pieces
        const hue = blend(shade < 2 ? bands[3] : tail < 0.2 ? Qt.rgba(1, 1, 1, 1) : tail < 0.5 ? bands[0] : bands[2], gold, turned)
        context.fillStyle = String(hue)
        context.globalAlpha = strength * (1 - tail) * (1 - 0.35 * tail)
        for (let i = Math.ceil(shade * layer); i < Math.ceil((shade + 1) * layer) && i < drops.length; i++) {
          const drop = drops[i]
          if (!drop.on || drop.y < 0) continue
          const part = drop.length * stretch / pieces
          box(drop.x - piece * part * wind, drop.y - piece * part, shade === 4 && piece === 1 ? 4 : 2, part)
        }
      }
    }

    context.globalAlpha = 1
    for (const block of blocks) {
      if (!block.flying) continue
      context.fillStyle = String(block.shown)
      const half = cell / 4
      context.save()
      context.translate(block.x / 2 + half, block.y / 2 + half)
      context.rotate(block.turn)
      context.fillRect(-half, -half, half * 2, half * 2)
      context.restore()
    }

    let ink = ""
    for (const s of specks) {
      if (s.life <= 0) continue
      if (s.color !== ink) context.fillStyle = ink = s.color
      // In steps, as each new alpha costs the painter a little.
      context.globalAlpha = Math.max(0.25, Math.round(Math.min(1, 1.4 * s.life / s.span) * 4) / 4)
      box(s.x, s.y, s.size, s.size)
    }

    context.globalAlpha = 1
  }

  ShaderEffect {
    anchors.fill: parent
    fragmentShader: Qt.resolvedUrl("sky.frag.qsb")
    property real time: storm.age
    property real clouds: 1 - 0.75 * storm.divine
    property real flash: Math.max(storm.glare, storm.sheetLeft > 0 ? 0.4 * Math.abs(Math.sin(storm.sheetLeft * 14)) * storm.sheetLeft / 0.4 : 0)
    property real impact: storm.impact
    property point hit: Qt.point(storm.hitX, storm.hitY)
    property real flashX: storm.boltX
    property real divine: storm.divine
    property real crown: storm.crown
    property real burst: storm.burst
    property size size: Qt.size(width, height)
    property color base: storm.background
    property color ink: storm.foreground
    property color gold: storm.gold
  }

  Item {
    id: wordmark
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

  Canvas {
    id: bolt
    property bool dirty: false
    width: storm.width
    height: storm.shelf.width > 0 ? Math.min(storm.height, storm.shelf.y + 4) : storm.height
    z: 3
    renderStrategy: Canvas.Immediate
    onPaint: if (storm.ready) storm.drawLightning(getContext("2d"))
  }

  Rectangle {
    id: dazzle
    anchors.fill: parent
    z: 5
    color: storm.blaze > 0 ? "#fff3d6" : "white"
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

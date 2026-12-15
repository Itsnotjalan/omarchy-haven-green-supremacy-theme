.pragma library
// Parsers for the kernel's counters. Each returns null when the text is not
// what it expects, and a percentage is -1 when unknown.

function percent(part, whole) {
  if (!(whole > 0) || !isFinite(part)) return -1
  return Math.max(0, Math.min(100, Math.round(100 * part / whole)))
}

// First line of /proc/stat: user nice system idle iowait irq softirq steal.
function cpuTimes(text) {
  var line = String(text || "").split("\n")[0].trim().split(/\s+/)
  if (line[0] !== "cpu" || line.length < 6) return null
  var total = 0
  for (var i = 1; i < Math.min(line.length, 9); i++) total += Number(line[i])
  return { total: total, idle: Number(line[4]) + Number(line[5]) }
}

function cpuPercent(before, now) {
  if (!before || !now) return -1
  var total = now.total - before.total
  return percent(total - (now.idle - before.idle), total)
}

// The GPU counts the milliseconds it spent asleep; the rest is time awake.
function gpuPercent(sleptBefore, sleptNow, elapsed) {
  if (!(elapsed > 0) || !(sleptBefore >= 0) || !(sleptNow >= sleptBefore)) return -1
  return percent(elapsed - (sleptNow - sleptBefore), elapsed)
}

function memory(text) {
  var total = /^MemTotal:\s+(\d+)/m.exec(String(text || ""))
  var free = /^MemAvailable:\s+(\d+)/m.exec(String(text || ""))
  if (!total || !free) return null
  return { total: Number(total[1]) * 1024, used: (Number(total[1]) - Number(free[1])) * 1024 }
}

// `df -B1 --output=used,avail /`, whose share matches df's own Use%.
function disk(text) {
  var found = /(\d+)\s+(\d+)\s*$/.exec(String(text || "").trim())
  if (!found) return null
  return { used: Number(found[1]), total: Number(found[1]) + Number(found[2]) }
}

// /proc/net/wireless rates a link out of 70.
function wireless(text) {
  var lines = String(text || "").split("\n")
  for (var i = 2; i < lines.length; i++) {
    var found = /^\s*([^\s:]+):\s+\S+\s+(\d+)/.exec(lines[i])
    if (found) return { name: found[1], signal: percent(Number(found[2]), 70) }
  }
  return null
}

function traffic(text, name) {
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var colon = lines[i].indexOf(":")
    if (colon < 0 || lines[i].slice(0, colon).trim() !== name) continue
    var fields = lines[i].slice(colon + 1).trim().split(/\s+/)
    return { name: name, down: Number(fields[0]), up: Number(fields[8]) }
  }
  return null
}

function rate(before, now, elapsed) {
  return elapsed > 0 && now >= before ? (now - before) * 1000 / elapsed : 0
}

// Add a reading and drop those older than the averaged time. Starts over after
// a pause, such as a hidden bar or a suspended computer.
function keep(readings, now, span, step) {
  var last = readings.length > 0 ? readings[readings.length - 1] : null
  if (!last || now.time <= last.time || now.time - last.time > step * 3) return [now]
  var kept = readings.filter(function(reading) { return now.time - reading.time <= span + step / 2 })
  kept.push(now)
  return kept
}

// Bytes a disk has read and written, from /proc/diskstats, which counts in
// sectors of 512 bytes whatever the disk's own.
function diskTraffic(text, name) {
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var fields = lines[i].trim().split(/\s+/)
    if (name && fields[2] === name && fields.length > 9)
      return { name: name, read: Number(fields[5]) * 512, written: Number(fields[9]) * 512 }
  }
  return null
}

// What happened between two readings, for the curves; -1 where unknown.
function sample(before, now, memory) {
  var elapsed = before ? now.time - before.time : 0
  var link = before && before.traffic && now.traffic && before.traffic.name === now.traffic.name
  var drive = before && before.drive && now.drive
  var fine = elapsed > 0
  return {
    time: now.time,
    cpu: fine ? cpuPercent(before.cpu, now.cpu) : -1,
    gpu: fine ? gpuPercent(before.slept, now.slept, elapsed) : -1,
    memory: memory,
    read: fine && drive ? rate(before.drive.read, now.drive.read, elapsed) : -1,
    written: fine && drive ? rate(before.drive.written, now.drive.written, elapsed) : -1,
    down: fine && link ? rate(before.traffic.down, now.traffic.down, elapsed) : -1,
    up: fine && link ? rate(before.traffic.up, now.traffic.up, elapsed) : -1
  }
}

// Keeps one sample older than the span, so the curve reaches the left edge.
function remember(samples, next, span) {
  var kept = samples.filter(function(old) { return old.time <= next.time })
  while (kept.length > 1 && next.time - kept[1].time >= span) kept.shift()
  kept.push(next)
  return kept
}

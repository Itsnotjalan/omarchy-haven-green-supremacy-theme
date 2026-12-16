// Reading what `rice` printed. Its text is untrusted: it is only ever shown.
.pragma library

// Programs the wall needs, by where their package comes from.
var REPO = ["foot", "jq", "fastfetch", "cmatrix", "cava", "chafa"]
var AUR = ["tty-clock", "pipes.sh", "cbonsai"]

// Notifications render some markup, decode entities and link addresses, so
// what makes those work is taken out.
function plain(text) {
  return String(text || "")
    .slice(0, 2000)
    .replace(/[\u0000-\u001f\u007f-\u009f​-‏‪-‮⁦-⁩]+/g, " ")
    .replace(/[<>&]/g, " ")
    .replace(/\/{2,}/g, "/")
    .replace(/ +/g, " ")
    .trim()
    .slice(0, 300)
}

// The program names in "Missing: cava chafa", in French or English; none for any other message.
function missing(text) {
  var found = plain(text).match(/^(?:Il manque|Missing)\s*:\s*(.+)$/)
  if (!found) return []
  return found[1].split(" ").filter(function(name) { return /^[A-Za-z0-9][A-Za-z0-9._+-]*$/.test(name) })
}

// The commands that install them, using only the names listed above.
function installCommands(names) {
  function wanted(name) { return names.indexOf(name) !== -1 }
  var commands = []
  var repo = REPO.filter(wanted)
  var aur = AUR.filter(wanted)
  if (repo.length > 0) commands.push("omarchy pkg add " + repo.join(" "))
  if (aur.length > 0) commands.push("omarchy pkg aur add " + aur.join(" "))
  return commands
}

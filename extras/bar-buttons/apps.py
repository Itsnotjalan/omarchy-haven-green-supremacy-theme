#!/usr/bin/env python3
"""Memory per application, and ending one.

  apps.py list              JSON array, largest first
  apps.py close PID:START   ask its windows to close, as their close button does
  apps.py force PID:START   end its processes, unsaved work included

An application is a process that has a window, or one running in the background
in a scope of its own, with the processes it started. Everything else belongs to
the session or the system and is never listed, so it can't be ended from here.
START is the process's start time: a recycled pid can't be mistaken for it.
"""
import json
import os
import signal
import subprocess
import sys
import time

MINIMUM = 20 * 1024 * 1024
PROTECTED = ("Hyprland", "quickshell", "Xwayland", "uwsm", "omarchy", "start-hyprland")


def read(path):
    try:
        with open(path, errors="replace") as file:
            return file.read()
    except OSError:
        return ""


def processes():
    found = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            if os.stat("/proc/" + entry).st_uid != os.getuid():
                continue
        except OSError:
            continue
        stat = read(f"/proc/{entry}/stat")
        if not stat:
            continue
        # The name is in brackets and may itself hold spaces and brackets.
        fields = stat[stat.rindex(")") + 2:].split()
        found[int(entry)] = {
            "name": stat[stat.index("(") + 1:stat.rindex(")")],
            "parent": int(fields[1]),
            "start": fields[19],
            "unit": read(f"/proc/{entry}/cgroup").strip().rpartition("/")[2],
        }
    return found


def windows():
    try:
        out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True, timeout=3).stdout
        clients = json.loads(out)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        # Without the windows, every app would pass for a background one.
        sys.exit("hyprctl gave no window list")
    by_pid = {}
    for client in clients:
        by_pid.setdefault(client["pid"], []).append(client)
    return by_pid


def protected(process):
    return process["name"].startswith(PROTECTED)


def ancestry(pid, procs):
    while pid in procs:
        yield pid
        pid = procs[pid]["parent"]


def owner(pid, procs, shown):
    """The process that stands for the application pid belongs to, or None."""
    top = None
    for step in ancestry(pid, procs):
        if step in shown:
            return None if protected(procs[step]) else step
        if protected(procs[step]):
            return None
        unit = procs[step]["unit"]
        if not (unit.startswith("app-") and unit.endswith(".scope")) or "omarchy" in unit:
            break
        top = step
    return top


def groups(procs, shown):
    found = {}
    for pid in procs:
        main = owner(pid, procs, shown)
        if main is not None:
            found.setdefault(main, []).append(pid)
    return found


def memory(pid):
    # Pss splits shared memory between its users, so the sum counts it once.
    for line in read(f"/proc/{pid}/smaps_rollup").splitlines():
        if line.startswith("Pss:"):
            return int(line.split()[1]) * 1024
    return 0


def listing():
    procs, shown = processes(), windows()
    out = []
    for main, members in groups(procs, shown).items():
        used = sum(memory(pid) for pid in members)
        if used < MINIMUM:
            continue
        own = shown.get(main, [])
        out.append({
            "id": f"{main}:{procs[main]['start']}",
            "name": procs[main]["name"][:60],
            "appId": own[0]["class"][:200] if own else "",
            "title": own[0]["title"][:200] if len(own) == 1 else "",
            "windows": len(own),
            "bytes": used,
        })
    out.sort(key=lambda app: -app["bytes"])
    print(json.dumps(out[:12]))


def target(wanted):
    procs, shown = processes(), windows()
    pid, _, start = wanted.partition(":")
    pid = int(pid)
    members = groups(procs, shown).get(pid)
    if not members or procs[pid]["start"] != start:
        sys.exit("no such application")
    return pid, members, procs, shown


def send(pid, start, number):
    try:
        if read(f"/proc/{pid}/stat").rpartition(")")[2].split()[19:20] == [start]:
            os.kill(pid, number)
    except OSError:
        pass


def alive(pid, start):
    fields = read(f"/proc/{pid}/stat").rpartition(")")[2].split()
    return fields[19:20] == [start] and fields[0] != "Z"


def force(wanted):
    pid, members, procs, _ = target(wanted)
    doomed = [(member, procs[member]["start"]) for member in members]
    for member in doomed:
        send(*member, signal.SIGTERM)
    for _ in range(20):
        if not any(alive(*member) for member in doomed):
            return
        time.sleep(0.1)
    for member in doomed:
        send(*member, signal.SIGKILL)


def close(wanted):
    pid, _, procs, shown = target(wanted)
    if pid not in shown:
        # Nothing to close: ask the process itself, which may still tidy up.
        send(pid, procs[pid]["start"], signal.SIGTERM)
        return
    for window in shown[pid]:
        address = "0x%x" % int(window["address"], 16)
        subprocess.run(["hyprctl", "dispatch", 'hl.dsp.window.close({ window = "address:%s" })' % address],
                       stdout=subprocess.DEVNULL, timeout=3)


if __name__ == "__main__":
    action = sys.argv[1:]
    if action == ["list"]:
        listing()
    elif len(action) == 2 and action[0] == "close":
        close(action[1])
    elif len(action) == 2 and action[0] == "force":
        force(action[1])
    else:
        sys.exit(__doc__)

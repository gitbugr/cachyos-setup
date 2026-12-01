// Reminders (as Omarchy 4.5's reminders plugin): what, then when ("10m",
// "1h30m", "90s", or a time like "17:30"); a systemd user timer pops a
// notification then. The bar shows a clock while any are pending; its
// panel lists them and cancels them. Menu: Trigger > Reminder.
import QtQuick
import Quickshell
import Quickshell.Io

Overlay {
  id: r
  cardWidth: 460
  cardHeight: 150
  property string what: ""
  property var pending: []      // {unit, text, at}
  placeholder: what === "" ? "Remind me to..." : "In how long? (10m, 1h30m, 17:30)"

  onOpened: what = ""
  onAccepted: {
    if (what === "") { if (query.trim()) { what = query.trim(); query = "" } return }
    const when = parse(query.trim())
    if (!when) { hint.text = "Try 10m, 1h30m, 90s or 17:30"; return }
    schedule(what, when)
    close()
  }

  // A systemd calendar/relative spec from what was typed.
  function parse(s) {
    if (/^\d{1,2}:\d{2}$/.test(s)) return { calendar: s }
    const m = s.replace(/\s+/g, "").match(/^(?:(\d+)h)?(?:(\d+)m(?:in)?)?(?:(\d+)s)?$/)
    if (m && (m[1] || m[2] || m[3])) return { active: (m[1] || 0) * 3600 + (m[2] || 0) * 60 + (m[3] || 0) * 1 }
    if (/^\d+$/.test(s)) return { active: parseInt(s) * 60 }
    return null
  }
  function schedule(text, when) {
    const unit = "reminder-" + Date.now()
    const timing = when.calendar ? "--on-calendar=" + when.calendar : "--on-active=" + when.active
    Quickshell.execDetached(["systemd-run", "--user", "--quiet", "--unit=" + unit, timing,
      "--description=" + text, "notify-send", "-u", "critical", "-a", "Reminder", "Reminder", text])
    refreshLater.restart()
  }
  function cancel(unit) {
    Quickshell.execDetached(["systemctl", "--user", "stop", unit + ".timer"])
    refreshLater.restart()
  }

  Process {
    id: lister
    command: ["sh", "-c", "systemctl --user list-timers 'reminder-*' --output=json 2>/dev/null; echo; "
      + "for u in $(systemctl --user list-timers 'reminder-*' --no-legend --plain 2>/dev/null | grep -o 'reminder-[0-9]*.timer'); do "
      + "echo \"desc ${u%.timer} $(systemctl --user show -p Description --value \"${u%.timer}.service\")\"; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = this.text.split("\n")
        let timers = []
        try { timers = JSON.parse(lines[0] || "[]") } catch (e) {}
        const desc = {}
        for (const l of lines) if (l.startsWith("desc ")) { const p = l.split(" "); desc[p[1]] = p.slice(2).join(" ") }
        r.pending = timers.map(t => ({ unit: t.unit.replace(".timer", ""), text: desc[t.unit.replace(".timer", "")] || "",
                                      at: t.next ? new Date(t.next / 1000) : null }))
          .filter(t => t.at)
          .sort((a, b) => a.at - b.at)
      }
    }
  }
  Timer { id: refreshLater; interval: 800; onTriggered: lister.running = true }
  Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: lister.running = true }

  Column {
    anchors.fill: parent
    spacing: 8
    PLabel { text: r.what === "" ? "What should I remind you about?" : "“" + r.what + "”"; opacity: 0.8 }
    PLabel { id: hint; text: "Enter to continue, Esc to cancel"; opacity: 0.5; font.pixelSize: 11 }
  }
}

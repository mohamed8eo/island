import QtQuick
import Quickshell
import Quickshell.Io

// Per-app audio: the sink inputs pactl reports, polled only while the control
// center is open. Each row gets its own volume and mute; "reset" puts a single
// app back to 100% instead of dragging the whole output down for one loud tab.
// Streams are plain, bounded values: names come from other applications, so
// they are sanitised before QML shows them and never reach a shell command.
Item {
  id: audio
  property bool active: false
  property var apps: []
  property string error: ""
  readonly property int maxApps: 24

  property var queue: []

  function clean(value, limit) {
    var text = String(value === null || value === undefined ? "" : value)
      .replace(/[\x00-\x1f\x7f]/g, " ").replace(/\s+/g, " ").trim()
    return text.length > limit ? text.slice(0, limit) : text
  }

  function volumeOf(stream) {
    var channels = (stream && stream.volume) || ({})
    var names = ["front-left", "front-right", "mono"]
    for (var i = 0; i < names.length; i++) {
      var channel = channels[names[i]]
      if (!channel || !channel.value_percent) continue
      var percent = parseFloat(channel.value_percent)
      if (isFinite(percent)) return Math.max(0, Math.min(1.5, percent / 100))
    }
    return 1
  }

  function apply(text) {
    var parsed
    try { parsed = JSON.parse(String(text || "") || "[]") } catch (e) { return }
    if (!Array.isArray(parsed)) return
    var rows = []
    for (var i = 0; i < parsed.length && rows.length < audio.maxApps; i++) {
      var stream = parsed[i]
      if (!stream || stream.index === undefined || stream.index === null) continue
      var props = stream.properties || ({})
      var name = clean(props["application.name"] || props["media.name"] || props["node.name"]
        || props["device.description"] || "Unknown app", 60)
      rows.push({
        index: Number(stream.index),
        name: name,
        icon: clean(props["application.icon_name"] || "", 40),
        volume: audio.volumeOf(stream),
        muted: !!stream.mute,
        corked: !!stream.corked
      })
    }
    rows.sort(function(a, b) { return String(a.name).localeCompare(String(b.name)) })
    if (JSON.stringify(rows) !== JSON.stringify(audio.apps)) audio.apps = rows
    audio.error = ""
  }

  function refresh() {
    if (scan.running || write.running) return
    scan.command = ["pactl", "-f", "json", "list", "sink-inputs"]
    scan.running = true
  }

  // A slider drag emits dozens of moves; keep only the latest one for a
  // stream so a drag doesn't queue a long chain of pactl processes.
  function enqueue(command, key) {
    for (var i = 0; i < audio.queue.length; i++) {
      if (audio.queue[i].key === key) {
        audio.queue[i] = { command: command, key: key }
        return
      }
    }
    audio.queue = audio.queue.concat([{ command: command, key: key }])
    audio.next()
  }

  function next() {
    if (write.running || audio.queue.length === 0) return
    var job = audio.queue[0]
    audio.queue = audio.queue.slice(1)
    write.command = job.command
    write.running = true
  }

  function setVolume(index, value) {
    var percent = Math.max(0, Math.min(150, Math.round(Number(value) * 100)))
    audio.enqueue(["pactl", "set-sink-input-volume", String(index), percent + "%"], "v" + index)
  }

  function setMuted(index, muted) {
    audio.enqueue(["pactl", "set-sink-input-mute", String(index), muted ? "1" : "0"], "m" + index)
  }

  function reset(index) { audio.setVolume(index, 1) }

  onActiveChanged: {
    if (active) refresh()
    else { apps = []; error = ""; queue = [] }
  }

  Timer {
    interval: 2500
    repeat: true
    running: audio.active
    onTriggered: audio.refresh()
  }

  Process {
    id: scan
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: audio.apply(String(text || ""))
    }
    onExited: function(code) {
      if (code !== 0) audio.error = "Couldn't read app volumes (pactl)"
    }
  }

  Process {
    id: write
    stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var detail = String(text || "").trim()
        if (detail) audio.error = detail.slice(0, 120)
      }
    }
    onExited: function(code) {
      audio.next()
      Qt.callLater(audio.refresh)
    }
  }

  Component.onDestruction: {
    if (scan.running) scan.running = false
    if (write.running) write.running = false
  }
}

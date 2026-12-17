// Shows OmniWM's tab rail while Option is held, by switching mode.luau, which
// settings.luau loads. Started by init.luau; exits when OmniWM does.

import AppKit

let holdDelay = 0.25 // seconds, so quick Option shortcuts don't flash the rail
let pollInterval = 0.04

let modeFile = URL(fileURLWithPath: CommandLine.arguments[1])

func setMode(_ mode: String) {
    let text = """
    -- settings.luau loads this; watch-option.swift switches it while Option is held.
    return "\(mode)"

    """
    try? text.write(to: modeFile, atomically: true, encoding: .utf8)
}

// init.luau starts this on every reload; only the first copy keeps running.
let lock = open(NSTemporaryDirectory() + "omniwm-watch-option.lock", O_CREAT | O_RDWR, 0o600)
guard lock >= 0, flock(lock, LOCK_EX | LOCK_NB) == 0,
      let omniWM = NSRunningApplication.runningApplications(withBundleIdentifier: "com.barut.OmniWM").first
else { exit(0) }

setMode("hidden")
var heldSince: Date?
var shown = false

while kill(omniWM.processIdentifier, 0) == 0 {
    if CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate) {
        let start = heldSince ?? Date()
        heldSince = start
        if !shown, Date().timeIntervalSince(start) >= holdDelay {
            shown = true
            setMode("overlay")
        }
    } else {
        heldSince = nil
        if shown {
            shown = false
            setMode("hidden")
        }
    }
    Thread.sleep(forTimeInterval: pollInterval)
}
setMode("hidden")

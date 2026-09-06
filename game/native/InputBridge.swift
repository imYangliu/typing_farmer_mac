import AppKit
import ApplicationServices
import Foundation

// A listen-only bridge transports cumulative physical-key counts, never text or event sequences.
// It deliberately excludes the game foreground process to avoid double counting.
final class InputBridge: NSObject, NSApplicationDelegate {
    let session = UUID().uuidString
    let output: URL
    let parent: pid_t
    var count = 0
    var keyCounts: [String: Int] = [:]
    var dayKeys: [String: [String: Int]] = [:]
    var tap: CFMachPort?
    var source: CFRunLoopSource?
    var statusItem: NSStatusItem?
    var paused = false
    var commandSequence = 0
    var menuSequence = 0
    var menuAction = ""
    var lastFlush: TimeInterval = 0
    var pauseItem: NSMenuItem?

    init(output: String, parent: pid_t) {
        self.output = URL(fileURLWithPath: output)
        self.parent = parent
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.image = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: "溪谷农场")
        let menu = NSMenu()
        let show = NSMenuItem(title: "打开溪谷农场", action: #selector(showFarm), keyEquivalent: "")
        show.target = self
        menu.addItem(show)
        pauseItem = NSMenuItem(title: "暂停桌面陪伴", action: #selector(togglePause), keyEquivalent: "")
        pauseItem?.target = self
        menu.addItem(pauseItem!)
        let permission = NSMenuItem(title: "开启键盘权限…", action: #selector(requestPermission), keyEquivalent: "")
        permission.target = self
        menu.addItem(permission)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "保存并退出农场", action: #selector(quitFarm), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        statusItem?.menu = menu
        startListening()
        Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        flush()
    }

    @objc func showFarm() {
        menuSequence += 1
        menuAction = "show"
        NSRunningApplication(processIdentifier: parent)?.activate()
        flush()
    }

    @objc func quitFarm() {
        menuSequence += 1
        menuAction = "quit"
        flush()
    }

    @objc func togglePause() {
        paused.toggle()
        pauseItem?.title = paused ? "恢复桌面陪伴" : "暂停桌面陪伴"
        flush()
    }

    @objc func requestPermission() {
        // Only an explicit game/menu action requests OS permission.
        if !CGPreflightListenEventAccess() { _ = CGRequestListenEventAccess() }
        startListening()
        if tap == nil, let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    func startListening() {
        guard CGPreflightListenEventAccess(), tap == nil else { return }
        let mask = CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue))
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let bridge = Unmanaged<InputBridge>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = bridge.tap { CGEvent.tapEnable(tap: tap, enable: true) }
            } else if !bridge.paused {
                let code = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
                // flagsChanged emits releases too. Query the physical key so holding the
                // other Shift/Command does not turn this key's release into another press.
                if InputBridge.isPress(type, repeatKey: event.getIntegerValueField(.keyboardEventAutorepeat) != 0, code: code, modifierDown: CGEventSource.keyState(.combinedSessionState, key: code)) {
                    let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
                    if front != bridge.parent && front != getpid() { bridge.record(code) }
                }
            }
            return Unmanaged.passUnretained(event)
        }
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly, eventsOfInterest: mask, callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque())
        if let tap {
            source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    static func isPress(_ type: CGEventType, repeatKey: Bool, code: CGKeyCode, modifierDown: Bool) -> Bool {
        guard code < 128 else { return false }
        // Caps Lock emits a toggle event per activation, including toggling it off.
        return (type == .keyDown && !repeatKey) || (type == .flagsChanged && (code == 57 || modifierDown))
    }

    func record(_ code: CGKeyCode) {
        guard code < 128 else { return }
        count += 1
        let key = String(code)
        keyCounts[key, default: 0] += 1
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let day = String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
        var counts = dayKeys[day, default: [:]]
        counts[key, default: 0] += 1
        dayKeys[day] = counts
        for expired in dayKeys.keys.sorted().dropLast(31) { dayKeys.removeValue(forKey: expired) }
    }

    func tick() {
        if kill(parent, 0) != 0 { NSApp.terminate(nil); return }
        let command = URL(fileURLWithPath: output.path + ".command")
        if let bytes = try? Data(contentsOf: command), let json = try? JSONSerialization.jsonObject(with: bytes) as? [String: Int], let sequence = json["request"], sequence > commandSequence {
            commandSequence = sequence
            requestPermission()
        }
        if tap == nil { startListening() }
        flush()
    }

    func flush() {
        let payload: [String: Any] = ["session": session, "count": count, "key_counts": keyCounts, "day_keys": dayKeys, "authorized": CGPreflightListenEventAccess(), "listening": tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false, "paused": paused, "menu_seq": menuSequence, "menu_action": menuAction]
        if let data = try? JSONSerialization.data(withJSONObject: payload) { try? data.write(to: output, options: .atomic) }
    }
}

let args = CommandLine.arguments
if args.contains("--selftest") {
    var checks = 0
    func check(_ ok: Bool, _ name: String) {
        guard ok else { fputs("BRIDGE SELFTEST FAILED: \(name)\n", stderr); exit(1) }
        checks += 1
    }
    check(InputBridge.isPress(.keyDown, repeatKey: false, code: 0, modifierDown: false), "ordinary key")
    check(!InputBridge.isPress(.keyDown, repeatKey: true, code: 0, modifierDown: false), "repeat ignored")
    check(!InputBridge.isPress(.keyUp, repeatKey: false, code: 0, modifierDown: false), "release ignored")
    check(InputBridge.isPress(.flagsChanged, repeatKey: false, code: 56, modifierDown: true), "modifier down")
    check(!InputBridge.isPress(.flagsChanged, repeatKey: false, code: 56, modifierDown: false), "modifier release ignored")
    check(InputBridge.isPress(.flagsChanged, repeatKey: false, code: 57, modifierDown: false), "caps toggle")
    check(!InputBridge.isPress(.keyDown, repeatKey: false, code: 128, modifierDown: false), "unsupported code")
    let sample = InputBridge(output: "/unused-bridge-selftest", parent: getpid())
    for _ in 0..<250 { sample.record(0) }
    sample.record(49)
    sample.record(128)
    check(sample.count == 251 && sample.keyCounts["0"] == 250, "burst aggregates without truncation")
    check(sample.dayKeys.values.reduce(0) { $0 + $1.values.reduce(0, +) } == 251, "daily aggregates match lifetime")
    print("BRIDGE SELFTEST: \(checks) checks passed; no event tap or permission request")
    exit(0)
}
func argument(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    return args[i + 1]
}
guard let output = argument("--output"), let rawParent = argument("--parent"), let parent = Int32(rawParent), parent > 1 else {
    fputs("Usage: ValleyInputBridge --output <file> --parent <pid>\n", stderr)
    exit(2)
}
let bridge = InputBridge(output: output, parent: parent)
let app = NSApplication.shared
app.delegate = bridge
app.run()

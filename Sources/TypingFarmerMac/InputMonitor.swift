import ApplicationServices
import Foundation
import TypingFarmerCore
import TypingFarmerMacSupport

final class InputMonitor {
    enum PermissionStatus: Equatable {
        case authorized
        case notAuthorized

        var title: String {
            switch self {
            case .authorized:
                return "已授权"
            case .notAuthorized:
                return "未授权"
            }
        }
    }

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var pressedModifierKeyCodes: Set<Int> = []
    private let onEvent: (InputEvent) -> Void

    init(onEvent: @escaping (InputEvent) -> Void) {
        self.onEvent = onEvent
    }

    deinit {
        stop()
    }

    func refreshPermissionStatus() -> PermissionStatus {
        AXIsProcessTrusted() ? .authorized : .notAuthorized
    }

    static func requestAccessibilityPermissionPrompt() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    @discardableResult
    func start() -> Bool {
        guard refreshPermissionStatus() == .authorized else {
            return false
        }
        if let eventTap {
            if !CGEvent.tapIsEnabled(tap: eventTap) {
                pressedModifierKeyCodes.removeAll()
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return CGEvent.tapIsEnabled(tap: eventTap)
        }

        // Use a listen-only session event tap so farming reacts to input without
        // delaying, changing, or consuming the user's real keyboard/mouse events.
        let eventMask =
            (1 << UInt64(CGEventType.keyDown.rawValue)) |
            (1 << UInt64(CGEventType.flagsChanged.rawValue)) |
            (1 << UInt64(CGEventType.leftMouseDown.rawValue)) |
            (1 << UInt64(CGEventType.rightMouseDown.rawValue)) |
            (1 << UInt64(CGEventType.otherMouseDown.rawValue))

        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo else {
                return Unmanaged.passUnretained(event)
            }

            let monitor = Unmanaged<InputMonitor>.fromOpaque(userInfo).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                monitor.reenableEventTap()
                return Unmanaged.passUnretained(event)
            }

            let kind: InputEventKind?
            let keyCode: Int?
            switch type {
            case .keyDown:
                kind = .keyboard
                keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
            case .flagsChanged:
                keyCode = monitor.modifierKeyDownCode(for: event)
                kind = keyCode == nil ? nil : .keyboard
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                kind = .mouse
                keyCode = nil
            default:
                kind = nil
                keyCode = nil
            }

            if let kind {
                monitor.onEvent(
                    InputEvent(
                        kind: kind,
                        timestamp: Date(),
                        count: 1,
                        keyCode: keyCode,
                        keyLabel: keyCode.flatMap { MacKeyboardLayout.label(forKeyCode: $0) }
                    )
                )
            }
            return Unmanaged.passUnretained(event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: CGEventMask(eventMask),
            callback: callback,
            userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        ) else {
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        pressedModifierKeyCodes.removeAll()
    }

    private func reenableEventTap() {
        guard let eventTap, CFMachPortIsValid(eventTap) else {
            return
        }
        pressedModifierKeyCodes.removeAll()
        CGEvent.tapEnable(tap: eventTap, enable: true)
    }

    private func modifierKeyDownCode(for event: CGEvent) -> Int? {
        let keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))

        // Caps Lock is latched: its flag changes once per physical press rather
        // than having a conventional modifier key-down/key-up pair.
        if keyCode == 57 {
            return keyCode
        }

        guard let flag = Self.modifierFlag(forKeyCode: keyCode) else {
            return nil
        }

        if pressedModifierKeyCodes.remove(keyCode) != nil {
            return nil
        }

        // If monitoring starts while a modifier is already held, its first
        // observed flagsChanged event is the release and should not grow a plot.
        guard event.flags.contains(flag) else {
            return nil
        }

        pressedModifierKeyCodes.insert(keyCode)
        return keyCode
    }

    private static func modifierFlag(forKeyCode keyCode: Int) -> CGEventFlags? {
        switch keyCode {
        case 56, 60:
            return .maskShift
        case 59, 62:
            return .maskControl
        case 58, 61:
            return .maskAlternate
        case 54, 55:
            return .maskCommand
        default:
            return nil
        }
    }
}

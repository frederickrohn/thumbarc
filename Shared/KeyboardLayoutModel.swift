import CoreGraphics
import Foundation

public enum KeyboardLayer: Equatable {
    case letters
    case numbers
    case symbols
}

public enum ShiftState: Equatable {
    case off
    case shifted
    case capsLock

    public var isUppercased: Bool {
        self != .off
    }
}

public enum SplitSide {
    case left
    case right
}

public enum KeyAction: Equatable {
    case character(String)
    case shift
    case backspace
    case space
    case returnKey
    case switchLayer(KeyboardLayer)
    case globe
    case dismiss
}

public struct KeySpec: Identifiable, Equatable {
    public let id: String
    public let label: String
    public let systemImage: String?
    public let action: KeyAction
    public let widthWeight: CGFloat
    public let isAccent: Bool
    public let isSecondary: Bool

    public init(
        id: String? = nil,
        label: String,
        systemImage: String? = nil,
        action: KeyAction,
        widthWeight: CGFloat = 1.0,
        isAccent: Bool = false,
        isSecondary: Bool = false
    ) {
        self.id = id ?? "\(label)-\(systemImage ?? "txt")-\(widthWeight)"
        self.label = label
        self.systemImage = systemImage
        self.action = action
        self.widthWeight = widthWeight
        self.isAccent = isAccent
        self.isSecondary = isSecondary
    }
}

public struct SplitKeyboardLayout {
    public static func rows(
        for side: SplitSide,
        layer: KeyboardLayer,
        shiftState: ShiftState,
        showGlobeKey: Bool
    ) -> [[KeySpec]] {
        switch layer {
        case .letters:
            return letterRows(for: side, uppercased: shiftState.isUppercased, showGlobeKey: showGlobeKey)
        case .numbers:
            return numberRows(for: side, showGlobeKey: showGlobeKey)
        case .symbols:
            return symbolRows(for: side, showGlobeKey: showGlobeKey)
        }
    }

    private static func letterRows(for side: SplitSide, uppercased: Bool, showGlobeKey: Bool) -> [[KeySpec]] {
        func chars(_ list: [String]) -> [KeySpec] {
            list.map { ch in
                let value = uppercased ? ch.uppercased() : ch
                return KeySpec(id: "ltr-\(ch)", label: value, action: .character(value))
            }
        }

        switch side {
        case .left:
            let row1 = chars(["q", "w", "e", "r", "t"])
            let row2 = chars(["a", "s", "d", "f", "g"])
            let row3 = [
                KeySpec(
                    id: "left-shift",
                    label: "",
                    systemImage: "shift",
                    action: .shift,
                    widthWeight: 1.25,
                    isSecondary: true
                )
            ] + chars(["z", "x", "c", "v", "b"])
            var row4: [KeySpec] = [
                KeySpec(id: "left-123", label: "123", action: .switchLayer(.numbers), widthWeight: 1.25, isSecondary: true)
            ]
            if showGlobeKey {
                row4.append(
                    KeySpec(id: "left-globe", label: "", systemImage: "globe", action: .globe, widthWeight: 1.0, isSecondary: true)
                )
            }
            row4.append(
                KeySpec(id: "left-space", label: "space", action: .space, widthWeight: showGlobeKey ? 2.75 : 3.75)
            )
            return [row1, row2, row3, row4]

        case .right:
            let row1 = chars(["y", "u", "i", "o", "p"])
            let row2 = chars(["h", "j", "k", "l", "'"])
            let row3 = chars(["n", "m", ",", "."]) + [
                KeySpec(
                    id: "right-backspace",
                    label: "",
                    systemImage: "delete.left",
                    action: .backspace,
                    widthWeight: 1.35,
                    isSecondary: true
                )
            ]
            let row4: [KeySpec] = [
                KeySpec(id: "right-space", label: "space", action: .space, widthWeight: 2.55),
                KeySpec(
                    id: "right-return",
                    label: "return",
                    systemImage: "return",
                    action: .returnKey,
                    widthWeight: 1.45,
                    isAccent: true
                ),
                KeySpec(
                    id: "right-dismiss",
                    label: "",
                    systemImage: "keyboard.chevron.compact.down",
                    action: .dismiss,
                    widthWeight: 1.0,
                    isSecondary: true
                )
            ]
            return [row1, row2, row3, row4]
        }
    }

    private static func numberRows(for side: SplitSide, showGlobeKey: Bool) -> [[KeySpec]] {
        func chars(_ list: [String]) -> [KeySpec] {
            list.map { KeySpec(id: "num-\($0)", label: $0, action: .character($0)) }
        }

        switch side {
        case .left:
            let row1 = chars(["1", "2", "3", "4", "5"])
            let row2 = chars(["-", "/", ":", ";", "("])
            let row3 = [
                KeySpec(id: "left-sym", label: "#+=", action: .switchLayer(.symbols), widthWeight: 1.25, isSecondary: true)
            ] + chars(["$", "&", "@", "\"", "?"])
            var row4: [KeySpec] = [
                KeySpec(id: "left-abc", label: "ABC", action: .switchLayer(.letters), widthWeight: 1.25, isSecondary: true)
            ]
            if showGlobeKey {
                row4.append(
                    KeySpec(id: "left-globe-num", label: "", systemImage: "globe", action: .globe, widthWeight: 1.0, isSecondary: true)
                )
            }
            row4.append(
                KeySpec(id: "left-space-num", label: "space", action: .space, widthWeight: showGlobeKey ? 2.75 : 3.75)
            )
            return [row1, row2, row3, row4]

        case .right:
            let row1 = chars(["6", "7", "8", "9", "0"])
            let row2 = chars([")", "!", ".", ",", "'"])
            let row3 = chars(["+", "=", "_", "/"]) + [
                KeySpec(id: "right-bs-num", label: "", systemImage: "delete.left", action: .backspace, widthWeight: 1.35, isSecondary: true)
            ]
            let row4: [KeySpec] = [
                KeySpec(id: "right-space-num", label: "space", action: .space, widthWeight: 2.55),
                KeySpec(id: "right-ret-num", label: "return", systemImage: "return", action: .returnKey, widthWeight: 1.45, isAccent: true),
                KeySpec(id: "right-dis-num", label: "", systemImage: "keyboard.chevron.compact.down", action: .dismiss, widthWeight: 1.0, isSecondary: true)
            ]
            return [row1, row2, row3, row4]
        }
    }

    private static func symbolRows(for side: SplitSide, showGlobeKey: Bool) -> [[KeySpec]] {
        func chars(_ list: [String]) -> [KeySpec] {
            list.map { KeySpec(id: "sym-\($0)", label: $0, action: .character($0)) }
        }

        switch side {
        case .left:
            let row1 = chars(["[", "]", "{", "}", "#"])
            let row2 = chars(["_", "\\", "|", "~", "<"])
            let row3 = [
                KeySpec(id: "left-123-sym", label: "123", action: .switchLayer(.numbers), widthWeight: 1.25, isSecondary: true)
            ] + chars(["€", "£", "¥", "•", "`"])
            var row4: [KeySpec] = [
                KeySpec(id: "left-abc-sym", label: "ABC", action: .switchLayer(.letters), widthWeight: 1.25, isSecondary: true)
            ]
            if showGlobeKey {
                row4.append(
                    KeySpec(id: "left-globe-sym", label: "", systemImage: "globe", action: .globe, widthWeight: 1.0, isSecondary: true)
                )
            }
            row4.append(
                KeySpec(id: "left-space-sym", label: "space", action: .space, widthWeight: showGlobeKey ? 2.75 : 3.75)
            )
            return [row1, row2, row3, row4]

        case .right:
            let row1 = chars(["%", "^", "*", "+", "="])
            let row2 = chars([">", "?", "!", ".", ","])
            let row3 = chars(["~", "@", "$", "&"]) + [
                KeySpec(id: "right-bs-sym", label: "", systemImage: "delete.left", action: .backspace, widthWeight: 1.35, isSecondary: true)
            ]
            let row4: [KeySpec] = [
                KeySpec(id: "right-space-sym", label: "space", action: .space, widthWeight: 2.55),
                KeySpec(id: "right-ret-sym", label: "return", systemImage: "return", action: .returnKey, widthWeight: 1.45, isAccent: true),
                KeySpec(id: "right-dis-sym", label: "", systemImage: "keyboard.chevron.compact.down", action: .dismiss, widthWeight: 1.0, isSecondary: true)
            ]
            return [row1, row2, row3, row4]
        }
    }

    /// Computes vertical ergonomic thumb-arc offset (in points) for a key at column `index` of `count`.
    /// Outer bezel keys sit slightly lower; inward keys curve upward along the natural thumb sweep.
    public static func thumbArcVerticalOffset(
        side: SplitSide,
        columnIndex: Int,
        columnCount: Int,
        rowIndex: Int,
        arcCurve: Double
    ) -> CGFloat {
        guard columnCount > 1, arcCurve > 0.001 else { return 0 }
        // Normalize position from outer bezel (0.0) to inner center edge (1.0)
        let normalizedFromOuter: Double
        switch side {
        case .left:
            normalizedFromOuter = Double(columnIndex) / Double(columnCount - 1)
        case .right:
            normalizedFromOuter = Double(columnCount - 1 - columnIndex) / Double(columnCount - 1)
        }

        // Smooth ergonomic arch peaking near the middle-inner thumb zone (around 0.65)
        // Outer keys drop slightly, inner keys rise naturally to meet the thumb arc.
        let arch = sin(normalizedFromOuter * .pi * 0.78)
        // Bottom thumb row curves gently so spacebar stays comfortable
        let rowFactor = (rowIndex == 3) ? 0.35 : 1.0
        let maxLift: Double = 20.0 * arcCurve * rowFactor
        return CGFloat(-arch * maxLift)
    }
}

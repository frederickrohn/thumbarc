import AudioToolbox
import SwiftUI

public struct KeyboardActions {
    public var insertText: (String) -> Void
    public var deleteBackward: () -> Void
    public var moveCursor: (Int) -> Void
    public var advanceToNextInputMode: () -> Void
    public var dismissKeyboard: () -> Void
    public var shouldAutoCapitalize: () -> Bool
    public var textBeforeCursor: () -> String

    public init(
        insertText: @escaping (String) -> Void,
        deleteBackward: @escaping () -> Void,
        moveCursor: @escaping (Int) -> Void,
        advanceToNextInputMode: @escaping () -> Void,
        dismissKeyboard: @escaping () -> Void,
        shouldAutoCapitalize: @escaping () -> Bool = { false },
        textBeforeCursor: @escaping () -> String = { "" }
    ) {
        self.insertText = insertText
        self.deleteBackward = deleteBackward
        self.moveCursor = moveCursor
        self.advanceToNextInputMode = advanceToNextInputMode
        self.dismissKeyboard = dismissKeyboard
        self.shouldAutoCapitalize = shouldAutoCapitalize
        self.textBeforeCursor = textBeforeCursor
    }
}

struct KeyboardPalette {
    let dockBackground: Color
    let keyFill: Color
    let keyPressedFill: Color
    let secondaryFill: Color
    let secondaryPressedFill: Color
    let accentFill: Color
    let accentPressedFill: Color
    let keyText: Color
    let accentText: Color
    let keyShadow: Color
    let keyBorder: Color

    static func resolve(theme: KeyboardTheme, colorScheme: ColorScheme) -> KeyboardPalette {
        switch theme {
        case .system:
            if colorScheme == .dark {
                return KeyboardPalette(
                    dockBackground: Color.black.opacity(0.08),
                    keyFill: Color(white: 0.27),
                    keyPressedFill: Color(white: 0.40),
                    secondaryFill: Color(white: 0.18),
                    secondaryPressedFill: Color(white: 0.30),
                    accentFill: Color.accentColor,
                    accentPressedFill: Color.accentColor.opacity(0.75),
                    keyText: .white,
                    accentText: .white,
                    keyShadow: Color.black.opacity(0.45),
                    keyBorder: Color.white.opacity(0.08)
                )
            } else {
                return KeyboardPalette(
                    dockBackground: Color.black.opacity(0.04),
                    keyFill: Color.white,
                    keyPressedFill: Color(white: 0.86),
                    secondaryFill: Color(red: 0.78, green: 0.80, blue: 0.84),
                    secondaryPressedFill: Color(red: 0.68, green: 0.70, blue: 0.75),
                    accentFill: Color.accentColor,
                    accentPressedFill: Color.accentColor.opacity(0.8),
                    keyText: Color(white: 0.10),
                    accentText: .white,
                    keyShadow: Color.black.opacity(0.18),
                    keyBorder: Color.black.opacity(0.06)
                )
            }

        case .midnight:
            return KeyboardPalette(
                dockBackground: Color(red: 0.05, green: 0.06, blue: 0.09).opacity(0.45),
                keyFill: Color(red: 0.14, green: 0.16, blue: 0.22),
                keyPressedFill: Color(red: 0.24, green: 0.28, blue: 0.38),
                secondaryFill: Color(red: 0.10, green: 0.11, blue: 0.16),
                secondaryPressedFill: Color(red: 0.20, green: 0.22, blue: 0.30),
                accentFill: Color(red: 0.31, green: 0.56, blue: 0.98),
                accentPressedFill: Color(red: 0.22, green: 0.44, blue: 0.84),
                keyText: Color(red: 0.94, green: 0.96, blue: 1.0),
                accentText: .white,
                keyShadow: Color.black.opacity(0.55),
                keyBorder: Color.white.opacity(0.09)
            )

        case .slate:
            return KeyboardPalette(
                dockBackground: Color(red: 0.15, green: 0.17, blue: 0.19).opacity(0.30),
                keyFill: Color(red: 0.24, green: 0.27, blue: 0.30),
                keyPressedFill: Color(red: 0.35, green: 0.39, blue: 0.44),
                secondaryFill: Color(red: 0.18, green: 0.20, blue: 0.23),
                secondaryPressedFill: Color(red: 0.29, green: 0.32, blue: 0.36),
                accentFill: Color(red: 0.22, green: 0.68, blue: 0.62),
                accentPressedFill: Color(red: 0.17, green: 0.54, blue: 0.49),
                keyText: Color(white: 0.96),
                accentText: .white,
                keyShadow: Color.black.opacity(0.42),
                keyBorder: Color.white.opacity(0.08)
            )

        case .warmPaper:
            return KeyboardPalette(
                dockBackground: Color(red: 0.88, green: 0.85, blue: 0.80).opacity(0.35),
                keyFill: Color(red: 0.98, green: 0.96, blue: 0.92),
                keyPressedFill: Color(red: 0.89, green: 0.85, blue: 0.79),
                secondaryFill: Color(red: 0.86, green: 0.82, blue: 0.76),
                secondaryPressedFill: Color(red: 0.77, green: 0.73, blue: 0.67),
                accentFill: Color(red: 0.76, green: 0.38, blue: 0.24),
                accentPressedFill: Color(red: 0.63, green: 0.30, blue: 0.18),
                keyText: Color(red: 0.19, green: 0.16, blue: 0.14),
                accentText: .white,
                keyShadow: Color(red: 0.25, green: 0.20, blue: 0.15).opacity(0.20),
                keyBorder: Color(red: 0.25, green: 0.20, blue: 0.15).opacity(0.08)
            )
        }
    }
}

public struct SplitKeyboardView: View {
    @ObservedObject var settings: KeyboardSettingsStore
    let actions: KeyboardActions
    let showGlobeKey: Bool
    /// When non-nil, forces Landscape (`true`) or Portrait (`false`) profile (used by companion preview).
    let forcedLandscape: Bool?

    @Environment(\.colorScheme) private var colorScheme
    @State private var layer: KeyboardLayer = .letters
    @State private var shiftState: ShiftState = .shifted
    @State private var lastShiftTap: Date = .distantPast
    @State private var lastSpaceTap: Date = .distantPast

    public init(
        settings: KeyboardSettingsStore,
        actions: KeyboardActions,
        showGlobeKey: Bool = true,
        forcedLandscape: Bool? = nil
    ) {
        self.settings = settings
        self.actions = actions
        self.showGlobeKey = showGlobeKey
        self.forcedLandscape = forcedLandscape
    }

    public var body: some View {
        GeometryReader { geo in
            let isLandscape = forcedLandscape ?? (geo.size.width > geo.size.height)
            let profile = isLandscape ? settings.config.landscape : settings.config.portrait
            let palette = KeyboardPalette.resolve(theme: settings.config.theme, colorScheme: colorScheme)

            let edgeInset = CGFloat(profile.edgeInset)
            let maxHalfWidth = max(130, (geo.size.width - edgeInset * 2 - 84) * 0.5)
            let halfWidth = min(maxHalfWidth, geo.size.width * CGFloat(profile.halfWidthRatio))

            VStack(spacing: 0) {
                Spacer(minLength: 4)

                HStack(alignment: .bottom, spacing: 0) {
                    KeyboardHalfView(
                        side: .left,
                        rows: SplitKeyboardLayout.rows(
                            for: .left,
                            layer: layer,
                            shiftState: shiftState,
                            showGlobeKey: showGlobeKey
                        ),
                        profile: profile,
                        palette: palette,
                        shiftState: shiftState,
                        halfWidth: halfWidth,
                        onAction: handleAction,
                        onMoveCursor: actions.moveCursor
                    )
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(palette.dockBackground.opacity(2.2))
                    )
                    .rotationEffect(.degrees(profile.tiltDegrees), anchor: .bottomLeading)

                    Spacer(minLength: 8)

                    // Compact live up/down grip-height nudge controls
                    VStack(spacing: 8) {
                        Button {
                            nudgeBottomLift(by: 24, isLandscape: isLandscape)
                        } label: {
                            Image(systemName: "chevron.up")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(palette.keyText.opacity(0.75))
                                .frame(width: 34, height: 30)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(palette.secondaryFill.opacity(0.85))
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            nudgeBottomLift(by: -24, isLandscape: isLandscape)
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(palette.keyText.opacity(0.75))
                                .frame(width: 34, height: 30)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(palette.secondaryFill.opacity(0.85))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 10)

                    Spacer(minLength: 8)

                    KeyboardHalfView(
                        side: .right,
                        rows: SplitKeyboardLayout.rows(
                            for: .right,
                            layer: layer,
                            shiftState: shiftState,
                            showGlobeKey: showGlobeKey
                        ),
                        profile: profile,
                        palette: palette,
                        shiftState: shiftState,
                        halfWidth: halfWidth,
                        onAction: handleAction,
                        onMoveCursor: actions.moveCursor
                    )
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(palette.dockBackground.opacity(2.2))
                    )
                    .rotationEffect(.degrees(-profile.tiltDegrees), anchor: .bottomTrailing)
                }
                .padding(.horizontal, max(2, edgeInset - 4))
                .padding(.bottom, CGFloat(profile.bottomLift) + 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .background(Color.clear)
        }
        .onAppear {
            syncAutoCapitalize()
        }
    }

    private func handleAction(_ action: KeyAction) {
        if settings.config.keyClickSound {
            AudioServicesPlaySystemSound(1104)
        }

        switch action {
        case .character(let ch):
            actions.insertText(ch)
            if shiftState == .shifted {
                shiftState = .off
            }
            if layer != .letters && (ch == "." || ch == "," || ch == "!" || ch == "?") {
                // Keep numbers/symbols active unless user switches back
            }

        case .shift:
            let now = Date()
            if shiftState == .shifted && now.timeIntervalSince(lastShiftTap) < 0.35 {
                shiftState = .capsLock
            } else if shiftState == .capsLock {
                shiftState = .off
            } else if shiftState == .shifted {
                shiftState = .off
            } else {
                shiftState = .shifted
            }
            lastShiftTap = now

        case .backspace:
            actions.deleteBackward()
            syncAutoCapitalize()

        case .space:
            let now = Date()
            let before = actions.textBeforeCursor()
            if settings.config.doubleSpacePeriod,
               now.timeIntervalSince(lastSpaceTap) < 0.35,
               before.hasSuffix(" "),
               let prevChar = before.dropLast().last,
               prevChar.isLetter || prevChar.isNumber {
                actions.deleteBackward()
                actions.insertText(". ")
                if settings.config.autoCapitalize && shiftState != .capsLock {
                    shiftState = .shifted
                }
            } else {
                actions.insertText(" ")
                syncAutoCapitalize()
            }
            lastSpaceTap = now

        case .returnKey:
            actions.insertText("\n")
            if layer != .letters {
                layer = .letters
            }
            if settings.config.autoCapitalize && shiftState != .capsLock {
                shiftState = .shifted
            }

        case .switchLayer(let nextLayer):
            layer = nextLayer

        case .globe:
            actions.advanceToNextInputMode()

        case .dismiss:
            actions.dismissKeyboard()
        }
    }

    private func nudgeBottomLift(by delta: Double, isLandscape: Bool) {
        if isLandscape {
            let next = min(340, max(0, settings.config.landscape.bottomLift + delta))
            settings.config.landscape.bottomLift = next
        } else {
            let next = min(340, max(0, settings.config.portrait.bottomLift + delta))
            settings.config.portrait.bottomLift = next
        }
    }

    private func syncAutoCapitalize() {
        guard settings.config.autoCapitalize else { return }
        if shiftState == .capsLock { return }
        if actions.shouldAutoCapitalize() {
            shiftState = .shifted
        }
    }
}

private struct KeyboardHalfView: View {
    let side: SplitSide
    let rows: [[KeySpec]]
    let profile: OrientationProfile
    let palette: KeyboardPalette
    let shiftState: ShiftState
    let halfWidth: CGFloat
    let onAction: (KeyAction) -> Void
    let onMoveCursor: (Int) -> Void

    var body: some View {
        let spacing = CGFloat(profile.keySpacing)
        let keyHeight = CGFloat(profile.keyHeight)

        VStack(spacing: spacing) {
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                let totalWeight = row.reduce(CGFloat(0)) { $0 + $1.widthWeight }
                let usableWidth = max(100, halfWidth - spacing * CGFloat(max(0, row.count - 1)))

                HStack(spacing: spacing) {
                    ForEach(Array(row.enumerated()), id: \.element.id) { colIndex, spec in
                        let keyWidth = usableWidth * (spec.widthWeight / max(0.1, totalWeight))
                        let yOffset = SplitKeyboardLayout.thumbArcVerticalOffset(
                            side: side,
                            columnIndex: colIndex,
                            columnCount: row.count,
                            rowIndex: rowIndex,
                            arcCurve: profile.arcCurve
                        )

                        KeyCapButton(
                            spec: spec,
                            width: keyWidth,
                            height: keyHeight,
                            palette: palette,
                            shiftState: shiftState,
                            onAction: onAction,
                            onMoveCursor: onMoveCursor
                        )
                        .offset(y: yOffset)
                    }
                }
            }
        }
        .frame(width: halfWidth)
    }
}

private struct KeyCapButton: View {
    let spec: KeySpec
    let width: CGFloat
    let height: CGFloat
    let palette: KeyboardPalette
    let shiftState: ShiftState
    let onAction: (KeyAction) -> Void
    let onMoveCursor: (Int) -> Void

    @State private var isPressed = false
    @State private var repeatTimer: Timer?
    @State private var dragStartX: CGFloat?
    @State private var didScrubCursor = false
    @State private var lastScrubSteps = 0

    var body: some View {
        let fill = resolvedFill
        let textColor = spec.isAccent ? palette.accentText : palette.keyText

        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(fill)
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(palette.keyBorder, lineWidth: 0.75)
                )
                .shadow(color: palette.keyShadow, radius: isPressed ? 0.5 : 1.5, x: 0, y: isPressed ? 0.5 : 1.5)

            keyContent(color: textColor)
        }
        .frame(width: width, height: height)
        .scaleEffect(isPressed ? 0.95 : 1.0)
        .animation(.easeOut(duration: 0.06), value: isPressed)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if !isPressed {
                        isPressed = true
                        handlePressDown(startX: value.startLocation.x)
                    }
                    if spec.action == .space {
                        handleSpaceDrag(currentX: value.location.x)
                    }
                }
                .onEnded { _ in
                    handlePressUp()
                    isPressed = false
                }
        )
        .onDisappear {
            stopRepeatTimer()
        }
    }

    @ViewBuilder
    private func keyContent(color: Color) -> some View {
        if spec.action == .shift {
            let iconName: String = {
                switch shiftState {
                case .off: return "shift"
                case .shifted: return "shift.fill"
                case .capsLock: return "capslock.fill"
                }
            }()
            Image(systemName: iconName)
                .font(.system(size: min(21, height * 0.38), weight: .medium))
                .foregroundColor(shiftState == .off ? color : palette.accentFill)
        } else if let systemImage = spec.systemImage {
            Image(systemName: systemImage)
                .font(.system(size: min(20, height * 0.36), weight: .medium))
                .foregroundColor(color)
        } else {
            Text(spec.label)
                .font(.system(size: fontSize, weight: spec.isSecondary ? .medium : .regular, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var fontSize: CGFloat {
        if spec.action == .space {
            return min(15, height * 0.28)
        }
        if spec.label.count > 1 {
            return min(16, height * 0.30)
        }
        return min(24, height * 0.44)
    }

    private var resolvedFill: Color {
        if spec.isAccent {
            return isPressed ? palette.accentPressedFill : palette.accentFill
        }
        if spec.action == .shift && shiftState != .off {
            return isPressed ? palette.keyPressedFill : palette.keyFill
        }
        if spec.isSecondary {
            return isPressed ? palette.secondaryPressedFill : palette.secondaryFill
        }
        return isPressed ? palette.keyPressedFill : palette.keyFill
    }

    private func handlePressDown(startX: CGFloat) {
        switch spec.action {
        case .backspace:
            onAction(.backspace)
            startBackspaceRepeat()
        case .space:
            dragStartX = startX
            didScrubCursor = false
            lastScrubSteps = 0
        default:
            // Fire immediately on touch-down for crisp, zero-lag typing
            onAction(spec.action)
        }
    }

    private func handleSpaceDrag(currentX: CGFloat) {
        guard let startX = dragStartX else { return }
        let delta = currentX - startX
        let stepThreshold: CGFloat = 14
        let steps = Int(delta / stepThreshold)
        if steps != lastScrubSteps {
            didScrubCursor = true
            let diff = steps - lastScrubSteps
            lastScrubSteps = steps
            onMoveCursor(diff)
        }
    }

    private func handlePressUp() {
        stopRepeatTimer()
        if spec.action == .space && !didScrubCursor {
            onAction(.space)
        }
        dragStartX = nil
        didScrubCursor = false
        lastScrubSteps = 0
    }

    private func startBackspaceRepeat() {
        stopRepeatTimer()
        // Initial hold delay before fast delete repeat
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { _ in
            repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { _ in
                onAction(.backspace)
            }
        }
    }

    private func stopRepeatTimer() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }
}

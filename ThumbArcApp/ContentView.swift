import SwiftUI

struct ContentView: View {
    @ObservedObject var settings: KeyboardSettingsStore

    @State private var scratchpadText: String = "Try holding your iPad naturally and typing here..."
    @State private var cursorIndex: Int = 50
    @State private var editingLandscape: Bool = true
    @State private var showSetupSheet: Bool = false
    @State private var showKeyboardPreview: Bool = true

    private var activeProfileBinding: Binding<OrientationProfile> {
        Binding(
            get: { editingLandscape ? settings.config.landscape : settings.config.portrait },
            set: { newValue in
                if editingLandscape {
                    settings.config.landscape = newValue
                } else {
                    settings.config.portrait = newValue
                }
            }
        )
    }

    var body: some View {
        GeometryReader { geo in
            let currentIsLandscape = geo.size.width > geo.size.height

            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    headerBar
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial)

                    Divider()

                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            scratchpadSection
                            presetsSection
                            ergonomicSlidersSection
                            behaviorSection
                        }
                        .padding(20)
                        .padding(.bottom, showKeyboardPreview ? min(activeProfileBinding.wrappedValue.totalKeyboardHeight, geo.size.height * 0.65) + 20 : 20)
                        .frame(maxWidth: 920)
                        .frame(maxWidth: .infinity)
                    }
                }

                if showKeyboardPreview {
                    SplitKeyboardView(
                        settings: settings,
                        actions: previewActions,
                        showGlobeKey: true,
                        forcedLandscape: editingLandscape
                    )
                    .frame(height: min(activeProfileBinding.wrappedValue.totalKeyboardHeight, geo.size.height * 0.68))
                    .animation(.easeInOut(duration: 0.16), value: activeProfileBinding.wrappedValue)
                }
            }
            .onAppear {
                editingLandscape = currentIsLandscape
                cursorIndex = scratchpadText.count
            }
            .onChange(of: currentIsLandscape) { newIsLandscape in
                editingLandscape = newIsLandscape
            }
            .sheet(isPresented: $showSetupSheet) {
                SetupGuideView()
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("ThumbArc")
                    .font(.title2.weight(.bold))
                Text("Ergonomic Split iPad Keyboard")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("Orientation Profile", selection: $editingLandscape) {
                Label("Landscape", systemImage: "ipad.landscape").tag(true)
                Label("Portrait", systemImage: "ipad").tag(false)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 260)

            Button {
                showKeyboardPreview.toggle()
            } label: {
                Label(showKeyboardPreview ? "Hide Preview" : "Show Preview", systemImage: "keyboard")
            }
            .buttonStyle(.bordered)

            Button {
                showSetupSheet = true
            } label: {
                Label("Enable on iPad", systemImage: "questionmark.circle")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var scratchpadSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Live Test Pad")
                    .font(.headline)
                Spacer()
                Text("Tip: Drag left/right on either Spacebar to move the cursor")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Clear") {
                    scratchpadText = ""
                    cursorIndex = 0
                }
                .font(.caption.weight(.medium))
            }

            Text(attributedScratchpad)
                .font(.body)
                .frame(maxWidth: .infinity, minHeight: 68, alignment: .topLeading)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemBackground))
                )
        }
    }

    private var attributedScratchpad: String {
        let clamped = max(0, min(cursorIndex, scratchpadText.count))
        let idx = scratchpadText.index(scratchpadText.startIndex, offsetBy: clamped)
        var copy = scratchpadText
        copy.insert("▎", at: idx)
        return copy
    }

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Quick Presets")
                    .font(.headline)
                Spacer()
                Button("Reset Defaults") {
                    settings.resetToDefaults()
                }
                .font(.caption)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 185), spacing: 10)], spacing: 10) {
                ForEach(ErgonomicPreset.allCases) { preset in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            settings.applyPreset(preset)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(preset.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(preset.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(uiColor: .secondarySystemBackground))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var ergonomicSlidersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(editingLandscape ? "Landscape Grip Geometry" : "Portrait Grip Geometry")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 16)], spacing: 14) {
                sliderCard(
                    title: "Thumb Arc Curve",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.arcCurve * 100))%",
                    value: activeProfileBinding.arcCurve,
                    range: 0.0...1.0,
                    step: 0.05
                )

                sliderCard(
                    title: "Inward Tilt Angle",
                    valueText: String(format: "%.1f°", activeProfileBinding.wrappedValue.tiltDegrees),
                    value: activeProfileBinding.tiltDegrees,
                    range: 0.0...14.0,
                    step: 0.5
                )

                sliderCard(
                    title: "Half Width (Thumb Reach)",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.halfWidthRatio * 100))%",
                    value: activeProfileBinding.halfWidthRatio,
                    range: 0.28...0.47,
                    step: 0.01
                )

                sliderCard(
                    title: "Key Height",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.keyHeight)) pt",
                    value: activeProfileBinding.keyHeight,
                    range: 44...70,
                    step: 2
                )

                sliderCard(
                    title: "Key Spacing",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.keySpacing)) pt",
                    value: activeProfileBinding.keySpacing,
                    range: 3...12,
                    step: 1
                )

                sliderCard(
                    title: "Bottom Lift (Grip Height)",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.bottomLift)) pt",
                    value: activeProfileBinding.bottomLift,
                    range: 0...340,
                    step: 4
                )

                sliderCard(
                    title: "Bezel Edge Margin",
                    valueText: "\(Int(activeProfileBinding.wrappedValue.edgeInset)) pt",
                    value: activeProfileBinding.edgeInset,
                    range: 4...28,
                    step: 2
                )
            }
        }
    }

    private func sliderCard(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(valueText)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: step)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private var behaviorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Style & Typing Aids")
                .font(.headline)

            VStack(spacing: 12) {
                HStack {
                    Text("Theme")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Picker("Theme", selection: $settings.config.theme) {
                        ForEach(KeyboardTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 360)
                }

                Divider()
                Toggle("Auto-Capitalize New Sentences", isOn: $settings.config.autoCapitalize)
                Toggle("Double-Space for Period (. )", isOn: $settings.config.doubleSpacePeriod)
                Toggle("Key Click Sound", isOn: $settings.config.keyClickSound)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
            )
        }
    }

    private var previewActions: KeyboardActions {
        KeyboardActions(
            insertText: { text in
                let clamped = max(0, min(cursorIndex, scratchpadText.count))
                let idx = scratchpadText.index(scratchpadText.startIndex, offsetBy: clamped)
                scratchpadText.insert(contentsOf: text, at: idx)
                cursorIndex = clamped + text.count
            },
            deleteBackward: {
                let clamped = max(0, min(cursorIndex, scratchpadText.count))
                guard clamped > 0 else { return }
                let removeIdx = scratchpadText.index(scratchpadText.startIndex, offsetBy: clamped - 1)
                scratchpadText.remove(at: removeIdx)
                cursorIndex = clamped - 1
            },
            moveCursor: { offset in
                cursorIndex = max(0, min(scratchpadText.count, cursorIndex + offset))
            },
            advanceToNextInputMode: {
                // In the live preview, globe toggles Landscape/Portrait preview
                editingLandscape.toggle()
            },
            dismissKeyboard: {
                showKeyboardPreview = false
            },
            shouldAutoCapitalize: {
                let before = textBeforePreviewCursor()
                if before.isEmpty || before.hasSuffix("\n") { return true }
                let trimmed = before.trimmingCharacters(in: .whitespaces)
                if before.hasSuffix(" "), let last = trimmed.last, ".!?".contains(last) {
                    return true
                }
                return false
            },
            textBeforeCursor: {
                textBeforePreviewCursor()
            }
        )
    }

    private func textBeforePreviewCursor() -> String {
        let clamped = max(0, min(cursorIndex, scratchpadText.count))
        return String(scratchpadText.prefix(clamped))
    }
}

private struct SetupGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("1. Add ThumbArc Keyboard") {
                    Text("Open iPad Settings → General → Keyboard → Keyboards → Add New Keyboard… and choose ThumbArc.")
                }
                Section("2. Sync Your Custom Ergonomic Settings") {
                    Text("Tap ThumbArc in the Keyboards list and enable \"Allow Full Access\". ThumbArc makes zero network requests and never collects keystrokes — Full Access is only used so iPadOS lets this companion app share your slider settings with the keyboard.")
                }
                Section("3. Switch Keyboards Anytime") {
                    Text("Tap and hold the Globe icon in any app (Messages, Notes, Safari, etc.) and select ThumbArc.")
                }
            }
            .navigationTitle("Enable ThumbArc")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

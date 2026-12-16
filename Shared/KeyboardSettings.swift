import Foundation
import SwiftUI

/// Orientation-specific ergonomic tuning so Landscape and Portrait grips
/// can each have their own ideal thumb reach, curve, key size, and lift.
public struct OrientationProfile: Codable, Equatable {
    /// 0.0 = flat split rows, 1.0 = pronounced ergonomic thumb arc.
    public var arcCurve: Double
    /// Inward fan angle in degrees for each half (0...16).
    public var tiltDegrees: Double
    /// Fraction of screen width occupied by each half (0.26...0.48).
    public var halfWidthRatio: Double
    /// Height of each letter key in points (42...72).
    public var keyHeight: Double
    /// Spacing between keys in points (3...12).
    public var keySpacing: Double
    /// Extra lift above the bottom edge in points (0...72) to match hand grip height.
    public var bottomLift: Double
    /// Outer edge margin from the bezel in points (4...28).
    public var edgeInset: Double

    public static let defaultLandscape = OrientationProfile(
        arcCurve: 0.60,
        tiltDegrees: 6.0,
        halfWidthRatio: 0.34,
        keyHeight: 56,
        keySpacing: 6,
        bottomLift: 130,
        edgeInset: 10
    )

    public static let defaultPortrait = OrientationProfile(
        arcCurve: 0.50,
        tiltDegrees: 4.5,
        halfWidthRatio: 0.44,
        keyHeight: 54,
        keySpacing: 5,
        bottomLift: 150,
        edgeInset: 6
    )

    /// Total vertical height needed by the keyboard container for this profile.
    public var totalKeyboardHeight: CGFloat {
        // 4 rows + spacing + top/bottom padding + arc vertical travel + bottom lift
        let rowsHeight = CGFloat(keyHeight) * 4.0 + CGFloat(keySpacing) * 3.0
        let arcAllowance = CGFloat(arcCurve) * 28.0 + CGFloat(tiltDegrees) * 1.4
        let chromePadding: CGFloat = 44.0
        return rowsHeight + arcAllowance + chromePadding + CGFloat(bottomLift)
    }
}

public enum KeyboardTheme: String, Codable, CaseIterable, Identifiable {
    case system
    case midnight
    case slate
    case warmPaper

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "Adaptive"
        case .midnight: return "Midnight"
        case .slate: return "Slate"
        case .warmPaper: return "Warm Paper"
        }
    }
}

public enum ErgonomicPreset: String, CaseIterable, Identifiable {
    case naturalArc = "Natural Arc"
    case midScreen = "Mid-Screen Grip"
    case classicSplit = "Classic Split"
    case bigTargets = "Big Targets"

    public var id: String { rawValue }

    public var subtitle: String {
        switch self {
        case .naturalArc: return "Curved thumb sweep, raised for side grip"
        case .midScreen: return "Floating high up the screen for mid-edge grip"
        case .classicSplit: return "Flat split QWERTY pinned to both edges"
        case .bigTargets: return "Larger keys and wider hit areas"
        }
    }

    public func profiles() -> (landscape: OrientationProfile, portrait: OrientationProfile) {
        switch self {
        case .naturalArc:
            return (.defaultLandscape, .defaultPortrait)
        case .midScreen:
            return (
                OrientationProfile(arcCurve: 0.65, tiltDegrees: 7.0, halfWidthRatio: 0.34, keyHeight: 56, keySpacing: 6, bottomLift: 210, edgeInset: 10),
                OrientationProfile(arcCurve: 0.55, tiltDegrees: 5.5, halfWidthRatio: 0.44, keyHeight: 54, keySpacing: 5, bottomLift: 250, edgeInset: 6)
            )
        case .classicSplit:
            return (
                OrientationProfile(arcCurve: 0.0, tiltDegrees: 0.0, halfWidthRatio: 0.35, keyHeight: 56, keySpacing: 6, bottomLift: 110, edgeInset: 10),
                OrientationProfile(arcCurve: 0.0, tiltDegrees: 0.0, halfWidthRatio: 0.44, keyHeight: 54, keySpacing: 5, bottomLift: 130, edgeInset: 6)
            )
        case .bigTargets:
            return (
                OrientationProfile(arcCurve: 0.55, tiltDegrees: 5.0, halfWidthRatio: 0.39, keyHeight: 64, keySpacing: 7, bottomLift: 130, edgeInset: 8),
                OrientationProfile(arcCurve: 0.45, tiltDegrees: 3.5, halfWidthRatio: 0.46, keyHeight: 62, keySpacing: 5, bottomLift: 150, edgeInset: 4)
            )
        }
    }
}

public struct KeyboardConfiguration: Codable, Equatable {
    public var landscape: OrientationProfile
    public var portrait: OrientationProfile
    public var theme: KeyboardTheme
    public var autoCapitalize: Bool
    public var doubleSpacePeriod: Bool
    public var keyClickSound: Bool
    public var showCenterHints: Bool

    public static let `default` = KeyboardConfiguration(
        landscape: .defaultLandscape,
        portrait: .defaultPortrait,
        theme: .system,
        autoCapitalize: true,
        doubleSpacePeriod: true,
        keyClickSound: true,
        showCenterHints: false
    )
}

/// Persists configuration in the shared App Group so changes made in the
/// companion app immediately take effect in the system keyboard extension.
public final class KeyboardSettingsStore: ObservableObject {
    public static let appGroupID = "group.com.frederickrohn.thumbarc"
    private static let storageKey = "thumbarc.keyboard.configuration.v1"

    @Published public var config: KeyboardConfiguration {
        didSet {
            save()
        }
    }

    private let defaults: UserDefaults

    public init() {
        if let groupDefaults = UserDefaults(suiteName: Self.appGroupID) {
            self.defaults = groupDefaults
        } else {
            self.defaults = .standard
        }
        self.config = Self.load(from: defaults)
    }

    public func reload() {
        let latest = Self.load(from: defaults)
        if latest != config {
            config = latest
        }
    }

    public func applyPreset(_ preset: ErgonomicPreset) {
        let pair = preset.profiles()
        config.landscape = pair.landscape
        config.portrait = pair.portrait
    }

    public func resetToDefaults() {
        config = .default
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> KeyboardConfiguration {
        guard
            let data = defaults.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode(KeyboardConfiguration.self, from: data)
        else {
            return .default
        }
        return decoded
    }
}

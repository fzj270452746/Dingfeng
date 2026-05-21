//
//  PlayStyle.swift
//  Peak
//
//  Defines available gameplay styles and persistent user preferences.
//

import Foundation

/// Describes the available play styles governing tile interaction rules.
enum PlayStyle: String, CaseIterable {
    case traditional = "traditional"
    case pairElimination = "pair_elimination"

    // MARK: - Metadata

    /// User-facing label for this play style.
    var label: String {
        let labels: [PlayStyle: String] = [
            .traditional: "Classic",
            .pairElimination: "Match & Clear"
        ]
        return labels[self]!
    }

    /// Concise overview explaining the play style's core mechanic.
    var briefOverview: String {
        let overviews: [PlayStyle: String] = [
            .traditional: "Tap tiles multiple times to clear",
            .pairElimination: "Tap matching tiles; delete mismatches"
        ]
        return overviews[self]!
    }

    /// Emoji icon representing this play style visually.
    var modeIcon: String {
        switch self {
        case .traditional:
            return "🀄"
        case .pairElimination:
            return "🎯"
        }
    }

    /// Whether this mode relies on matching pairs of identical tiles.
    var requiresMatching: Bool {
        self == .pairElimination
    }

    /// Total number of available play styles.
    static var styleCount: Int {
        allCases.count
    }

    // MARK: - Deserialization

    /// Decodes a stored raw string into a PlayStyle instance.
    /// Returns `.traditional` if the input cannot be matched.
    static func decode(from raw: String?) -> PlayStyle {
        guard let value = raw,
              let resolved = PlayStyle(rawValue: value) else {
            return .traditional
        }
        return resolved
    }
}

// MARK: - PlayerPreferences

/// Manages persistent storage of player's selected challenge level and play style.
enum PlayerPreferences {
    private static let challengeStorageKey = "peak_selected_difficulty"
    private static let styleStorageKey = "peak_selected_game_mode"

    private static var store: UserDefaults { .standard }

    /// The player's persisted challenge level selection.
    static var selectedDifficulty: ChallengeLevel {
        get {
            let persisted = store.string(forKey: challengeStorageKey)
            return ChallengeLevel.resolve(from: persisted)
        }
        set {
            store.set(newValue.rawValue, forKey: challengeStorageKey)
        }
    }

    /// The player's persisted play style selection.
    static var selectedGameMode: PlayStyle {
        get {
            let persisted = store.string(forKey: styleStorageKey)
            return PlayStyle.decode(from: persisted)
        }
        set {
            store.set(newValue.rawValue, forKey: styleStorageKey)
        }
    }

    /// Resets all preferences to their default values.
    static func restoreDefaults() {
        store.removeObject(forKey: challengeStorageKey)
        store.removeObject(forKey: styleStorageKey)
    }

    /// Returns a diagnostic summary of current preference state.
    static var diagnosticSummary: String {
        "Difficulty: \(selectedDifficulty.title) | Mode: \(selectedGameMode.label)"
    }
}

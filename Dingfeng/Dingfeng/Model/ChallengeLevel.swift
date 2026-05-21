//
//  ChallengeLevel.swift
//  Peak
//
//  Defines the tiered challenge system for gameplay intensity.
//

import Foundation
import CoreGraphics

/// Protocol defining the contract for difficulty parameter providers.
protocol ChallengeTuning {
    var baseDropInterval: TimeInterval { get }
    var floorDropInterval: TimeInterval { get }
    var dropAcceleration: TimeInterval { get }
    var weightFactor: CGFloat { get }
    var goldenOdds: Double { get }
    var barrierOdds: Double { get }
    var explosiveOdds: Double { get }
    var alertThreshold: CGFloat { get }
}

/// Represents the intensity tier selected by the player.
/// Each tier governs spawn timing, physics, and special tile probabilities.
enum ChallengeLevel: String, CaseIterable, ChallengeTuning {
    case beginner = "beginner"
    case intermediate = "intermediate"
    case expert = "expert"

    // MARK: - Parameter Tables (dictionary-driven)

    private typealias Params = (
        interval: TimeInterval,
        floor: TimeInterval,
        step: TimeInterval,
        weight: CGFloat,
        golden: Double,
        barrier: Double,
        explosive: Double,
        alert: CGFloat
    )

    private static let parameterTable: [ChallengeLevel: Params] = [
        .beginner:     (2.4, 1.0, 0.04, 0.85, 0.20, 0.05, 0.08, 0.72),
        .intermediate: (2.0, 0.8, 0.05, 1.0,  0.15, 0.10, 0.10, 0.75),
        .expert:       (1.5, 0.55, 0.06, 1.2,  0.10, 0.18, 0.12, 0.78)
    ]

    private var tuning: Params {
        Self.parameterTable[self]!
    }

    // MARK: - Display

    /// Human-readable title for the challenge tier.
    var title: String {
        let mapping: [ChallengeLevel: String] = [
            .beginner: "Easy",
            .intermediate: "Normal",
            .expert: "Hard"
        ]
        return mapping[self] ?? rawValue.capitalized
    }

    /// English description of what this tier entails.
    var descriptionText: String {
        switch self {
        case .beginner:
            return "A relaxed pace suitable for newcomers. Tiles fall gently with generous intervals."
        case .intermediate:
            return "Balanced challenge with moderate speed. Obstacles appear at a fair rate."
        case .expert:
            return "Intense gameplay with rapid spawning and heavy gravity. Only for seasoned players."
        }
    }

    // MARK: - ChallengeTuning Conformance

    /// Starting interval between consecutive tile spawns (seconds).
    var baseDropInterval: TimeInterval { tuning.interval }

    /// Minimum achievable spawn interval after progressive acceleration.
    var floorDropInterval: TimeInterval { tuning.floor }

    /// Amount subtracted from spawn interval each acceleration cycle.
    var dropAcceleration: TimeInterval { tuning.step }

    /// Multiplier applied to the physics gravity vector.
    var weightFactor: CGFloat { tuning.weight }

    /// Probability [0,1] of spawning a score-multiplier tile.
    var goldenOdds: Double { tuning.golden }

    /// Probability [0,1] of spawning an obstacle tile.
    var barrierOdds: Double { tuning.barrier }

    /// Probability [0,1] of spawning an explosive (bomb) tile.
    var explosiveOdds: Double { tuning.explosive }

    /// Screen-height ratio at which the danger warning activates.
    var alertThreshold: CGFloat { tuning.alert }

    // MARK: - Derived Metrics

    /// Composite difficulty multiplier combining timing tension and hazard density.
    /// Higher values indicate a more punishing configuration.
    var difficultyMultiplier: Double {
        let timingPressure = (2.4 - baseDropInterval) / 2.4
        let hazardDensity = barrierOdds + explosiveOdds
        let gravityPenalty = Double(weightFactor - 0.85) / 0.35
        return 1.0 + timingPressure + hazardDensity + gravityPenalty * 0.5
    }

    /// The ordinal index of this tier (0-based).
    var tierIndex: Int {
        Self.allCases.firstIndex(of: self) ?? 0
    }

    // MARK: - Resolution

    /// Attempts to resolve a stored string into a valid challenge level.
    /// Falls back to `.intermediate` when the input is nil or unrecognized.
    static func resolve(from stored: String?) -> ChallengeLevel {
        guard let candidate = stored else { return .intermediate }
        return ChallengeLevel(rawValue: candidate) ?? .intermediate
    }

    /// Computes the spawn interval for a given elapsed round count.
    func computeInterval(afterRounds rounds: Int) -> TimeInterval {
        let reduced = baseDropInterval - (dropAcceleration * Double(rounds))
        return max(reduced, floorDropInterval)
    }
}

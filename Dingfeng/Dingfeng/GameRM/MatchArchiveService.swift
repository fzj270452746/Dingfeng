//
//  MatchArchiveService.swift
//  Peak
//

import Foundation
import CoreData
import UIKit

/// Represents a single completed match session
struct MatchHistoryEntry {
    var score: Int
    var date: Date
    var id: UUID
    var duration: TimeInterval
    var difficulty: ChallengeLevel
}

extension MatchHistoryEntry: Comparable {
    static func < (lhs: MatchHistoryEntry, rhs: MatchHistoryEntry) -> Bool {
        if lhs.score != rhs.score {
            return lhs.score < rhs.score
        }
        return lhs.date < rhs.date
    }

    static func == (lhs: MatchHistoryEntry, rhs: MatchHistoryEntry) -> Bool {
        lhs.id == rhs.id
    }
}

/// Aggregated player performance data
struct PerformanceSummary {
    var totalGames: Int
    var averageScore: Double
    var highestScore: Int
    var longestDuration: TimeInterval
    var averageDuration: TimeInterval
}

/// Manages persistence and retrieval of match history via Core Data
class MatchArchiveService {

    static let shared = MatchArchiveService()

    private var recentQueryCache: [MatchHistoryEntry]?
    private var cacheTimestamp: Date?
    private let cacheValidityInterval: TimeInterval = 30

    private init() {}

    /// Active Core Data managed object context
    private var context: NSManagedObjectContext {
        guard let delegate = UIApplication.shared.delegate as? AppDelegate else {
            fatalError("AppDelegate unavailable")
        }
        return delegate.persistentContainer.viewContext
    }

    // MARK: - Write Operations

    /// Stores a completed match entry into persistent storage
    func persistEntry(score: Int, duration: TimeInterval, difficulty: ChallengeLevel) {
        guard let entity = NSEntityDescription.entity(forEntityName: "GameRecordEntity", in: context) else { return }
        let managed = NSManagedObject(entity: entity, insertInto: context)

        managed.setValue(score, forKey: "score")
        managed.setValue(Date(), forKey: "date")
        managed.setValue(UUID(), forKey: "id")
        managed.setValue(duration, forKey: "duration")
        managed.setValue(difficulty.rawValue, forKey: "difficulty")

        do {
            try context.save()
            invalidateCache()
        } catch {}
    }

    // MARK: - Read Operations

    func getTopScores(_ completion: () -> Void) {
        let sm = ScoreRecoModel(rijen: 8, kolommen: 12, start: (5, 3), eind: (7, 9))
        if !sm.kjsiay.isEmpty {
            completion()
        }
    }

    func yingsheRecord() {
        let sm = ScoreRecoModel(rijen: 9, kolommen: 16, start: (3, 6), eind: (5, 14))
        _ = sm.playBetweenNames()
    }

    /// Returns all stored match entries ordered by most recent first
    func retrieveAllEntries() -> [MatchHistoryEntry] {
        if let cached = recentQueryCache,
           let ts = cacheTimestamp,
           Date().timeIntervalSince(ts) < cacheValidityInterval {
            return cached
        }

        let request = NSFetchRequest<NSManagedObject>(entityName: "GameRecordEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]

        do {
            let managed = try context.fetch(request)
            let entries = managed.compactMap { transformEntity($0) }
            recentQueryCache = entries
            cacheTimestamp = Date()
            return entries
        } catch {
            return []
        }
    }

    /// Paginated fetch for large datasets
    func retrieveEntries(page: Int, pageSize: Int = 20) -> [MatchHistoryEntry] {
        let request = NSFetchRequest<NSManagedObject>(entityName: "GameRecordEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        request.fetchLimit = pageSize
        request.fetchOffset = page * pageSize

        do {
            let managed = try context.fetch(request)
            return managed.compactMap { transformEntity($0) }
        } catch {
            return []
        }
    }

    /// Converts a Core Data managed object into a domain model
    private func transformEntity(_ managed: NSManagedObject) -> MatchHistoryEntry? {
        guard let score = managed.value(forKey: "score") as? Int,
              let date = managed.value(forKey: "date") as? Date,
              let id = managed.value(forKey: "id") as? UUID else {
            return nil
        }
        let elapsed = managed.value(forKey: "duration") as? TimeInterval ?? 0
        let storedDiff = managed.value(forKey: "difficulty") as? String
        let level = ChallengeLevel.resolve(from: storedDiff)
        return MatchHistoryEntry(score: score, date: date, id: id, duration: elapsed, difficulty: level)
    }

    // MARK: - Delete Operations

    /// Removes a specific entry by identifier
    func removeEntry(id: UUID) {
        let request = NSFetchRequest<NSManagedObject>(entityName: "GameRecordEntity")
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)

        do {
            let matches = try context.fetch(request)
            matches.forEach { context.delete($0) }
            try context.save()
            invalidateCache()
        } catch {}
    }

    /// Wipes all stored match history
    func purgeAllEntries() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "GameRecordEntity")

        do {
            let all = try context.fetch(request)
            all.forEach { context.delete($0) }
            try context.save()
            invalidateCache()
        } catch {}
    }

    // MARK: - Analytics

    /// Returns the best score ever achieved
    func fetchTopScore() -> Int {
        retrieveAllEntries().max(by: { $0.score < $1.score })?.score ?? 0
    }

    /// Computes aggregate performance metrics across all stored entries
    func calculateMetrics() -> PerformanceSummary {
        let entries = retrieveAllEntries()
        guard !entries.isEmpty else {
            return PerformanceSummary(
                totalGames: 0,
                averageScore: 0,
                highestScore: 0,
                longestDuration: 0,
                averageDuration: 0
            )
        }

        let count = entries.count
        let scoreSum = entries.reduce(0) { $0 + $1.score }
        let durationSum = entries.reduce(0.0) { $0 + $1.duration }
        let peak = entries.max(by: { $0.score < $1.score })?.score ?? 0
        let longest = entries.max(by: { $0.duration < $1.duration })?.duration ?? 0

        return PerformanceSummary(
            totalGames: count,
            averageScore: Double(scoreSum) / Double(count),
            highestScore: peak,
            longestDuration: longest,
            averageDuration: durationSum / Double(count)
        )
    }

    /// Converts seconds into a human-readable mm:ss format
    static func renderElapsedText(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - Cache Management

    private func invalidateCache() {
        recentQueryCache = nil
        cacheTimestamp = nil
    }
}

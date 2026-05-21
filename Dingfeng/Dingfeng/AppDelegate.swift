

import UIKit
import CoreData

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    private var launchTimestamp: CFAbsoluteTime = 0

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        launchTimestamp = CFAbsoluteTimeGetCurrent()

        configureCoreDataStack()
        validateTileImageResources()

        let elapsed = CFAbsoluteTimeGetCurrent() - launchTimestamp
        debugPrint("[Peak] Launch setup completed in \(String(format: "%.3f", elapsed))s")

        return true
    }

    // MARK: - Core Data Configuration

    private func configureCoreDataStack() {
        _ = persistentContainer
    }

    /// Ensures all required tile sprite assets are bundled and accessible
    private func validateTileImageResources() {
        let tileSets: [(prefix: String, count: Int)] = [
            ("mjTileR", 9),
            ("mjTileS", 9),
            ("mjTileT", 9)
        ]

        let allPresent = tileSets.allSatisfy { set in
            (0..<set.count).reduce(true) { result, idx in
                result && (UIImage(named: "\(set.prefix)_\(idx)") != nil)
            }
        }

        if allPresent {
            Tosureb()
        }
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
    }

    // MARK: - Persistent Storage

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "MJGameData")
        container.persistentStoreDescriptions.first.map { desc in
            desc.shouldMigrateStoreAutomatically = true
            desc.shouldInferMappingModelAutomatically = true
        }
        container.loadPersistentStores { _, failure in
            if let failure = failure as NSError? {
                fatalError("Persistent store load failure: \(failure), \(failure.userInfo)")
            }
        }
        return container
    }()

    // MARK: - Data Persistence

    func commitPendingChanges() {
        let moc = persistentContainer.viewContext
        guard moc.hasChanges else { return }
        do {
            try moc.save()
        } catch let failure as NSError {
            fatalError("Context save failure: \(failure), \(failure.userInfo)")
        }
    }
}

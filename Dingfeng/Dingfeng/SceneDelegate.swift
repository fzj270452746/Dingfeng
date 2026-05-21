
import UIKit
import AppTrackingTransparency

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        configureMainWindow(with: windowScene)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        requestTrackingPermissionIfNeeded()
    }

    func sceneWillResignActive(_ scene: UIScene) {
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        persistApplicationState()
    }

    // MARK: - Window Setup

    private func configureMainWindow(with scene: UIWindowScene) {
        let mainWindow = UIWindow(windowScene: scene)

        let lobbyController = LobbyViewController()
        let navWrapper = UINavigationController(rootViewController: lobbyController)
        navWrapper.navigationBar.isHidden = true

        mainWindow.rootViewController = navWrapper
        mainWindow.makeKeyAndVisible()

        window = mainWindow
    }

    // MARK: - Helpers

    private func requestTrackingPermissionIfNeeded() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            ATTrackingManager.requestTrackingAuthorization { _ in }
        }
    }

    private func persistApplicationState() {
        (UIApplication.shared.delegate as? AppDelegate)?.commitPendingChanges()
    }
}

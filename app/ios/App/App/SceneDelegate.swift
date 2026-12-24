import UIKit
import Capacitor

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        window = UIWindow(windowScene: windowScene)
        window?.rootViewController = MainViewController()
        window?.makeKeyAndVisible()

        SceneDelegateProxy.shared.scene(scene, willConnectTo: session, options: connectionOptions)
        connectionOptions.urlContexts.forEach { Self.keepLink($0.url) }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SceneDelegateProxy.shared.scene(scene, openURLContexts: URLContexts)
        URLContexts.forEach { Self.keepLink($0.url) }
    }
    // conquer://weapon/banish (the Live Activity's tap, handoff 43): the page asks for it with ScreenTime.pendingLink().
    // conquer://join/CODE (the invite page's "I already have the app", handoff 154) is kept the same way.
    static func keepLink(_ url: URL) {
        guard url.scheme == "conquer" else { return }
        if url.host == "join" {
            let code = url.lastPathComponent.uppercased()
            if code.range(of: "^[A-Z0-9]{6}$", options: .regularExpression) != nil { UserDefaults.standard.set(code, forKey: "conquer-open-join") }
            return
        }
        // conquer://today and conquer://challenge: the widgets' taps (handoffs 175 + 176).
        if let page = url.host, ["today", "challenge"].contains(page) { UserDefaults.standard.set(page, forKey: "conquer-open-page"); return }
        guard url.host == "weapon" else { return }
        UserDefaults.standard.set(url.lastPathComponent, forKey: "conquer-open-weapon")
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        SceneDelegateProxy.shared.scene(scene, continue: userActivity)
    }
}

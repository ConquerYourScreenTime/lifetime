import ManagedSettings
import Foundation

// Buttons on the shield. "Hold the line" / "Close" closes the app. On the Sentry, the second button starts a 5-second
// pause; a tap after the pause lets the player in for 15 minutes. Fortress, Banish, Ceasefire and Treasury can't be skipped here.
class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(action, Weapons.tokenKey(application), Weapons.why(application)))
    }
    // Websites get the same Sentry wait and pass as apps, kept per site ("w:...").
    override func handle(action: ShieldAction, for webDomain: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(action, Weapons.tokenKey(webDomain), Weapons.why(nil, web: webDomain)))
    }
    override func handle(action: ShieldAction, for category: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(action, Weapons.tokenKey(category), Weapons.why(nil, category: category)))
    }
    private func respond(_ action: ShieldAction, _ key: String, _ why: Weapons.Why) -> ShieldActionResponse {
        if action == .primaryButtonPressed, case .sentry = why { Weapons.countHold() }
        guard action == .secondaryButtonPressed, case .sentry = why else { Weapons.log("shield tap " + (action == .primaryButtonPressed ? "hold" : "enter")); return .close }
        let waited = Weapons.sentryWaitStarted(key)
        if waited == 0 { Weapons.log("shield tap enter, wait started"); Weapons.sentryStartWait(key); Weapons.sentryReadyNote(); return .defer }
        if Weapons.now() - waited < Weapons.enterDelay { Weapons.log("shield tap enter, still waiting"); return .defer }
        Weapons.log("shield tap enter, pass")
        Weapons.sentryPass(key)
        return .defer
    }
}

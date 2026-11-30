import ManagedSettings
import ManagedSettingsUI
import UIKit

// The screen iOS shows over a locked app (design handoff boards D1 and section 20). Words only, no prices and no upsell.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private let ink = UIColor(red: 236 / 255, green: 228 / 255, blue: 208 / 255, alpha: 1)        // ivory #ECE4D0
    private let dim = UIColor(white: 1, alpha: 0.62)
    private let bg = UIColor(red: 13 / 255, green: 13 / 255, blue: 15 / 255, alpha: 1)            // #0D0D0F
    private let btnInk = UIColor(red: 236 / 255, green: 228 / 255, blue: 208 / 255, alpha: 1)       // ivory label (iOS drew a dark one white)
    private let btnBg = UIColor(red: 106 / 255, green: 26 / 255, blue: 38 / 255, alpha: 1)         // #6A1A26 deep oxblood (Matthew 2026-11-28)
    private let gold = UIColor(red: 0.79, green: 0.65, blue: 0.29, alpha: 1)

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        note("app " + (application.bundleIdentifier ?? "?"))
        return make(application.token, category: nil, name: application.localizedDisplayName)
    }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        note("app in group " + (application.bundleIdentifier ?? "?"))
        return make(application.token, category: category.token, name: application.localizedDisplayName)
    }
    // TestFlight Screen Time check: a "shield ..." line each time iOS asks this extension for a shield, so a plain Apple
    // "Restricted" alert with no line next to it means iOS never called us.
    private func note(_ what: String) { Weapons.log("shield " + what) }
    // Websites in Safari: the same shields as apps, named by the site (Matthew 2026-11-30).
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        note("site"); return make(nil, category: nil, name: webDomain.domain, web: webDomain.token)
    }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        note("site in group"); return make(nil, category: category.token, name: webDomain.domain, web: webDomain.token)
    }

    // The app icon crown with its gold glow (handoff section 21). Every shield uses it.
    private func crown() -> UIImage? { UIImage(named: "SentryCrown") ?? UIImage(systemName: "crown.fill")?.withTintColor(gold, renderingMode: .alwaysOriginal) }
    private func locked(_ title: String, _ sub: String) -> ShieldConfiguration {
        ShieldConfiguration(backgroundBlurStyle: nil, backgroundColor: bg, icon: crown(),
                            title: .init(text: title, color: ink), subtitle: .init(text: sub + " Anything you didn't pick stays open. Emergency calls always work.", color: dim),
                            primaryButtonLabel: .init(text: "Close", color: btnInk), primaryButtonBackgroundColor: btnBg)
    }
    private func points() -> Int {
        let d = Weapons.d, day = Weapons.dayString()
        let red = d?.integer(forKey: "fmin-red-" + day) ?? 0, orange = d?.integer(forKey: "fmin-orange-" + day) ?? 0
        return max(0, 1000 - (red / 15) * 40 - (orange / 15) * 20)
    }

    // The app's real color, from the player's picks: "red", "orange", or "" for an app with no color.
    private func tier(_ token: ApplicationToken?, category: ActivityCategoryToken?, web: WebDomainToken? = nil) -> String {
        for t in ["red", "orange"] {
            guard let s = Weapons.selection("tier-" + t) else { continue }
            if let a = token, s.applicationTokens.contains(a) { return t }
            if let c = category, s.categoryTokens.contains(c) { return t }
            if let w = web, s.webDomainTokens.contains(w) { return t }
        }
        return ""
    }

    private func make(_ token: ApplicationToken?, category: ActivityCategoryToken?, name: String?, web: WebDomainToken? = nil) -> ShieldConfiguration {
        switch Weapons.why(token, category: category, web: web) {
        case .fortress(let u): return locked("Fortress mode", "Everything on your list is locked until \(Weapons.clock(u)).")
        case .banish(let u): return locked("Banished", "Everything on your list is gone until \(Weapons.clock(u)).")
        case .ceasefire(let u): return locked("Ceasefire", u.map { "Everything on your list is locked until \(Weapons.clock($0))." } ?? "Everything on your list is locked for now.")
        case .treasury: return locked("Treasury is empty", "Everything on your list is locked until midnight.")
        case .sentry:
            let app = name ?? (web == nil ? "This app" : "This site")
            // A whole-category lock reports the category to the button handler, so the pause is kept per category then.
            let byApp = token.map { Weapons.sentryTarget()?.applicationTokens.contains($0) ?? false } ?? false
            // A site always keeps its own key: the button handler only ever hears which site, never its category.
            let key = web.map { Weapons.tokenKey($0) } ?? (byApp ? Weapons.tokenKey(token!) : category.map { Weapons.tokenKey($0) } ?? token.map { Weapons.tokenKey($0) } ?? "")
            let waited = Weapons.sentryWaitStarted(key)
            let ready = waited > 0 && Weapons.now() - waited >= 5
            let first: String
            switch tier(token, category: category, web: web) {
            case "red": first = "\(app) is \(web == nil ? "a Red app" : "on your Red list"). 15 minutes captures 40 soldiers. Enter anyway?"
            case "orange": first = "\(app) is \(web == nil ? "an Orange app" : "on your Orange list"). 15 minutes captures 20 soldiers. Enter anyway?"
            default: first = "The Sentry stands guard over \(app). Enter anyway?"
            }
            let sub = waited == 0 ? first
                : ready ? "Still want it? You can go in for 15 minutes." : "Take a breath. Wait 5 seconds, then tap Enter."
            return ShieldConfiguration(backgroundBlurStyle: nil, backgroundColor: bg, icon: crown(),
                                       title: .init(text: points() <= 0 ? "Your army is spent for today" : "Your army stands \(NumberFormatter.localizedString(from: NSNumber(value: points()), number: .decimal)) strong today", color: ink),
                                       subtitle: .init(text: sub, color: dim),
                                       primaryButtonLabel: .init(text: "Hold the line", color: btnInk), primaryButtonBackgroundColor: btnBg,
                                       secondaryButtonLabel: .init(text: waited == 0 ? "Wait 5 seconds" : "Enter for 15 minutes", color: dim))
        }
    }
}

import ManagedSettings
import ManagedSettingsUI
import UIKit

// The screen iOS shows over a locked app (design handoff boards D1 and section 20). Words only, no prices and no upsell.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    // Handoff 59 (premium shields): gold title, warm grey line, oxblood button with a cream label.
    private let dim = UIColor(red: 181 / 255, green: 173 / 255, blue: 153 / 255, alpha: 1)          // #B5AD99
    private let waitInk = UIColor(red: 154 / 255, green: 147 / 255, blue: 127 / 255, alpha: 1)      // #9A937F
    private let cream = UIColor(red: 245 / 255, green: 241 / 255, blue: 230 / 255, alpha: 1)        // #F5F1E6
    // #120D0E (handoff 59). With no blur style, iOS showed flat grey #222 instead of this color (Matthew, build 27),
    // so a dark blur is set and the opaque color goes over it.
    private let bg = UIColor(red: 18 / 255, green: 13 / 255, blue: 14 / 255, alpha: 1)
    private let btnBg = UIColor(red: 138 / 255, green: 36 / 255, blue: 51 / 255, alpha: 1)         // #8A2433 oxblood, white label (handoff 59)
    private let gold = UIColor(red: 217 / 255, green: 187 / 255, blue: 98 / 255, alpha: 1)         // #D9BB62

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
    // Handoff 59: the crest (oxblood shield, gold rim and crown, glow baked in) replaces the bare crown on every shield.
    // It ships under the old file name SentryCrown@3x.png, so the extension's resources don't change.
    private func crown() -> UIImage? { UIImage(named: "SentryCrown") ?? UIImage(systemName: "crown.fill")?.withTintColor(gold, renderingMode: .alwaysOriginal) }
    private func locked(_ title: String, _ sub: String) -> ShieldConfiguration {
        ShieldConfiguration(backgroundBlurStyle: .dark, backgroundColor: bg, icon: crown(),
                            title: .init(text: title, color: gold), subtitle: .init(text: "\n" + sub + "\n\nEmergency calls always work.", color: dim),   // Lawyer safety line (59); blank lines space it out (Matthew)
                            primaryButtonLabel: .init(text: "Close", color: cream), primaryButtonBackgroundColor: btnBg)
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
        // Handoff 59 titles and lines.
        case .fortress(let u): return locked("Fortress holds", "Your list is locked until \(Weapons.clock(u)).")
        case .banish(let u): return locked("Banished", "\(name ?? "Your list") is banished until \(Weapons.clock(u)).")
        case .ceasefire(let u): return locked("Ceasefire in force", u.map { "Your list rests until \(Weapons.clock($0))." } ?? "Your list rests for now.")
        case .treasury: return locked("The Treasury is closed", "Today's Red time is spent. It reopens at midnight.")
        case .sentry:
            let app = name ?? (web == nil ? "This app" : "This site")
            // A whole-category lock reports the category to the button handler, so the pause is kept per category then.
            let byApp = token.map { Weapons.sentryTarget()?.applicationTokens.contains($0) ?? false } ?? false
            // A site always keeps its own key: the button handler only ever hears which site, never its category.
            let key = web.map { Weapons.tokenKey($0) } ?? (byApp ? Weapons.tokenKey(token!) : category.map { Weapons.tokenKey($0) } ?? token.map { Weapons.tokenKey($0) } ?? "")
            let waited = Weapons.sentryWaitStarted(key)
            let ready = waited > 0 && Weapons.now() - waited >= 5
            // Handoff 59 (sentry shield premium v1): gold "The Sentry stands guard", what entering costs out of today's army.
            let pts = points(), army = NumberFormatter.localizedString(from: NSNumber(value: pts), number: .decimal)
            let cost = { (n: Int) in pts <= 0 ? "Your army is spent for today." : "Entering for 15 minutes\ncaptures \(min(n, pts)) of your \(army) soldiers." }
            let first: String
            switch tier(token, category: category, web: web) {
            case "red": first = "\(app) is \(web == nil ? "a Red app" : "on your Red list").\n\n" + cost(40)
            case "orange": first = "\(app) is \(web == nil ? "an Orange app" : "on your Orange list").\n\n" + cost(20)
            default: first = "The Sentry guards \(app).\n\nEnter anyway?"
            }
            // During the 5-second wait the line asks for a breath; before and after it, it shows the cost.
            let sub = waited > 0 && !ready ? "Take a breath.\n\nWait 5 seconds, then tap Enter." : first
            return ShieldConfiguration(backgroundBlurStyle: .dark, backgroundColor: bg, icon: crown(),
                                       title: .init(text: "The Sentry stands guard", color: gold),
                                       subtitle: .init(text: "\n" + sub, color: dim),   // a blank line under the title (Matthew: space it out)
                                       primaryButtonLabel: .init(text: "Hold the line", color: cream), primaryButtonBackgroundColor: btnBg,
                                       secondaryButtonLabel: waited == 0 ? .init(text: "Wait 5 seconds", color: waitInk) : .init(text: "Enter 15 min", color: gold))
        }
    }
}

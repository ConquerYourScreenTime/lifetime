import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity
import UserNotifications

// Conquer's weapons against screen time (design handoff sections 18 to 20). This one file is compiled into the app,
// BlipMonitor and both shield extensions, so the lock rules live in one place.
// Everything stays on this phone, in the App Group. No weapon ever changes points or who wins.
// Locks use only what the player picked for the weapons ("wlist": apps, categories, websites), never anything picked for
// them, so the wrong apps never get locked (Matthew 2026-11-28). Scoring still uses the Red and Orange tiers.
enum Weapons {
    static let group = "group.io.github.gamesbyvidal.lifetime"
    static var d: UserDefaults? { UserDefaults(suiteName: group) }

    static func selection(_ key: String) -> FamilyActivitySelection? {
        guard let data = d?.data(forKey: key), let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data),
              !(s.applicationTokens.isEmpty && s.categoryTokens.isEmpty) else { return nil }
        return s
    }
    static var red: FamilyActivitySelection? { selection("tier-red") }
    // What a weapon locks. One shared list for now ("wlist"); a weapon's own list ("wlist-<weapon>") wins if one is ever saved.
    // weapon: "wall" (Fortress), "cease", "banish", "treasury", "sentry".
    static let listMax = 50
    static let weaponNames = ["wall", "cease", "banish", "treasury", "sentry"]
    static func targets(_ weapon: String) -> FamilyActivitySelection? {
        guard let key = listKey(weapon), let data = d?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }
    // Which saved list a weapon follows: its own ("wlist-<weapon>") or the shared one ("wlist"); nil if neither has anything.
    static func listKey(_ weapon: String) -> String? {
        for key in (weapon.isEmpty ? ["wlist"] : ["wlist-" + weapon, "wlist"]) {
            if let data = d?.data(forKey: key), let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data),
               !(s.applicationTokens.isEmpty && s.categoryTokens.isEmpty && s.webDomainTokens.isEmpty) { return key }
        }
        return nil
    }
    // Apps left unlocked inside the whole groups a list ticks (Matthew 2026-11-28), kept beside that list: "wlist-open" for
    // the shared list, "wlist-open-<weapon>" for a custom one. Apple's .specific(groups, except:) keeps them open exactly.
    static func leftOpen(_ weapon: String) -> Set<ApplicationToken> {
        guard let key = listKey(weapon), let l = selection(key), !l.categoryTokens.isEmpty else { return [] }
        return selection(key.replacingOccurrences(of: "wlist", with: "wlist-open"))?.applicationTokens ?? []
    }
    // Counts for the page: apps, categories, websites, and whether the weapon has its own list (nil = the shared list).
    static func listInfo(_ weapon: String?) -> [String: Any] {
        let t = targets(weapon ?? "")
        return ["open": leftOpen(weapon ?? "").count, "apps": t?.applicationTokens.count ?? 0, "cats": t?.categoryTokens.count ?? 0, "webs": t?.webDomainTokens.count ?? 0, "max": listMax,
                "own": weapon.map { d?.data(forKey: "wlist-" + $0) != nil } ?? false]
    }
    // Build 13 locked whole Red categories (Messages and WhatsApp got caught). Once, lift any such lock; settings are kept.
    static func migrateToList() {
        guard d?.bool(forKey: "wlist-migrated") != true else { return }
        for n in ["banish", "cease", "treasury", "wall"] { unlock(n) }
        d?.removeObject(forKey: "banish-until"); d?.removeObject(forKey: "wall-until"); d?.removeObject(forKey: "treasury-out"); d?.removeObject(forKey: "cease-on")
        DeviceActivityCenter().stopMonitoring([DeviceActivityName("banish"), DeviceActivityName("wall"), DeviceActivityName("treasury")])
        d?.set(true, forKey: "wlist-migrated")
    }
    // After the list changes: locks that are on right now switch to the new list, and Treasury counts the new list.
    static func relockActive() {
        if banishUntil > 0, let t = targets("banish") { lock("banish", t) }
        if ceaseActive, let t = targets("cease") { lock("cease", t) }
        if treasuryOut, let t = targets("treasury") { lock("treasury", t) }
        if fortressUntil > 0, let t = targets("wall") { lock("wall", t) }
        startTreasury()
        applySentry()
    }
    static func store(_ name: String) -> ManagedSettingsStore { ManagedSettingsStore(named: ManagedSettingsStore.Name(name)) }

    static func lock(_ name: String, _ s: FamilyActivitySelection, except: Set<ApplicationToken> = [], exceptCats: Set<ActivityCategoryToken> = [], exceptWebs: Set<WebDomainToken> = [], force: Bool = false) {
        let st = store(name)
        // The one-app Sentry has no groups; every other lock keeps its list's "leave these unlocked" apps open.
        let except = name == "sentry" && d?.string(forKey: "sentry-mode") == "one" ? except : except.union(leftOpen(name))
        let apps = s.applicationTokens.subtracting(except), cats = s.categoryTokens.subtracting(exceptCats)
        // Websites (Safari) follow the same passes: a site with an open pass is left out, whether it was picked itself or
        // through a category (Matthew 2026-11-30: guarded sites only got a plain "Locked" screen with no way in).
        let webs = s.webDomainTokens.subtracting(exceptWebs)
        // Write only the parts that changed (Matthew 2026-12-05, keeping the app-level guard): each rewrite can make iPhone
        // re-lock Safari through another path and show Apple's "Restricted" card. What was written last is kept per part.
        let keys = { (t: [String]) in t.sorted().joined(separator: ",") }
        let parts: [(String, String, () -> Void)] = [
            ("apps", keys(apps.map { tokenKey($0) }), { st.shield.applications = apps.isEmpty ? nil : apps }),
            ("cats", keys(cats.map { tokenKey($0) }) + "|" + keys(except.map { tokenKey($0) }), { st.shield.applicationCategories = cats.isEmpty ? nil : .specific(cats, except: except) }),
            ("wcats", keys(cats.map { tokenKey($0) }) + "|" + keys(exceptWebs.map { tokenKey($0) }), { st.shield.webDomainCategories = cats.isEmpty ? nil : .specific(cats, except: exceptWebs) }),
            ("webs", keys(webs.map { tokenKey($0) }), { st.shield.webDomains = webs.isEmpty ? nil : webs })]
        var wrote: [String] = []
        for (part, sig, write) in parts {
            let k = "shield-\(name)-\(part)"
            if !force, let was = d?.string(forKey: k), was == sig { continue }
            write(); d?.set(sig, forKey: k); wrote.append(part)
        }
        if name == "sentry" && !wrote.isEmpty { log("sentry wrote " + wrote.joined(separator: "+")) }
    }
    static func unlock(_ name: String) {
        store(name).clearAllSettings()
        for p in ["apps", "cats", "wcats", "webs"] { d?.removeObject(forKey: "shield-\(name)-\(p)") }
    }

    // Sentry waits and passes are kept per app ("a:...") or, when the lock came from a whole category, per category ("c:...").
    // Sorted keys, so a token reads the same in every process (the app, the monitor and both shield extensions).
    static let keyCoder: JSONEncoder = { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return e }()
    static func tokenKey(_ t: ApplicationToken) -> String { "a:" + ((try? keyCoder.encode(t))?.base64EncodedString() ?? "") }
    static func tokenKey(_ t: ActivityCategoryToken) -> String { "c:" + ((try? keyCoder.encode(t))?.base64EncodedString() ?? "") }
    static func tokenKey(_ t: WebDomainToken) -> String { "w:" + ((try? keyCoder.encode(t))?.base64EncodedString() ?? "") }
    static func webToken(_ key: String) -> WebDomainToken? {
        guard key.hasPrefix("w:"), let data = Data(base64Encoded: String(key.dropFirst(2))) else { return nil }
        return try? JSONDecoder().decode(WebDomainToken.self, from: data)
    }
    static func appToken(_ key: String) -> ApplicationToken? {
        guard key.hasPrefix("a:"), let data = Data(base64Encoded: String(key.dropFirst(2))) else { return nil }
        return try? JSONDecoder().decode(ApplicationToken.self, from: data)
    }
    static func catToken(_ key: String) -> ActivityCategoryToken? {
        guard key.hasPrefix("c:"), let data = Data(base64Encoded: String(key.dropFirst(2))) else { return nil }
        return try? JSONDecoder().decode(ActivityCategoryToken.self, from: data)
    }
    static func dayString(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    static func clock(_ t: Double) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US"); f.dateFormat = "h:mm a"
        return f.string(from: Date(timeIntervalSince1970: t))
    }
    // A one-off interval from just before now until `end`. iOS needs at least 15 minutes, so a shorter one is stretched;
    // the app also tidies up when opened.
    static func startOnce(_ name: String, until end: Date) {
        let cal = Calendar.current, parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let start = Date().addingTimeInterval(-60)
        let stop = max(end, start.addingTimeInterval(16 * 60))
        let center = DeviceActivityCenter(), n = DeviceActivityName(name)
        center.stopMonitoring([n])
        try? center.startMonitoring(n, during: DeviceActivitySchedule(intervalStart: cal.dateComponents(parts, from: start),
                                                                     intervalEnd: cal.dateComponents(parts, from: stop), repeats: false))
    }
    static func now() -> Double { Date().timeIntervalSince1970 }
    // Watchers that belong to the weapons; the game's watcher restart must leave them running.
    static func keeps(_ n: DeviceActivityName) -> Bool { n.rawValue.hasPrefix("cease-") || n.rawValue.hasPrefix("q-") || ["wall", "banish", "treasury", "sentry-pass", "sentry-use"].contains(n.rawValue) }

    // ---------- Side quests judged in the background (Matthew 2026-11-30, via Game Mechanics) ----------
    // Each quest has its own watcher, so a quest is settled even if Conquer is never opened:
    //  q-early  midnight to 10 AM, repeats daily. Any Red (1 minute) in it = lost; reaching 10 AM without that = won.
    //  q-keep   midnight to 6 PM, repeats daily. Red and Orange steps in it; more than 200 soldiers captured = lost; 6 PM = won.
    //  q-gap    a 2-hour window from 10 AM (or from the last Red step; Matthew 2026-12-02: the morning belongs to q-early). Any Red (1 minute) restarts it from that moment; a window
    //           that runs its full 2 hours = won. Only windows that end by midnight count.
    // Results: "quest-<day>-<id>" = "won 10:00 AM" or "lost". The app reads them; its own check (74b6a61) and the midnight
    // settle stay as a safety net. Steps are 15 minutes, as everywhere in the game.
    static let questNames = ["early10": "No Red apps before 10 AM", "keep800": "Keep 800 soldiers until 6 PM", "gap2": "Two hours with no Red apps"]
    static func questKey(_ id: String, _ day: String = dayString()) -> String { "quest-\(day)-\(id)" }
    // at: when it was settled (default now). Its day is the quest's day, so a callback iOS delivers after midnight
    // still lands on the day the window ran (12-03: yesterday's late-evening Vigil showed as won at 8 AM).
    static func questSet(_ id: String, won: Bool, at: Date = Date()) {
        let k = questKey(id, dayString(at)); guard d?.string(forKey: k) == nil else { return }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "h:mm a"
        d?.set(won ? "won " + f.string(from: at) : "lost", forKey: k)
        log("quest \(id) \(won ? "won" : "lost") for \(dayString(at))")
        // Silent banner (Settings; on once notifications are allowed). A tap opens Conquer on that medal (194). Only shows if Conquer's notifications are allowed; never asks itself.
        if won, d?.bool(forKey: "quest-banner") == true {
            let c = UNMutableNotificationContent(); c.title = "Side quest won"; c.body = (questNames[id] ?? "A side quest") + "."; c.sound = nil
            c.userInfo = ["quest": id + " " + dayString(at)]
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "conquer-quest-" + id, content: c, trigger: nil))
        }
    }
    private static func questEvent(_ s: FamilyActivitySelection, _ m: Int) -> DeviceActivityEvent {
        if #available(iOS 17.4, *) { return DeviceActivityEvent(applications: s.applicationTokens, categories: s.categoryTokens, webDomains: [], threshold: DateComponents(minute: m), includesPastActivity: true) }
        return DeviceActivityEvent(applications: s.applicationTokens, categories: s.categoryTokens, webDomains: [], threshold: DateComponents(minute: m))
    }
    static let keepRed = Array(stride(from: 15, through: 90, by: 15)), keepOrange = Array(stride(from: 15, through: 165, by: 15))
    // Started with the counters. Running quest watchers are left alone (replacing one mid-window would end it early), unless
    // the Red or Orange list just changed (force).
    static func startQuests(force: Bool = false) {
        guard let red = selection("tier-red"), !(red.applicationTokens.isEmpty && red.categoryTokens.isEmpty) else { return }
        let orange = selection("tier-orange") ?? FamilyActivitySelection()
        let center = DeviceActivityCenter(), running = Set(center.activities.map { $0.rawValue })
        let daily = { (h: Int) in DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0), intervalEnd: DateComponents(hour: h, minute: 0), repeats: true) }
        d?.removeObject(forKey: "quest-watch-failed")
        do {
            if force || !running.contains("q-early") {
                try center.startMonitoring(DeviceActivityName("q-early"), during: daily(10), events: [DeviceActivityEvent.Name("red1"): questEvent(red, 1)])   // any Red before 10 AM loses it (Matthew 2026-12-07)
            }
            if force || !running.contains("q-keep") {
                var ev: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
                for m in keepRed { ev[DeviceActivityEvent.Name("r\(m)")] = questEvent(red, m) }
                if !(orange.applicationTokens.isEmpty && orange.categoryTokens.isEmpty) { for m in keepOrange { ev[DeviceActivityEvent.Name("o\(m)")] = questEvent(orange, m) } }
                try center.startMonitoring(DeviceActivityName("q-keep"), during: daily(18), events: ev)
            }
        } catch { d?.set(true, forKey: "quest-watch-failed"); log("quest watch failed: \(error.localizedDescription)") }
        // iOS doesn't always deliver a window's end (Matthew 2026-12-12: the 10 AM to noon watch ran with no Red, no medal came,
        // and the next open started a fresh watch at 1:21 PM). So a window of today's that already ran its full 2 hours with no
        // Red to restart it (Red would have moved its end later) wins here, before anything new is started.
        let missedEnd = settleGap()
        if force || missedEnd || !running.contains("q-gap") { questGap(from: max(Date(), Calendar.current.startOfDay(for: Date()).addingTimeInterval(10 * 3600))) }
    }
    // Awards "Two hours with no Red apps" once today's window has run out, without waiting for iOS to report its end: iOS only
    // does that the next time the phone is used, and sometimes not at all. True if the window is over.
    @discardableResult static func settleGap(after grace: Double = 0) -> Bool {
        let end = d?.double(forKey: "q-gap-end") ?? 0
        guard end > 0, end + grace <= now(), Calendar.current.isDateInToday(Date(timeIntervalSince1970: end)) else { return false }
        if d?.string(forKey: questKey("gap2")) == nil { log("quest gap window ended unseen, settling") }
        questSet("gap2", won: true, at: Date(timeIntervalSince1970: end))
        return true
    }
    // A fresh 2-hour window for "Two hours with no Red apps". None once today's is settled or the window would pass midnight.
    static func questGap(from requested: Date) {
        let center = DeviceActivityCenter(), n = DeviceActivityName("q-gap"), cal = Calendar.current
        let start = max(requested, cal.startOfDay(for: requested).addingTimeInterval(10 * 3600))   // never before 10 AM
        let end = start.addingTimeInterval(2 * 3600)
        guard d?.string(forKey: questKey("gap2")) == nil, cal.isDate(end, inSameDayAs: start), let red = selection("tier-red") else {
            // Tomorrow's first window: 10 AM to noon.
            if let t = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))?.addingTimeInterval(10 * 3600) { questGapWindow(t, center, n) }
            return
        }
        questGapWindow(start, center, n, red: red)
    }
    private static func questGapWindow(_ start: Date, _ center: DeviceActivityCenter, _ n: DeviceActivityName, red: FamilyActivitySelection? = nil) {
        guard let red = red ?? selection("tier-red") else { return }
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second], cal = Calendar.current
        let end = start.addingTimeInterval(2 * 3600)
        d?.set(end.timeIntervalSince1970, forKey: "q-gap-end"); d?.set(now(), forKey: "q-gap-set")
        log("quest gap watch " + clock(start.timeIntervalSince1970) + " to " + clock(end.timeIntervalSince1970))   // so a Vigil restart shows in the log
        center.stopMonitoring([n])
        do { try center.startMonitoring(n, during: DeviceActivitySchedule(intervalStart: cal.dateComponents(parts, from: start), intervalEnd: cal.dateComponents(parts, from: end), repeats: false),
                                     events: [DeviceActivityEvent.Name("red1"): gapEvent(red)]) }
        catch { d?.set(true, forKey: "quest-watch-failed"); d?.removeObject(forKey: "q-gap-end"); log("quest gap watch failed: \(error.localizedDescription)") }
    }
    // Any Red use (1 minute) restarts the window (Matthew 2026-12-07: the medal means no Red apps at all; up to 14 minutes
    // used to slip through). Only Red used after the window starts counts.
    private static func gapEvent(_ red: FamilyActivitySelection) -> DeviceActivityEvent {
        if #available(iOS 17.4, *) { return DeviceActivityEvent(applications: red.applicationTokens, categories: red.categoryTokens, webDomains: [], threshold: DateComponents(minute: 1), includesPastActivity: false) }
        return DeviceActivityEvent(applications: red.applicationTokens, categories: red.categoryTokens, webDomains: [], threshold: DateComponents(minute: 1))
    }
    // Called by BlipMonitor.
    static func questStep(_ event: DeviceActivityEvent.Name, _ activity: DeviceActivityName) {
        switch activity.rawValue {
        case "q-early": questSet("early10", won: false)
        case "q-gap":
            // The window counts only Red used after it starts (no past activity): with it, iPhone counted the whole day's Red
            // and fired at once, so each fresh window ended within seconds (Matthew's log 2026-12-06: q-gap restarted every
            // 30 s from 5:38 PM). A minute of Red can't happen in under 50 seconds, so a faster step is ignored.
            if now() - (d?.double(forKey: "q-gap-set") ?? 0) < 50 { log("quest gap step ignored (window just set)"); return }
            questGap(from: Date())   // Red again: the 2 hours start over from now
        case "q-keep":
            let day = dayString(), e = event.rawValue, m = Int(e.dropFirst()) ?? 0
            let k = "qk-\(day)-" + String(e.prefix(1)); if m > (d?.integer(forKey: k) ?? 0) { d?.set(m, forKey: k) }
            let r = d?.integer(forKey: "qk-\(day)-r") ?? 0, o = d?.integer(forKey: "qk-\(day)-o") ?? 0
            if r / 15 * 40 + o / 15 * 20 > 200 { questSet("keep800", won: false) }
        default: break
        }
    }
    static func questEnd(_ activity: DeviceActivityName) {
        let cal = Calendar.current, now = Date(), mins = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        switch activity.rawValue {
        // Only a window that really reached its deadline counts (a watcher being replaced can also end it).
        case "q-early": if mins >= 9 * 60 + 59 && mins < 12 * 60 { questSet("early10", won: true) }
        case "q-keep": if mins >= 17 * 60 + 59 && mins < 20 * 60 { questSet("keep800", won: true) }
        case "q-gap":
            // A window replaced by a fresh one (Red again) is not an end; only one that ran its 2 hours wins.
            let end = d?.double(forKey: "q-gap-end") ?? .infinity
            guard now.timeIntervalSince1970 >= end - 60 else { return }
            questSet("gap2", won: true, at: Date(timeIntervalSince1970: min(end, now.timeIntervalSince1970)))   // the window's own day (never crosses midnight)
            questGap(from: now)   // today's is settled, so this schedules tomorrow's 10 AM window
        default: break
        }
    }

    // ---------- The Sentry: a 5-second pause before a guarded app, then a 15-minute pass ----------
    // "sentry-mode": "one" (free: the one app in "sentry-sel") or "all" (Dynasty: every app on the weapons list). Anything else is off.
    static let passMinutes = 15.0
    static func sentryTarget() -> FamilyActivitySelection? {
        switch d?.string(forKey: "sentry-mode") {
        case "one": return selection("sentry-sel")
        case "all": return targets("sentry")
        default: return nil
        }
    }
    // Open passes, soonest to end first.
    static func passList() -> [(String, Double)] { passes().sorted { $0.value < $1.value }.map { ($0.key, $0.value) } }
    static func closePasses() {
        log("sentry passes closed (\(passes().count))")
        d?.set([String: Double](), forKey: "sentry-passes")
        DeviceActivityCenter().stopMonitoring([DeviceActivityName("sentry-pass"), DeviceActivityName("sentry-use")])
        applySentry()
    }
    // "Hold the line" on a Sentry shield = one turn-back. A count per day for the free-week recap (handoff 49). Counts only.
    static func countHold() { let k = "sentry-holds-" + dayString(); d?.set((d?.integer(forKey: k) ?? 0) + 1, forKey: k); d?.removeObject(forKey: "sentry-holds-" + dayString(Date().addingTimeInterval(-17 * 86400))) }
    static func holdsByDay() -> [String: Int] {   // 16 days: the Advisor reads last week (handoff 96)
        var out: [String: Int] = [:]
        for i in 0..<16 { let day = dayString(Date().addingTimeInterval(Double(-i) * 86400)); let n = d?.integer(forKey: "sentry-holds-" + day) ?? 0; if n > 0 { out[day] = n } }
        return out
    }
    static func passes() -> [String: Double] { (d?.dictionary(forKey: "sentry-passes") as? [String: Double] ?? [:]).filter { $0.value > now() } }
    // force: only from Conquer itself (weaponsResume), when no guarded app can be on screen: clear and set again even if
    // nothing changed, to repair a shield iOS lost track of (Matthew 2026-11-28).
    static func applySentry(force: Bool = false) {
        let live = passes()
        d?.set(live, forKey: "sentry-passes")
        guard let t = sentryTarget() else { unlock("sentry"); d?.removeObject(forKey: "sentry-applied"); return }
        // Only touch the shield when what it guards has changed. Re-setting an unchanged shield while Safari is on screen makes
        // iOS show its own grey "Restricted" screen instead of ours (Matthew 2026-11-30 and 2026-12-01).
        // The signature must read the same in every process. Build 27 encoded the whole selection, and Swift lists a Set in a
        // different order in each process (app, monitor, shield buttons), so every other process saw a "change" and re-set
        // the shield: the 2026-12-01 log shows "sentry guard set" at 19:22 and 19:25 with nothing changed. Now each piece is
        // encoded on its own and sorted.
        let sig = guardSig(t, live: live)
        if !force && d?.string(forKey: "sentry-applied") == sig { return }
        // One write, no clear first (Matthew 2026-12-03: when a pass ran out inside the app, sometimes our Sentry card showed,
        // sometimes Apple's plain "Restricted" one). Clearing the whole guard and setting it again a moment later briefly
        // unlocks every guarded app; lock() sets every shield field, so the clear isn't needed.
        lock("sentry", t, except: Set(live.keys.compactMap(appToken)), exceptCats: Set(live.keys.compactMap(catToken)), exceptWebs: Set(live.keys.compactMap(webToken)), force: force)
        let was = d?.string(forKey: "sentry-applied")
        d?.set(sig, forKey: "sentry-applied")
        if force && was == sig { return }   // a quiet repair from inside Conquer, not a change
        log("sentry guard set" + (live.isEmpty ? "" : ", \(live.count) pass open"))
    }
    static func guardSig(_ t: FamilyActivitySelection, live: [String: Double]) -> String {
        let apps = t.applicationTokens.map { tokenKey($0) }.sorted(), cats = t.categoryTokens.map { tokenKey($0) }.sorted(), webs = t.webDomainTokens.map { tokenKey($0) }.sorted()
        let open = leftOpen("sentry").map { tokenKey($0) }.sorted()
        return [apps.joined(separator: ","), cats.joined(separator: ","), webs.joined(separator: ","), open.joined(separator: ","),
                d?.string(forKey: "sentry-mode") ?? "", live.keys.sorted().joined(separator: ",")].joined(separator: "|")
    }
    // A wait older than 10 minutes starts over.
    static func sentryWaitStarted(_ key: String) -> Double { let t = (d?.dictionary(forKey: "sentry-wait") as? [String: Double])?[key] ?? 0; return t > now() - 600 ? t : 0 }
    static func sentryStartWait(_ key: String) {
        var w = (d?.dictionary(forKey: "sentry-wait") as? [String: Double] ?? [:]).filter { $0.value > now() - 600 }
        w[key] = now(); d?.set(w, forKey: "sentry-wait")
    }
    // TestFlight Screen Time check: one line in today's log ("log-<day>"), the same list BlipMonitor writes.
    static func log(_ what: String) {
        guard let d = d else { return }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "HH:mm"
        let key = "log-" + dayString()
        var list = d.stringArray(forKey: key) ?? []
        list.append(f.string(from: Date()) + " " + what)
        if list.count > 1500 { list.removeFirst(list.count - 1500) }
        d.set(list, forKey: key)
    }
    // readyDelay (3.6 s) after "Wait 5 seconds" (handoff 33; Matthew 2026-12-06: 4.3, was 4.4, 4.5, 4.6, 4.7, 4.8, 5.0, 5.2; Enter unlocks at 5): a quiet banner says the wait is over.
    // No sound. It only shows if the player allowed Conquer's notifications.
    static let readyID = "conquer-sentry-ready"
    // Seconds after "Wait 5 seconds": the banner (default 3.6, Matthew 2026-12-07) and Enter unlocking (default 5). TestFlight sliders set them.
    static var readyDelay: Double { let v = d?.double(forKey: "sentry-ready-delay") ?? 0; return v > 0 ? v : 3.6 }
    static var enterDelay: Double { let v = d?.double(forKey: "sentry-enter-delay") ?? 0; return v > 0 ? v : 5 }
    static func sentryReadyNote() {
        let c = UNMutableNotificationContent()
        c.title = "The Sentry awaits your orders"
        c.body = "Enter for 15 minutes, or hold the line."
        c.sound = nil
        if #available(iOS 15.0, *) { c.interruptionLevel = .active }
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: [readyID])
        center.add(UNNotificationRequest(identifier: readyID, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: readyDelay, repeats: false)))
    }
    static func sentryPass(_ key: String) {
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [readyID])
        log("sentry pass 15 min (" + String(key.prefix(1)) + ")")
        var w = d?.dictionary(forKey: "sentry-wait") as? [String: Double] ?? [:]
        w.removeValue(forKey: key); d?.set(w, forKey: "sentry-wait")
        var p = passes(); let until = now() + passMinutes * 60
        p[key] = until; d?.set(p, forKey: "sentry-passes")
        applySentry()
        watchPasses()
        watchPassUse()
    }
    // Wakes the monitor when the next pass runs out, so the guard goes back up. The watcher STARTS at that moment
    // (a start in the future is what iOS keeps best, as Ceasefire does); its end, 16 minutes later, is a second chance.
    static func watchPasses() {
        guard let next = passes().values.min() else { return }
        let cal = Calendar.current, parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let start = Date(timeIntervalSince1970: max(next, now() + 5)), stop = start.addingTimeInterval(16 * 60)
        let center = DeviceActivityCenter(), n = DeviceActivityName("sentry-pass")
        center.stopMonitoring([n])
        do { try center.startMonitoring(n, during: DeviceActivitySchedule(intervalStart: cal.dateComponents(parts, from: start),
                                                                          intervalEnd: cal.dateComponents(parts, from: stop), repeats: false)) }
        catch { log("sentry pass watch failed: \(error.localizedDescription)") }
    }
    // The pass watcher ended. iOS can end it a little early (it rounds), and then the pass still looked open, the shield
    // stayed off, and nothing woke us again (Matthew 2026-11-29). So passes within 2 minutes of running out are closed
    // here, and any longer ones get a fresh watcher.
    // Second wake-up, by use (Matthew 2026-11-29: the guard still only came back once Conquer was opened). This one starts
    // NOW and fires after 15 minutes of use of the passed apps, which is exactly "stayed in the app past the pass".
    // Its own start does nothing; its event and its end sweep the passes.
    static func watchPassUse() {
        let live = passes(), apps = Set(live.keys.compactMap(appToken)), cats = Set(live.keys.compactMap(catToken)), webs = Set(live.keys.compactMap(webToken))
        let center = DeviceActivityCenter(), n = DeviceActivityName("sentry-use")
        guard !(apps.isEmpty && cats.isEmpty && webs.isEmpty), let last = live.values.max() else { center.stopMonitoring([n]); return }
        let cal = Calendar.current, parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let start = Date().addingTimeInterval(-60), stop = max(Date(timeIntervalSince1970: last + 180), start.addingTimeInterval(16 * 60))
        let ev = DeviceActivityEvent(applications: apps, categories: cats, webDomains: webs, threshold: DateComponents(minute: Int(passMinutes)))
        center.stopMonitoring([n])
        do { try center.startMonitoring(n, during: DeviceActivitySchedule(intervalStart: cal.dateComponents(parts, from: start),
                                                                          intervalEnd: cal.dateComponents(parts, from: stop), repeats: false),
                                     events: [DeviceActivityEvent.Name("used"): ev]) }
        catch { log("sentry use watch failed: \(error.localizedDescription)") }
    }
    // Any wake-up of the monitor (a pass watcher, a 15-minute step of the game's counter) closes passes that have run out.
    static func passSweep(_ why: String) {
        let raw = d?.dictionary(forKey: "sentry-passes") as? [String: Double] ?? [:], soon = now() + 90
        guard raw.values.contains(where: { $0 <= soon }) else { return }
        let keep = raw.filter { $0.value > soon }
        log("sentry pass sweep (\(why)), \(raw.count - keep.count) closed, \(keep.count) still open")
        d?.set(keep, forKey: "sentry-passes")
        applySentry()
        if !keep.isEmpty { watchPasses(); watchPassUse() }
    }
    static func passWatchEnded() {
        let soon = now() + 90
        let keep = passes().filter { $0.value > soon }
        log("sentry pass watch fired, \(passes().count - keep.count) closed, \(keep.count) still open")
        d?.set(keep, forKey: "sentry-passes")
        applySentry()
        if !keep.isEmpty { watchPasses() }
    }

    // ---------- Fortress mode (Dynasty): Red apps locked for 1, 2 or 4 hours ----------
    static var fortressUntil: Double { let u = d?.double(forKey: "wall-until") ?? 0; return u > now() ? u : 0 }

    // ---------- Banish (Dynasty): Red apps locked now until morning; can't be undone ----------
    static var morningMinutes: Int { let m = d?.object(forKey: "banish-morning") as? Int ?? 420; return min(max(m, 240), 720) }
    static func nextMorning() -> Date {
        let cal = Calendar.current, m = morningMinutes
        var day = cal.startOfDay(for: Date()).addingTimeInterval(Double(m) * 60)
        if day <= Date() { day = cal.date(byAdding: .day, value: 1, to: day) ?? day }
        return day
    }
    static var banishUntil: Double { let u = d?.double(forKey: "banish-until") ?? 0; return u > now() ? u : 0 }
    static func banish() -> Double {
        guard let r = targets("banish") else { return 0 }
        let until = nextMorning()
        lock("banish", r); d?.set(until.timeIntervalSince1970, forKey: "banish-until")
        startOnce("banish", until: until)
        return until.timeIntervalSince1970
    }
    static func endBanish() { unlock("banish"); d?.removeObject(forKey: "banish-until"); DeviceActivityCenter().stopMonitoring([DeviceActivityName("banish")]) }

    // ---------- Ceasefire (Dynasty): Red apps lock at set times each day ----------
    // "cease-list": [{"name","start","end","days":"all"|"weekdays","on"}], minutes from midnight. Changes start the next day:
    // a new list waits in "cease-next" until "cease-next-day" has passed.
    static func ceaseList() -> [[String: Any]] { d?.array(forKey: "cease-list") as? [[String: Any]] ?? [] }
    // "days": "all", "weekdays", or (handoff 42) a list of Calendar weekdays, 1 = Sunday ... 7 = Saturday. nil = every day.
    static func ceaseDays(_ w: [String: Any]) -> Set<Int>? {
        if let list = w["days"] as? [Int] { let set = Set(list.filter { (1...7).contains($0) }); return set.count == 7 || set.isEmpty ? nil : set }
        return (w["days"] as? String) == "weekdays" ? [2, 3, 4, 5, 6] : nil
    }
    static func applyCeasePending() -> Bool {
        guard let day = d?.string(forKey: "cease-next-day"), day < dayString(), let next = d?.array(forKey: "cease-next") else { return false }
        d?.set(next, forKey: "cease-list"); d?.removeObject(forKey: "cease-next"); d?.removeObject(forKey: "cease-next-day")
        return true
    }
    // Each app open: start the Ceasefire watchers again if any switched-on piece is missing (Matthew 2026-12-01: after
    // build 28 was installed, his phone was watching only the counter and the side quests; Ceasefire and Treasury, which
    // were only started when set, were gone).
    static func ceaseEnsure() {
        var want: [String] = []
        for (i, w) in ceaseList().enumerated() where (w["on"] as? Bool) == true {
            guard let s = w["start"] as? Int, let e = w["end"] as? Int, s != e else { continue }
            let pieces = s < e ? [(s, e)] : [(s, 24 * 60), (0, e)]
            for (p, piece) in pieces.enumerated() where piece.1 - piece.0 >= 15 { want.append("cease-\(i)-\(p)") }
        }
        let have = Set(DeviceActivityCenter().activities.map { $0.rawValue })
        guard want.contains(where: { !have.contains($0) }) else { ceaseHeadsUp(); return }
        log("ceasefire watch missing, starting again"); startCeasefires()
    }
    // One repeating DAILY interval per piece (a window past midnight is split in two). Chosen weekdays are checked when the
    // interval starts (ceaseStarted), not by one watcher per weekday: that used up to 10 of Apple's 20 watchers for one
    // weekday overnight window and could crowd out the side quest watchers (Game Mechanics 2026-11-30).
    static func startCeasefires() {
        let center = DeviceActivityCenter()
        let old = center.activities.filter { $0.rawValue.hasPrefix("cease-") }
        if !old.isEmpty { center.stopMonitoring(old) }  // [] would stop every monitor
        for (i, w) in ceaseList().enumerated() where (w["on"] as? Bool) == true {
            guard let s = w["start"] as? Int, let e = w["end"] as? Int, s != e else { continue }
            let pieces = s < e ? [(s, e)] : [(s, 24 * 60), (0, e)]
            for (p, piece) in pieces.enumerated() where piece.1 - piece.0 >= 15 {
                let a = DateComponents(hour: piece.0 / 60, minute: piece.0 % 60), b = piece.1 >= 24 * 60 ? DateComponents(hour: 23, minute: 59, second: 59) : DateComponents(hour: piece.1 / 60, minute: piece.1 % 60)
                let name = DeviceActivityName("cease-\(i)-\(p)")
                do { try center.startMonitoring(name, during: DeviceActivitySchedule(intervalStart: a, intervalEnd: b, repeats: true)); log("ceasefire watch on: " + name.rawValue) }
                catch { log("ceasefire watch failed: \(error.localizedDescription)") }
            }
        }
        ceaseHeadsUp()
    }
    // Handoff 71.7: a quiet banner 2 minutes before each switched-on Ceasefire window, on that window's days only.
    // Ceasefire only, never the Sentry. iOS shows its own plain "Restricted" card when a lock starts inside an app,
    // so this gives the player a moment to leave first. Shows only if Conquer's notifications are allowed.
    static let headsUpPrefix = "conquer-cease-headsup-"
    static func ceaseHeadsUp() {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { pending in
            center.removePendingNotificationRequests(withIdentifiers: pending.map { $0.identifier }.filter { $0.hasPrefix(Weapons.headsUpPrefix) })
            for (i, w) in Weapons.ceaseList().enumerated() where (w["on"] as? Bool) == true {
                guard let s = w["start"] as? Int, let e = w["end"] as? Int, s != e else { continue }
                let c = UNMutableNotificationContent()
                c.title = "Ceasefire approaches"
                c.body = "In 2 minutes, your apps stand down until \(Weapons.shortClock(e))."
                c.sound = nil
                var m = s - 2, back = 0
                if m < 0 { m += 24 * 60; back = 1 }   // a window at midnight: the heads-up is the evening before
                if let days = Weapons.ceaseDays(w) {
                    for wd in days {
                        var dc = DateComponents(hour: m / 60, minute: m % 60); dc.weekday = back == 1 ? (wd == 1 ? 7 : wd - 1) : wd
                        center.add(UNNotificationRequest(identifier: Weapons.headsUpPrefix + "\(i)-\(wd)", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))
                    }
                } else {
                    center.add(UNNotificationRequest(identifier: Weapons.headsUpPrefix + "\(i)", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: m / 60, minute: m % 60), repeats: true)))
                }
            }
        }
    }
    // "7 AM" or "7:30 AM", with a non-breaking space before AM/PM (handoff 71.7).
    static func shortClock(_ minutes: Int) -> String {
        let h = (minutes / 60) % 24, mm = minutes % 60, h12 = h % 12 == 0 ? 12 : h % 12
        return (mm == 0 ? "\(h12)" : String(format: "%d:%02d", h12, mm)) + "\u{00A0}" + (h < 12 ? "AM" : "PM")
    }
    // When the current ceasefire ends (minutes from midnight), for the shield's text.
    static func ceaseEndsAt() -> Double? {
        let cal = Calendar.current, nowM = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        let wd = cal.component(.weekday, from: Date()), yesterday = wd == 1 ? 7 : wd - 1
        for w in ceaseList() where (w["on"] as? Bool) == true {
            guard let s = w["start"] as? Int, let e = w["end"] as? Int else { continue }
            // The day a window belongs to is the day it starts; the morning half of an overnight one belongs to yesterday.
            let days = ceaseDays(w), started = s < e || nowM >= s ? wd : yesterday
            if let days = days, !days.contains(started) { continue }
            let inside = s < e ? (nowM >= s && nowM < e) : (nowM >= s || nowM < e)
            if inside {
                var end = cal.startOfDay(for: Date()).addingTimeInterval(Double(e) * 60)
                if end <= Date() { end = cal.date(byAdding: .day, value: 1, to: end) ?? end }
                return end.timeIntervalSince1970
            }
        }
        return nil
    }
    static func ceaseStarted(_ name: String) {
        // Weekday windows: the watcher runs daily, so skip the days the window isn't on. The after-midnight half ("-1")
        // belongs to the day before. (Older "cease-i-p-weekday" watchers already ran on their day only.)
        let parts = name.split(separator: "-")
        if parts.count == 3, let i = Int(parts[1]), let p = Int(parts[2]), i < ceaseList().count, let days = ceaseDays(ceaseList()[i]) {
            let wd = Calendar.current.component(.weekday, from: Date()), belongs = p == 1 ? (wd == 1 ? 7 : wd - 1) : wd
            if !days.contains(belongs) { log("ceasefire \(name) not today"); return }
        }
        // Ended early (handoff 43): the rest of that block stays open, including its after-midnight half.
        if (d?.double(forKey: "cease-skip-until") ?? 0) > now() { log("ceasefire skipped (ended early)"); return }
        var on = Set(d?.stringArray(forKey: "cease-on") ?? []); on.insert(name); d?.set(Array(on), forKey: "cease-on")
        if let r = targets("cease") { lock("cease", r) }
    }
    static func ceaseEnded(_ name: String) {
        var on = Set(d?.stringArray(forKey: "cease-on") ?? []); on.remove(name); d?.set(Array(on), forKey: "cease-on")
        if on.isEmpty { unlock("cease") }
    }
    static func ceaseEndNow() {
        let until = ceaseEndsAt() ?? now() + 60
        log("ceasefire ended early")
        d?.set(until, forKey: "cease-skip-until"); d?.removeObject(forKey: "cease-on"); unlock("cease")
    }
    static var ceaseActive: Bool { !(d?.stringArray(forKey: "cease-on") ?? []).isEmpty }

    // ---------- Treasury (Dynasty): a daily allowance for Red apps; they lock until midnight when it runs out ----------
    // "treasury-min": 30, 60 or 120 (0 = off). Changes start the next day ("treasury-next" / "treasury-next-day").
    static var treasuryMinutes: Int { d?.integer(forKey: "treasury-min") ?? 0 }
    static func applyTreasuryPending() -> Bool {
        guard let day = d?.string(forKey: "treasury-next-day"), day < dayString(), let next = d?.object(forKey: "treasury-next") as? Int else { return false }
        d?.set(next, forKey: "treasury-min"); d?.removeObject(forKey: "treasury-next"); d?.removeObject(forKey: "treasury-next-day")
        return true
    }
    static func startTreasury() {
        let center = DeviceActivityCenter(), n = DeviceActivityName("treasury")
        let m = treasuryMinutes
        guard m > 0, let r = targets("treasury") else { center.stopMonitoring([n]); unlock("treasury"); return }
        func ev(_ min: Int) -> DeviceActivityEvent {
            if #available(iOS 17.4, *) {
                return DeviceActivityEvent(applications: r.applicationTokens, categories: r.categoryTokens, webDomains: r.webDomainTokens, threshold: DateComponents(minute: min), includesPastActivity: true)
            }
            return DeviceActivityEvent(applications: r.applicationTokens, categories: r.categoryTokens, webDomains: r.webDomainTokens, threshold: DateComponents(minute: min))
        }
        // Playtest P9: "used-N" every 5 minutes counts only the Treasury's own list, so "N min left" matches the list.
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [DeviceActivityEvent.Name("spent"): ev(m)]
        for t in stride(from: 5, to: m, by: 5) { events[DeviceActivityEvent.Name("used-\(t)")] = ev(t) }
        let schedule = DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0), intervalEnd: DateComponents(hour: 23, minute: 59, second: 59), repeats: true)
        // Logged both ways (Matthew 2026-12-01: "60 min left" after an evening on Safari, and the log had no Treasury lines,
        // so we couldn't tell a watcher that never started from one that never fired). iOS allows about 20 watchers at once.
        do { try center.startMonitoring(n, during: schedule, events: events); log("treasury watch on, \(m) min (\(center.activities.count) watchers)") }
        catch {
            center.stopMonitoring([n])
            do { try center.startMonitoring(n, during: schedule, events: events); log("treasury watch on, \(m) min, second try") }
            catch let e { log("treasury watch FAILED (\(center.activities.count) watchers): \(e.localizedDescription)") }
        }
    }
    // Each app open: if the Treasury is on but its watcher is gone, start it again (same cause as ceaseEnsure).
    static func treasuryEnsure() {
        guard treasuryMinutes > 0, targets("treasury") != nil, !DeviceActivityCenter().activities.contains(DeviceActivityName("treasury")) else { return }
        log("treasury watch missing, starting again"); startTreasury()
    }
    static func treasurySpent() {
        guard treasuryMinutes > 0, d?.string(forKey: "treasury-open") != dayString(), let r = targets("treasury") else { return }
        log("treasury spent, list locked")
        lock("treasury", r); d?.set(dayString(), forKey: "treasury-out")
    }
    static func treasuryOpen() { log("treasury opened for today"); d?.set(dayString(), forKey: "treasury-open"); unlock("treasury"); d?.removeObject(forKey: "treasury-out") }
    // Minutes used today on the Treasury's own list (5-minute steps; the full allowance once spent).
    static func noteTreasuryUsed(_ m: Int) { let k = "treasury-used-" + dayString(); if m > (d?.integer(forKey: k) ?? 0) { d?.set(m, forKey: k); log("treasury used \(m)m") } }
    static var treasuryUsedToday: Int { treasuryOut ? treasuryMinutes : (d?.integer(forKey: "treasury-used-" + dayString()) ?? 0) }
    static func treasuryNewDay() { unlock("treasury"); d?.removeObject(forKey: "treasury-out") }
    static var treasuryOut: Bool { d?.string(forKey: "treasury-out") == dayString() }

    // ---------- Herald (Dynasty): a midday check-in with the player's own points left ----------
    // The notification is replaced whenever the points change, so it always says the latest number.
    // It never mentions a rival, a result, a price or Dynasty.
    static let heraldID = "conquer-herald"
    static func scheduleHerald(points: Int) {
        let c = UNUserNotificationCenter.current()
        guard d?.bool(forKey: "herald-on") == true else { c.removePendingNotificationRequests(withIdentifiers: [heraldID]); return }
        let at = d?.object(forKey: "herald-at") as? Int ?? 720
        let cal = Calendar.current
        var when = cal.startOfDay(for: Date()).addingTimeInterval(Double(at) * 60)
        var pts = points
        if when <= Date() { when = cal.date(byAdding: .day, value: 1, to: when) ?? when; pts = 1000 }
        let content = UNMutableNotificationContent()
        content.title = "Midday report from your Herald"
        content.body = "Your army stands \(NumberFormatter.localizedString(from: NSNumber(value: pts), number: .decimal)) strong. Hold the line until dinner."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: when), repeats: false)
        c.add(UNNotificationRequest(identifier: heraldID, content: content, trigger: trigger))
    }

    // ---------- 8 AM results notification: once the day's army is final (just after midnight), say how strong it stood ----------
    // Only the player's own number. The rival's stays sealed until the player opens the app.
    static func armyMorning(day: String, points: Int) {
        guard let template = Weapons.d?.string(forKey: "morning-army-" + day) else { return }
        let id = "conquer-morning-" + day
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            guard let old = reqs.first(where: { $0.identifier == id }) else { return }
            let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US")
            let content = UNMutableNotificationContent()
            content.body = template.replacingOccurrences(of: "{n}", with: f.string(from: NSNumber(value: points)) ?? String(points))
            content.sound = .default
            content.categoryIdentifier = old.content.categoryIdentifier
            if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Weapons.group) {
                let src = dir.appendingPathComponent("seal.png"), dst = FileManager.default.temporaryDirectory.appendingPathComponent("seal-\(UUID().uuidString).png")
                if (try? FileManager.default.copyItem(at: src, to: dst)) != nil,
                   let a = try? UNNotificationAttachment(identifier: "seal", url: dst, options: nil) { content.attachments = [a] }
            }
            // Same identifier, so it replaces the sealed-words version in place.
            c.add(UNNotificationRequest(identifier: id, content: content, trigger: old.trigger))
            Weapons.d?.removeObject(forKey: "morning-army-" + day)
            Weapons.log("morning words: army \(points)")
        }
    }

    // Records which hours Red minutes were used in ("fhour-red-2026-11-27" = {"14": 15}), for Royal Advisor and Missions.
    static func addHour(_ tier: String, _ gained: Int) {
        guard gained > 0 else { return }
        let key = "fhour-" + tier + "-" + dayString()
        var h = d?.dictionary(forKey: key) as? [String: Int] ?? [:]
        let k = String(Calendar.current.component(.hour, from: Date()))
        h[k] = (h[k] ?? 0) + gained
        d?.set(h, forKey: key)
        // Not for the steps iPhone re-sends after a recount (10 minutes): that's old Red, and it moved the Vigil's start to
        // the moment of the recount (Matthew 2026-12-12, 1:21 PM).
        if tier == "red" && now() - (d?.double(forKey: "frecount-at") ?? 0) >= 600 { d?.set(now(), forKey: "fred-last") }
        // The Red/Orange sheet's "When the enemy struck today": the time of each 15-minute capture ("fhour-cap-red-2026-12-02" =
        // ["21:10", "21:25"]). Several steps that iOS delivers together share one time. Purged with the other fhour- keys.
        let ck = "fhour-cap-" + tier + "-" + dayString()
        var caps = d?.stringArray(forKey: ck) ?? []
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "HH:mm"
        let at = f.string(from: Date())
        for _ in 0..<max(1, gained / 15) { caps.append(at) }
        if caps.count > 96 { caps.removeFirst(caps.count - 96) }
        d?.set(caps, forKey: ck)
    }

    // Undoes addHour for steps a fake burst slipped in. steps: [time, minutes before, hour] per accepted step, oldest
    // first; upTo: the tier's minutes before the undo. Each step's gain comes off its hour, and its capture times go.
    static func dropHours(_ tier: String, _ steps: [[Double]], _ upTo: Int) {
        let key = "fhour-" + tier + "-" + dayString(), ck = "fhour-cap-" + tier + "-" + dayString()
        var h = d?.dictionary(forKey: key) as? [String: Int] ?? [:]
        var caps = d?.stringArray(forKey: ck) ?? []
        for (i, s) in steps.enumerated() where s.count == 3 {
            let after = i + 1 < steps.count ? Int(steps[i + 1][1]) : upTo
            let gained = max(0, after - Int(s[1])), k = String(Int(s[2]))
            h[k] = max(0, (h[k] ?? 0) - gained); if h[k] == 0 { h.removeValue(forKey: k) }
            for _ in 0..<max(1, gained / 15) where !caps.isEmpty { caps.removeLast() }
        }
        d?.set(h, forKey: key); d?.set(caps, forKey: ck)
    }

    // Which lock is showing on an app right now, for the shield's words. Hard locks come before the Sentry.
    enum Why { case fortress(Double), ceasefire(Double?), banish(Double), treasury, sentry }
    static func why(_ app: ApplicationToken?, category: ActivityCategoryToken? = nil, web: WebDomainToken? = nil) -> Why {
        let onRed: Bool = { guard let r = targets("wall") ?? targets("banish") else { return false }; return (app.map { r.applicationTokens.contains($0) } ?? false) || (category.map { r.categoryTokens.contains($0) } ?? false) || (web.map { r.webDomainTokens.contains($0) } ?? false) }()
        if onRed {
            if fortressUntil > 0 { return .fortress(fortressUntil) }
            if banishUntil > 0 { return .banish(banishUntil) }
            if ceaseActive { return .ceasefire(ceaseEndsAt()) }
            if treasuryOut { return .treasury }
        }
        return .sentry
    }
}

import DeviceActivity
import FamilyControls
import ManagedSettings
import WidgetKit
import Foundation
import ActivityKit

// Runs in the background, separately from the app. iOS calls eventDidReachThreshold each
// time the day's total screen time passes another 5 minutes ("m5", "m10", ...).
// We keep only the highest step for the day, in the shared App Group, on this phone.
// Keep FortressAttributes identical to the copies in ScreenTimePlugin.swift and BlipWidget.swift.
struct FortressAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var start: Date
        var end: Date
        var won: Bool
        var kind: String   // "fortress" or "banish"
    }
}

class MonitorExtension: DeviceActivityMonitor {
    // Banish's morning card (handoff 65). Dec 3: at 7:03 AM the Lock Screen still said "Banished until 7 AM": the stale date
    // alone didn't redraw the card. So when the Banish watcher ends, the card is ended here with the won state, which iOS
    // shows right away, for 10 minutes. Waits briefly so the extension isn't stopped first.
    private func banishMorningCard() {
        guard #available(iOS 16.2, *) else { return }
        let done = DispatchSemaphore(value: 0)
        Task {
            for a in Activity<FortressAttributes>.activities where a.content.state.kind == "banish" {
                let st = a.content.state
                let bye = st.end.addingTimeInterval(10 * 60)   // shows for 10 minutes, then goes (handoff 65.1)
                await a.end(ActivityContent(state: FortressAttributes.ContentState(start: st.start, end: st.end, won: true, kind: "banish"), staleDate: nil),
                            dismissalPolicy: bye > Date() ? .after(bye) : .immediate)
            }
            done.signal()
        }
        _ = done.wait(timeout: .now() + 5)
        log("banish morning card")
    }

    // Fortress card (Matthew 2026-12-04): it stayed on the Lock Screen after the Fortress ended. When the wall comes down the
    // victory card ("Your fortress held") shows for 5 minutes, then goes by itself; "Claim victory" clears it sooner.
    private func fortressCardGone() {
        guard #available(iOS 16.2, *) else { return }
        let done = DispatchSemaphore(value: 0)
        Task {
            for a in Activity<FortressAttributes>.activities where a.content.state.kind == "fortress" {
                let st = a.content.state, bye = max(Date(), st.end).addingTimeInterval(5 * 60)
                await a.end(ActivityContent(state: FortressAttributes.ContentState(start: st.start, end: st.end, won: true, kind: "fortress"), staleDate: nil),
                            dismissalPolicy: .after(bye))
            }
            done.signal()
        }
        _ = done.wait(timeout: .now() + 5)
        log("fortress card ended")
    }

    // Any background run after a card's time is up clears it too, in case the end itself was missed: the Fortress after its
    // 5-minute victory card, Banish after its 10-minute morning card.
    private func pastCardsGone() {
        guard #available(iOS 16.2, *) else { return }
        let now = Date()
        let old = Activity<FortressAttributes>.activities.filter { a in
            let st = a.content.state
            return st.end.addingTimeInterval(st.kind == "banish" ? 10 * 60 : 5 * 60) <= now
        }
        guard !old.isEmpty else { return }
        let done = DispatchSemaphore(value: 0)
        Task { for a in old { await a.end(nil, dismissalPolicy: .immediate) }; done.signal() }
        _ = done.wait(timeout: .now() + 5)
        log("old weapon cards ended (\(old.count))")
    }

    let defaults = UserDefaults(suiteName: "group.io.github.gamesbyvidal.lifetime")

    private func today() -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    // TestFlight "Screen Time check": when each step arrived, kept on this phone with the daily totals (same 8-day purge).
    private func log(_ what: String) {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        let key = "log-" + today()
        var list = defaults?.stringArray(forKey: key) ?? []
        list.append(f.string(from: Date()) + " " + what)
        if list.count > 1500 { list.removeFirst(list.count - 1500) }
        defaults?.set(list, forKey: key)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        log(activity.rawValue + " end")
        if activity == DeviceActivityName("fretry") { return }
        // Fortress mode (Dynasty): the time the player chose is up, so the wall comes down.
        if activity == DeviceActivityName("wall") {
            Weapons.unlock("wall")
            defaults?.removeObject(forKey: "wall-until")
            WidgetCenter.shared.reloadAllTimelines()
            fortressCardGone()
        }
        // Other weapons (Shared/Weapons.swift).
        if activity.rawValue.hasPrefix("cease-") { Weapons.ceaseEnded(activity.rawValue) }
        if activity == DeviceActivityName("banish") { Weapons.unlock("banish"); defaults?.removeObject(forKey: "banish-until"); banishMorningCard() }
        if activity == DeviceActivityName("sentry-pass") { Weapons.passWatchEnded() }
        if activity == DeviceActivityName("sentry-use") { Weapons.passSweep("use end"); return }
        if activity.rawValue.hasPrefix("q-") { Weapons.questEnd(activity); return }
        Weapons.passSweep(activity.rawValue + " end")
        if activity == DeviceActivityName("treasury") { Weapons.treasuryNewDay() }
    }

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        pastCardsGone()
        log(activity.rawValue + " start (monitor)")
        // Safety net: if the counter isn't running when another watcher starts (midnight or a restart), start it again here,
        // so a day still counts even if Blip isn't opened (Nov 15: daily was missing from midnight until Blip was opened).
        // Blip friends game: "fclock" wakes us at midnight to send yesterday's points total. Its watchers never restart Classic's counter.
        // The app restarts fclock with the tier watchers (at most every 10 minutes on open), so the midnight work runs once a day.
        // Before this, every app open re-ran it, and its Treasury reset opened a spent Treasury again.
        if activity == DeviceActivityName("fclock") {
            let day = Friends.dayString()
            if defaults?.string(forKey: "fclock-ran") == day { return }
            defaults?.set(day, forKey: "fclock-ran"); friendsMidnight(); return
        }
        if activity == DeviceActivityName("fretry") { checkJoins(); sendYesterday(); fetchResults(); return }
        if activity == DeviceActivityName("wall") { return }
        if activity.rawValue.hasPrefix("cease-") { Weapons.ceaseStarted(activity.rawValue); return }
        if activity == DeviceActivityName("treasury") { Weapons.treasuryNewDay(); return }
        if activity == DeviceActivityName("sentry-pass") { Weapons.passWatchEnded(); return }
        if activity == DeviceActivityName("sentry-use") { return }
        Weapons.passSweep(activity.rawValue + " start")
        if activity == DeviceActivityName("banish") { return }
        if activity.rawValue.hasPrefix("tier-") { return }
        if activity != DeviceActivityName("daily"), !DeviceActivityCenter().activities.contains(DeviceActivityName("daily")) { restartDaily() }
        let key = "minutes-" + today()
        if defaults?.object(forKey: key) == nil { defaults?.set(0, forKey: key) }
        purgeOld()
    }

    // Keep about a week of daily totals (same rule as ScreenTimePlugin.purgeOld).
    private func purgeOld() {
        guard let d = defaults, let cutoff = Calendar.current.date(byAdding: .day, value: -8, to: Date()) else { return }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        let oldest = f.string(from: cutoff)
        for key in d.dictionaryRepresentation().keys {
            if key.hasPrefix("minutes-"), String(key.dropFirst(8)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("log-"), String(key.dropFirst(4)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("diag-"), String(key.dropFirst(5)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("hours-"), String(key.dropFirst(6)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("at-"), let day = key.split(separator: "-", maxSplits: 2).last, String(day) < oldest { d.removeObject(forKey: key) }
        }
    }

    // iOS 26 sometimes fires a burst of steps that can't be real (Nov 8: 12h 30m; Nov 12: 130m jumped to 940m within two
    // minutes while iPhone said about 3h 30m). Screen time can't grow faster than the clock: a new high is accepted only if
    // it is at most the last accepted high + the minutes since then + 5. Re-sent steps at or below the high are never affected.
    private func possible(_ m: Int, name: String) -> Bool {
        let now = Date().timeIntervalSince1970
        let atKey = "at-" + name + "-" + today()
        var rec = defaults?.dictionary(forKey: atKey) as? [String: Double] ?? [:]
        let lastM = rec["m"] ?? 0
        let lastT = rec["t"] ?? Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        // Logged-only watchers (picked, all, web: 15-minute steps) re-send a whole day's steps after a restart, out of order,
        // so for them the cap is the minutes since midnight. The scored counter ("daily") keeps the strict rule.
        let sinceMidnight = (now - Calendar.current.startOfDay(for: Date()).timeIntervalSince1970) / 60
        // Right after a recount (ScreenTimePlugin.recountToday), iPhone re-sends the whole day's steps at once and out of
        // order (Matthew's log 2026-12-06 17:19: 30m, 60m, 45m in one second), so for 10 minutes the tier cap is the
        // minutes since midnight instead (Red + Orange together are still held to the clock by the caller).
        let replay = now - (defaults?.double(forKey: "frecount-at") ?? 0) < 600
        let cap = name.hasPrefix("tier-") ? (replay ? sinceMidnight + 5 : lastM + (now - lastT) / 60 + 15) : name == "daily" ? lastM + (now - lastT) / 60 + 5 : max(lastM + (now - lastT) / 60 + 15, sinceMidnight + 5)
        if Double(m) > cap {
            let minute = floor(now / 60)
            if rec["warned"] != minute { rec["warned"] = minute; defaults?.set(rec, forKey: atKey); log(name + " jump to \(m)m ignored (faster than the clock)") }
            return false
        }
        rec["m"] = Double(m); rec["t"] = now
        defaults?.set(rec, forKey: atKey)
        return true
    }

    // TestFlight check: minutes gained in each hour of the day by a counter ("daily-14" = 2 PM), to compare with the
    // hourly bars in iPhone Settings. Logged only. REMOVE before App Store submission.
    private func addHour(_ name: String, _ gained: Int) {
        guard gained > 0 else { return }
        let key = "hours-" + today()
        var h = defaults?.dictionary(forKey: key) as? [String: Int] ?? [:]
        let k = name + "-\(Calendar.current.component(.hour, from: Date()))"
        h[k] = (h[k] ?? 0) + gained
        defaults?.set(h, forKey: key)
    }

    // A fake-step burst began: block new highs for 5 minutes, undo what each tier took in the last 2 minutes, and ask the
    // app to recount today on its next open.
    private func burstStarted(_ burstKey: String) {
        let nowT = Date().timeIntervalSince1970
        if nowT - (defaults?.double(forKey: burstKey) ?? 0) >= 300 { log("fake-step burst, new highs blocked for 5 min") }
        defaults?.set(nowT, forKey: burstKey)
        defaults?.set(true, forKey: "frecount-due")
        for tier in Friends.tiers {
            let hk = "fhist-" + tier + "-" + today(), key = "fmin-" + tier + "-" + today()
            var hist = defaults?.array(forKey: hk) as? [[Double]] ?? []
            guard let first = hist.firstIndex(where: { $0.count == 3 && $0[0] >= nowT - 120 }) else { continue }
            let back = Int(hist[first][1]), cur = defaults?.integer(forKey: key) ?? 0
            guard back < cur else { continue }
            Weapons.dropHours(tier, Array(hist[first...]), cur)
            hist.removeSubrange(first...)
            defaults?.set(hist, forKey: hk)
            defaults?.set(back, forKey: key)
            var rec = defaults?.dictionary(forKey: "at-tier-" + tier + "-" + today()) as? [String: Double] ?? [:]
            rec["m"] = Double(back); defaults?.set(rec, forKey: "at-tier-" + tier + "-" + today())
            log(tier + " back to \(back)m (undid \(cur - back)m from the burst)")
        }
        let r = defaults?.integer(forKey: "fmin-red-" + today()) ?? 0, o = defaults?.integer(forKey: "fmin-orange-" + today()) ?? 0
        Weapons.scheduleHerald(points: Friends.points(red: r, orange: o))
        WidgetCenter.shared.reloadAllTimelines()
    }

    // Same counter as ScreenTimePlugin.startMonitor (picked categories + apps, one event per 5 minutes, whole day, repeating).
    private func restartDaily() {
        guard let data = defaults?.data(forKey: "selection"),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else { log("counter missing, no selection to restart it"); return }
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for m in stride(from: 5, through: 16 * 60, by: 5) {
            if #available(iOS 17.4, *) {
                events[DeviceActivityEvent.Name("m\(m)")] = DeviceActivityEvent(applications: selection.applicationTokens, categories: selection.categoryTokens, webDomains: [], threshold: DateComponents(minute: m), includesPastActivity: true)
            } else {
                events[DeviceActivityEvent.Name("m\(m)")] = DeviceActivityEvent(applications: selection.applicationTokens, categories: selection.categoryTokens, webDomains: [], threshold: DateComponents(minute: m))
            }
        }
        let schedule = DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0), intervalEnd: DateComponents(hour: 23, minute: 59, second: 59), repeats: true)
        do { try DeviceActivityCenter().startMonitoring(DeviceActivityName("daily"), during: schedule, events: events); log("counter was missing, restarted (monitor)") }
        catch { log("counter was missing, restart failed: " + error.localizedDescription) }
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        pastCardsGone()
        if activity == DeviceActivityName("sentry-use") { Weapons.passSweep("used 15m"); return }
        if activity.rawValue.hasPrefix("q-") { Weapons.questStep(event, activity); return }
        Weapons.passSweep("step")
        // TestFlight check: per-category steps ("c3_45" = category #3 passed 45 minutes). Logged only, never counted.
        if activity == DeviceActivityName("treasury") {
            if event.rawValue.hasPrefix("used-"), let m = Int(event.rawValue.dropFirst(5)) { Weapons.noteTreasuryUsed(m); return }
            Weapons.treasurySpent(); return
        }
        if activity == DeviceActivityName("cats") { log("cat " + event.rawValue.dropFirst().replacingOccurrences(of: "_", with: ": ") + "m"); return }
        // TestFlight check: websites-only ("web45"), build 20 way ("picked45") and no-filter ("all45") watchers. Logged only, never counted.
        // TestFlight quick test ("qt-..." activities, "t7" = 7 minutes since the test started). New highs only.
        if activity.rawValue.hasPrefix("qt-") {
            guard let m = Int(event.rawValue.dropFirst()) else { return }
            let name = String(activity.rawValue.dropFirst(3))
            var best = defaults?.dictionary(forKey: "qt-best") as? [String: Int] ?? [:]
            if m > (best[name] ?? 0) { best[name] = m; defaults?.set(best, forKey: "qt-best"); log("test " + name + " \(m)m") }
            return
        }
        // Only new highs are logged: every app open makes iOS re-send all of today's steps, which flooded the log.
        if ["web", "apps", "picked", "all"].contains(activity.rawValue) {
            guard let m = Int(event.rawValue.drop(while: { $0.isLetter })) else { return }
            let key = "diag-" + today()
            var best = defaults?.dictionary(forKey: key) as? [String: Int] ?? [:]
            guard m > (best[activity.rawValue] ?? 0) else { return }
            guard possible(m, name: activity.rawValue) else { return }
            if activity.rawValue == "all" { addHour("all", m - (best["all"] ?? 0)) }
            best[activity.rawValue] = m; defaults?.set(best, forKey: key); log(activity.rawValue + " \(m)m")
            return
        }
        // Blip friends game: highest 15-minute step per tier today ("fmin-red-2026-11-25").
        if activity.rawValue.hasPrefix("tier-") {
            guard let m = Int(event.rawValue.dropFirst()) else { return }
            let tier = String(activity.rawValue.dropFirst(5))
            let key = "fmin-" + tier + "-" + today()
            let before = defaults?.integer(forKey: key) ?? 0
            guard m > before else { return }
            // Fake-step bursts (Matthew 2026-12-06, 3:43 PM: iPhone fired 570m, 720m, 630m... at once, and the smaller fake
            // steps in the same burst got past the clock rule, so 45m of Red became 270m). One impossible step marks the
            // whole burst: for 5 minutes no tier takes a new high, and highs taken in the 2 minutes before it are undone.
            // The next Conquer open recounts today from iPhone's own totals (Friends.recount in ScreenTimePlugin).
            let burstKey = "fburst-" + today(), nowT = Date().timeIntervalSince1970
            if nowT - (defaults?.double(forKey: burstKey) ?? 0) < 300 { log(tier + " \(m)m ignored (fake-step burst)"); return }
            // No Red + Orange clock rule: iPhone's own totals can overlap (Matthew's log 2026-12-07: Red 105m + Orange 105m
            // by 2:41 AM, confirmed by iPhone's recount), so that rule flagged real steps as a burst. Each tier keeps its own cap.
            guard possible(m, name: activity.rawValue) else { burstStarted(burstKey); return }
            var hist = defaults?.array(forKey: "fhist-" + tier + "-" + today()) as? [[Double]] ?? []
            hist.append([nowT, Double(before), Double(Calendar.current.component(.hour, from: Date()))])
            if hist.count > 40 { hist.removeFirst(hist.count - 40) }
            defaults?.set(hist, forKey: "fhist-" + tier + "-" + today())
            defaults?.set(m, forKey: key); log(tier + " \(m)m")   // TestFlight check: when each step arrived
            Weapons.addHour(tier, m - before)   // Royal Advisor and Missions read these hours (on the phone only)
            let r = defaults?.integer(forKey: "fmin-red-" + today()) ?? 0, o = defaults?.integer(forKey: "fmin-orange-" + today()) ?? 0
            Weapons.scheduleHerald(points: Friends.points(red: r, orange: o))
            WidgetCenter.shared.reloadAllTimelines() // Conquer's widgets show the new points
            return
        }
        guard let m = Int(event.rawValue.dropFirst()) else { return }
        let key = "minutes-" + today()
        let before = defaults?.integer(forKey: key) ?? 0
        guard m > before else { return }
        guard possible(m, name: "daily") else { return }
        addHour("daily", m - before)
        defaults?.set(m, forKey: key); log("\(m)m")
        WidgetCenter.shared.reloadAllTimelines() // Blip's widget shows the new step
    }
}

// ---------- Blip friends game: midnight send ----------
// Keep this copy of Friends identical to the one in ScreenTimePlugin.swift (the app and this extension can't share a file).
enum Friends {
    static let tiers = ["red", "orange"]
    static let cost = ["red": 40, "orange": 20]   // points per 15 minutes, the same for every player
    static let bank = 1000
    static let step = 15
    static let maxMinutes = 16 * 60
    static let keepDays = 41   // daily totals are kept 40 days (Lawyer ruling 2026-11-25)

    static func dayString(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"; return f.string(from: date)
    }
    static func points(red: Int, orange: Int) -> Int {
        let spent = (red / step) * cost["red"]! + (orange / step) * cost["orange"]!
        return max(0, bank - spent)
    }
    static func selection(_ d: UserDefaults?, _ tier: String) -> FamilyActivitySelection? {
        guard let data = d?.data(forKey: "tier-" + tier) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }
    // A tier change made after setup waits until the next day ("tier-next-..."), so nothing can change mid-day.
    static func applyPending(_ d: UserDefaults?) -> Bool {
        guard let d = d, let day = d.string(forKey: "tier-next-day"), day < dayString() else { return false }
        for t in tiers { if let data = d.data(forKey: "tier-next-" + t) { d.set(data, forKey: "tier-" + t); d.removeObject(forKey: "tier-next-" + t) } }
        d.removeObject(forKey: "tier-next-day")
        return true
    }
    // Starts (or replaces) one watcher per tier plus "fclock", which only wakes BlipMonitor at midnight to send yesterday's total.
    static func startWatchers(_ d: UserDefaults?) throws {
        let center = DeviceActivityCenter()
        // Blip Classic / Nomad watchers are not used by this game: stop them (iOS allows only 20 at once).
        let mine = Set((tiers.map { "tier-" + $0 } + ["fclock", "fretry", "wall"]).map { DeviceActivityName($0) })  // "wall" = Fortress mode
        // Never call stopMonitoring with an empty list: iOS reads [] as "stop everything" (Matthew's log 2026-11-29: every
        // app open ended the Sentry pass watchers, Banish and the other weapons' monitors).
        let stale = center.activities.filter { !mine.contains($0) && !Weapons.keeps($0) }
        if !stale.isEmpty { center.stopMonitoring(stale) }
        let schedule = DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0),
                                              intervalEnd: DateComponents(hour: 23, minute: 59, second: 59), repeats: true)
        for t in tiers {
            let name = DeviceActivityName("tier-" + t)
            guard let sel = selection(d, t), !(sel.applicationTokens.isEmpty && sel.categoryTokens.isEmpty) else { center.stopMonitoring([name]); continue }
            var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
            for m in stride(from: step, through: maxMinutes, by: step) {
                let n = DeviceActivityEvent.Name("m\(m)")
                if #available(iOS 17.4, *) {
                    events[n] = DeviceActivityEvent(applications: sel.applicationTokens, categories: sel.categoryTokens, webDomains: [], threshold: DateComponents(minute: m), includesPastActivity: true)
                } else {
                    events[n] = DeviceActivityEvent(applications: sel.applicationTokens, categories: sel.categoryTokens, webDomains: [], threshold: DateComponents(minute: m))
                }
            }
            // Same lesson as Blip's counter: replace without stopping first, stop+start only if iOS refuses.
            do { try center.startMonitoring(name, during: schedule, events: events) }
            catch { center.stopMonitoring([name]); try center.startMonitoring(name, during: schedule, events: events) }
        }
        let clock = DeviceActivityName("fclock")
        do { try center.startMonitoring(clock, during: schedule) }
        catch { center.stopMonitoring([clock]); try center.startMonitoring(clock, during: schedule) }
        d?.set(true, forKey: "friends-ready")
        Weapons.startQuests()   // side quests judged in the background
        startRetry(center)
        if d?.string(forKey: "friends-since") == nil { d?.set(dayString(), forKey: "friends-since"); d?.set(Date().timeIntervalSince1970, forKey: "friends-since-at") }  // first day that counts (and when, handoff 85)
    }
    // One more try at 7:45 AM, before the 8 AM results, for a total the midnight try couldn't send (Matthew 2026-12-22). It runs
    // to the end of the day, so an iPhone switched on after 7:45 still gets its try. Left alone once it is running, and never
    // takes the last of Apple's 20 watchers from a weapon.
    static func startRetry(_ center: DeviceActivityCenter) {
        let name = DeviceActivityName("fretry"), on = center.activities
        guard !on.contains(name), on.count < 19 else { return }
        try? center.startMonitoring(name, during: DeviceActivitySchedule(intervalStart: DateComponents(hour: 7, minute: 45),
                                                                        intervalEnd: DateComponents(hour: 23, minute: 59, second: 59), repeats: true))
    }
    static func purge(_ d: UserDefaults?) {
        guard let d = d, let cutoff = Calendar.current.date(byAdding: .day, value: -keepDays, to: Date()) else { return }
        let oldest = dayString(cutoff)
        for key in d.dictionaryRepresentation().keys where key.hasPrefix("fmin-") || key.hasPrefix("fhour-") || key.hasPrefix("fsent-") || key.hasPrefix("at-tier-") || key.hasPrefix("fhist-") || key.hasPrefix("fburst-") {
            let day = key.split(separator: "-").suffix(3).joined(separator: "-")
            if day < oldest { d.removeObject(forKey: key) }
        }
    }
}

extension MonitorExtension {
    // Side quests settle a day the player never opened Conquer (Matthew 2026-11-30). Before anything restarts, note whether
    // yesterday's Red total is complete: the Red counter was running at midnight, and it covered the whole day (it started
    // before the day did, or on iOS 17.4+, where a restarted counter recounts the day, at least 15 minutes before midnight).
    func markRedFull() {
        let cal = Calendar.current, today0 = cal.startOfDay(for: Date())
        guard let y0 = cal.date(byAdding: .day, value: -1, to: today0) else { return }
        let day = Friends.dayString(y0), since = defaults?.double(forKey: "tier-since-red") ?? 0
        let running = DeviceActivityCenter().activities.contains(DeviceActivityName("tier-red"))
        var past = false; if #available(iOS 17.4, *) { past = true }
        let full = running && since > 0 && (since <= y0.timeIntervalSince1970 || (past && since <= today0.timeIntervalSince1970 - 900))
        defaults?.set(full, forKey: "rfull-" + day)
        if let old = cal.date(byAdding: .day, value: -20, to: y0) { defaults?.removeObject(forKey: "rfull-" + Friends.dayString(old)) }
        log("quests: \(day) red total \(full ? "complete" : "not complete")")
    }

    // Just after midnight: apply tier changes picked yesterday, keep the watchers running, and send yesterday's points total.
    // The only data that leaves the phone is that one number (plus the anonymous player ID and match code it belongs to).
    func friendsMidnight() {
        markRedFull()
        if Friends.applyPending(defaults) { try? Friends.startWatchers(defaults); Weapons.startQuests(force: true); log("friends: tier changes applied") }
        else {
            let running = Set(DeviceActivityCenter().activities.map { $0.rawValue })
            if Friends.tiers.contains(where: { Friends.selection(defaults, $0) != nil && !running.contains("tier-" + $0) }) { try? Friends.startWatchers(defaults) }
        }
        Friends.purge(defaults)
        if Weapons.applyCeasePending() { Weapons.startCeasefires() }
        if Weapons.applyTreasuryPending() { Weapons.startTreasury() }
        Weapons.treasuryNewDay()
        Weapons.scheduleHerald(points: Friends.bank)
        guard let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()) else { return }
        let day = Friends.dayString(y)
        let mins = Friends.tiers.map { defaults?.integer(forKey: "fmin-" + $0 + "-" + day) ?? 0 }
        Weapons.armyMorning(day: Friends.dayString(), points: Friends.points(red: mins[0], orange: mins[1]))
        checkJoins()
        sendYesterday()
    }

    // While an invite waits: did a friend join yesterday? Then the battle is added here, so yesterday's total goes to it too and
    // the friend's first 8 AM result doesn't depend on this player opening the app. The app picks the join up from
    // "friends-joined" on its next open. Without a waiting invite nothing is asked; if this fails, the known battles go out as usual.
    func checkJoins() {
        guard let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()),
              var s = defaults?.dictionary(forKey: "friends-sync") as? [String: String], let waiting = s["waiting"], !waiting.isEmpty,
              let key = s["apiKey"], let project = s["projectId"], let refresh = s["refreshToken"] else { return }
        guard let id = signIn(apiKey: key, refresh: refresh) else { log("friends: waiting invites not checked"); return }
        let day = Friends.dayString(y), open = waiting.components(separatedBy: ",")
        let group = DispatchGroup(), lock = NSLock()
        var seats: [String: (other: String, start: String)] = [:]   // every invite that could be read; other is empty while the seat is free
        for code in open.prefix(12) {
            guard let url = URL(string: "https://firestore.googleapis.com/v1/projects/\(project)/databases/(default)/documents/matches/\(code)") else { continue }
            var r = URLRequest(url: url); r.timeoutInterval = 6
            r.setValue("Bearer " + id, forHTTPHeaderField: "Authorization")
            group.enter()
            URLSession.shared.dataTask(with: r) { data, resp, _ in
                defer { group.leave() }
                guard let http = resp as? HTTPURLResponse, http.statusCode == 200, let data = data,
                      let doc = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let f = doc["fields"] as? [String: [String: Any]] else { return }
                let ended = f["ended"]?["booleanValue"] as? Bool == true
                lock.lock(); defer { lock.unlock() }
                seats[code] = (ended ? "" : f["b"]?["stringValue"] as? String ?? "", f["startDay"]?["stringValue"] as? String ?? "")
            }.resume()
        }
        _ = group.wait(timeout: .now() + 7)
        lock.lock(); let got = seats; lock.unlock()
        if got.count == open.count { defaults?.set(Friends.dayString(), forKey: "friends-joins-day") }
        // Someone who joined after midnight has no finished day yet: that battle is found on the next open or the next midnight.
        let new = open.filter { c in got[c].map { !$0.other.isEmpty && !$0.start.isEmpty && $0.start <= day } ?? false }
        guard !new.isEmpty else { return }
        var codes = (s["match"] ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
        var others = s["rivals"]?.components(separatedBy: ",") ?? []
        if others.count != codes.count { others = codes.map { _ in "" } }
        var joined = defaults?.dictionary(forKey: "friends-joined") ?? [:]
        for c in new where !codes.contains(c) {
            guard let seat = got[c] else { continue }
            codes.append(c); others.append(seat.other); joined[c] = ["other": seat.other, "startDay": seat.start]
        }
        s["match"] = codes.joined(separator: ","); s["rivals"] = others.joined(separator: ",")
        s["waiting"] = open.filter { !new.contains($0) }.joined(separator: ",")
        defaults?.set(s, forKey: "friends-sync"); defaults?.set(joined, forKey: "friends-joined")
        // Yesterday may have gone out already without the new battle. Sending it again is safe: the first total always stands.
        defaults?.removeObject(forKey: "fsent-" + day)
        log("friends: \(new.count) joined, found by the phone")
    }

    // Sends yesterday's total: just after midnight, and again at 7:45 AM if that didn't go through. Does nothing once it's sent.
    func sendYesterday() {
        guard let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()) else { return }
        let day = Friends.dayString(y)
        guard let since = defaults?.string(forKey: "friends-since"), day >= since else { return }
        guard defaults?.bool(forKey: "fsent-" + day) != true, let s = defaults?.dictionary(forKey: "friends-sync") as? [String: String],
              let key = s["apiKey"], let project = s["projectId"], let refresh = s["refreshToken"], let uid = s["uid"], let match = s["match"] else { return }
        // One iPhone scores an army (history protection, part 1): only the days this phone was told it scores.
        if let f = s["scoreFrom"], day < f { log("friends: \(day) is scored on the other iPhone"); return }
        if let u = s["scoreUntil"], day >= u { log("friends: \(day) is scored on the other iPhone"); return }
        let m = Friends.tiers.map { defaults?.integer(forKey: "fmin-" + $0 + "-" + day) ?? 0 }
        let points = Friends.points(red: m[0], orange: m[1])
        // Conquer build 4: up to 12 one-on-one matches (Dynasty; 6 free), comma-separated codes. One upload per match, one sign-in for all.
        let codes = match.split(separator: ",").map(String.init).filter { !$0.isEmpty }
        if sendPoints(apiKey: key, project: project, refresh: refresh, uid: uid, matches: codes, day: day, points: points, device: s["device"] ?? "") {
            defaults?.set(true, forKey: "fsent-" + day); log("friends: sent \(day) to \(codes.count)")
        } else { log("friends: send failed for some matches, the next try is at 7:45 AM or when the app is opened") }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // At 7:45 AM, brings yesterday's totals to this phone (each rival's, and mine as the server has it), so the 8 AM seal opens
    // without waiting for the network (Matthew 2026-12-24). The app reads them from "friends-mornings", kept for 7 days.
    func fetchResults() {
        guard let y = Calendar.current.date(byAdding: .day, value: -1, to: Date()),
              let s = defaults?.dictionary(forKey: "friends-sync") as? [String: String], let key = s["apiKey"], let project = s["projectId"],
              let refresh = s["refreshToken"], let uid = s["uid"], let match = s["match"], let others = s["rivals"] else { return }
        let day = Friends.dayString(y), codes = match.components(separatedBy: ","), ids = others.components(separatedBy: ",")
        guard codes.count == ids.count, let id = signIn(apiKey: key, refresh: refresh) else { log("friends: morning results not read"); return }
        let group = DispatchGroup(), lock = NSLock()
        var res: [String: [String: Any]] = [:]
        for (code, rival) in zip(codes, ids).prefix(12) where !code.isEmpty && !rival.isEmpty {
            for who in [rival, uid] {
                guard let url = URL(string: "https://firestore.googleapis.com/v1/projects/\(project)/databases/(default)/documents/matches/\(code)/days/\(day)_\(who)") else { continue }
                var r = URLRequest(url: url); r.timeoutInterval = 10
                r.setValue("Bearer " + id, forHTTPHeaderField: "Authorization")
                group.enter()
                URLSession.shared.dataTask(with: r) { data, resp, _ in
                    defer { group.leave() }
                    guard let http = resp as? HTTPURLResponse, http.statusCode == 200, let data = data,
                          let doc = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let f = doc["fields"] as? [String: [String: Any]],
                          let text = f["points"]?["integerValue"] as? String, let points = Int(text) else { return }
                    lock.lock(); defer { lock.unlock() }
                    var one = res[code] ?? [:]
                    if who == uid { one["me"] = points } else {
                        one["p"] = points
                        if let ti = f["ti"]?["stringValue"] as? String { one["ti"] = ti }
                        if f["cc"]?["booleanValue"] as? Bool == true { one["cc"] = true }
                    }
                    res[code] = one
                }.resume()
            }
        }
        _ = group.wait(timeout: .now() + 11)
        lock.lock(); let got = res; lock.unlock()
        var all = defaults?.dictionary(forKey: "friends-mornings") ?? [:]
        all[day] = got
        for old in all.keys.sorted().dropLast(7) { all[old] = nil }
        defaults?.set(all, forKey: "friends-mornings")
        log("friends: \(got.values.filter { $0["p"] != nil }.count) of \(codes.count) results ready for 8 AM")
    }

    // Blocking (the extension may be ended as soon as this callback returns), at most about 25 seconds in all.
    private func request(_ req: URLRequest) -> [String: Any]? {
        let sem = DispatchSemaphore(value: 0)
        var out: [String: Any]?
        var r = req; r.timeoutInterval = 12
        URLSession.shared.dataTask(with: r) { data, resp, _ in
            if let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode), let data = data {
                out = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
            }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 13)
        return out
    }
    private func signIn(apiKey: String, refresh: String) -> String? {
        guard let tokenURL = URL(string: "https://securetoken.googleapis.com/v1/token?key=" + apiKey) else { return nil }
        var t = URLRequest(url: tokenURL); t.httpMethod = "POST"
        t.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let enc = refresh.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? refresh
        t.httpBody = ("grant_type=refresh_token&refresh_token=" + enc).data(using: .utf8)
        return request(t)?["id_token"] as? String
    }
    func sendPoints(apiKey: String, project: String, refresh: String, uid: String, matches: [String], day: String, points: Int, device: String = "") -> Bool {
        guard let id = signIn(apiKey: apiKey, refresh: refresh) else { return false }
        var ok = true
        for match in matches.prefix(12) { ok = sendOne(id: id, project: project, uid: uid, match: match, day: day, points: points, device: device) && ok }
        return ok
    }
    // Day totals can't be changed once sent (Firestore rules): if one is already there, the first total stands.
    private func sendOne(id: String, project: String, uid: String, match: String, day: String, points: Int, device: String) -> Bool {
        let path = "https://firestore.googleapis.com/v1/projects/\(project)/databases/(default)/documents/matches/\(match)/days/\(day)_\(uid)"
        guard let url = URL(string: path) else { return false }
        var p = URLRequest(url: url); p.httpMethod = "PATCH"
        p.setValue("Bearer " + id, forHTTPHeaderField: "Authorization")
        p.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let iso = ISO8601DateFormatter().string(from: Date())
        var fields: [String: Any] = ["uid": ["stringValue": uid], "day": ["stringValue": day],
                                     "points": ["integerValue": String(points)], "at": ["timestampValue": iso]]
        if !device.isEmpty { fields["dev"] = ["stringValue": device] }
        if defaults?.bool(forKey: "fsent-cc-" + day) == true { fields["cc"] = ["booleanValue": true] }   // handoff 61: colors changed that day
        // Handoff 75: the title and its King/Queen form ("duke:q"), never the medal count. If the server's rules don't
        // take titles yet, the total is sent again without it.
        if let ti = (defaults?.dictionary(forKey: "friends-sync") as? [String: String])?["title"], !ti.isEmpty {
            fields["ti"] = ["stringValue": ti]
            p.httpBody = try? JSONSerialization.data(withJSONObject: ["fields": fields])
            if request(p) != nil { return true }
            fields["ti"] = nil
        }
        p.httpBody = try? JSONSerialization.data(withJSONObject: ["fields": fields])
        if request(p) != nil { return true }
        var g = URLRequest(url: url); g.httpMethod = "GET"
        g.setValue("Bearer " + id, forHTTPHeaderField: "Authorization")
        return request(g) != nil
    }
}

import Foundation
import CoreText
import Capacitor
import SwiftUI
import FamilyControls
import DeviceActivity
import ManagedSettings
import UserNotifications
import WidgetKit
import ActivityKit
import AppIntents
import AVFoundation
import UIKit
import MessageUI
import Security
import StoreKit
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

// Bridge between the game (index.html) and Apple's Screen Time API.
// Only "the day's total passed N minutes" comes back; never which apps were used.
@objc(ScreenTimePlugin)
public class ScreenTimePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "ScreenTimePlugin"
    public let jsName = "ScreenTime"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "status", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "authorize", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pickApps", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "minutesFor", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkLog", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "quickTest", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "resync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "remindOn", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "remindOff", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "env", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "widget", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "liveStart", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "liveEnd", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "nomadWidget", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "lastStep", returnType: CAPPluginReturnPromise),
        // Blip friends game (build 1)
        CAPPluginMethod(name: "tierPick", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "tierStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dynastyStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dynastyPlans", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dynastyBuy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dynastyManage", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dynastyRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "tierCommit", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "tierCancel", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsStart", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsResync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsMinutes", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsSync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsMorning", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "friendsWipe", returnType: CAPPluginReturnPromise),
        // History protection, part 1: iCloud Keychain sign-in and this iPhone's own ID
        CAPPluginMethod(name: "keychainGet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "keychainSet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "keychainDelete", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudGet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ageCheck", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudSet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudDelete", returnType: CAPPluginReturnPromise),
        // Conquer Your Screen Time (build 4)
        CAPPluginMethod(name: "notifySchedule", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "grantRecapNote", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifyStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openAppSettings", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "conquerWidget", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "widgetPic", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "haptic", returnType: CAPPluginReturnPromise),
        // Dynasty tools (build 5)
        CAPPluginMethod(name: "wallStart", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "wallStop", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "wallStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "weaponStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "weaponsResume", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sentryPick", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sentrySet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sentryTiming", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "banishStart", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "banishMorning", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ceaseSet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "treasurySet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "heraldSet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "advisorPush", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "questBanner", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "redHours", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "guardLabels", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "weaponListPick", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "weaponOpenPick", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sentryCheck", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sentryClosePasses", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "weaponListReset", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "messageCompose", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "askRating", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "banishStop", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ceaseEndNow", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "treasuryOpen", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pendingLink", returnType: CAPPluginReturnPromise),
        // Joining from an invite (handoff 154)
        CAPPluginMethod(name: "clipLink", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pasteShow", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pasteHide", returnType: CAPPluginReturnPromise)
    ]

    static let group = "group.io.github.gamesbyvidal.lifetime"
    static let selectionKey = "selection"
    static let stepMinutes = 5
    static let maxMinutes = 16 * 60

    private var defaults: UserDefaults? { UserDefaults(suiteName: Self.group) }

    // The invite screen's Paste button while it is up (handoff 154).
    private var pasteView: InvitePasteView?
    private var pasteCall: CAPPluginCall?

    // Capacitor's notification router owns the notification delegate once the bridge is up; Conquer's 8 AM
    // notification actions are handled through it.
    override public func load() {
        // A notification tapped while Conquer is already open: the page is told to ask for the link.
        NotificationCenter.default.addObserver(forName: Conquer.linkTapped, object: nil, queue: .main) { [weak self] _ in self?.bridge?.triggerWindowJSEvent(eventName: "conquerlink") }
        bridge?.notificationRouter.localNotificationHandler = Conquer.notes
        Conquer.registerCategory()
        Dynasty.listen()
    }

    @objc func status(_ call: CAPPluginCall) {
        Self.purgeOld(defaults)
        let picked = defaults?.data(forKey: Self.selectionKey) != nil
        // authorizationStatus reads "not determined" for a moment after launch, then loads the real value. Wait up to 3 seconds for it.
        Task { @MainActor in
            var s = AuthorizationCenter.shared.authorizationStatus
            var tries = 0
            while s == .notDetermined && tries < 15 {
                try? await Task.sleep(nanoseconds: 200_000_000)
                s = AuthorizationCenter.shared.authorizationStatus
                tries += 1
            }
            let state = s == .approved ? "approved" : s == .denied ? "denied" : "notDetermined"
            call.resolve(["authorized": s == .approved, "state": state, "picked": picked])
        }
    }

    // Apple's permission prompt has to be asked for on the main thread, or it never appears.
    @objc func authorize(_ call: CAPPluginCall) {
        Task { @MainActor in
            if AuthorizationCenter.shared.authorizationStatus == .approved { call.resolve(["authorized": true]); return }
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                call.resolve(["authorized": true])
            } catch {
                call.resolve(["authorized": false, "error": error.localizedDescription])
            }
        }
    }

    @objc func pickApps(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            // includeEntireCategory: a picked category also covers its websites and apps added later (Safari browsing was being missed).
            var saved = FamilyActivitySelection(includeEntireCategory: true)
            if self.defaults?.bool(forKey: "entireCategory") == true, let data = self.defaults?.data(forKey: Self.selectionKey),
               let old = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) { saved = old }
            let picker = PickerView(selection: saved) { picked in
                self.bridge?.viewController?.dismiss(animated: true)
                guard let picked = picked else { call.resolve(["picked": false]); return }
                if let data = try? JSONEncoder().encode(picked) { self.defaults?.set(data, forKey: Self.selectionKey) }
                self.defaults?.set(true, forKey: "entireCategory")
                call.resolve(["picked": true])
            }
            self.bridge?.viewController?.present(UIHostingController(rootView: picker), animated: true)
        }
    }

    // Watches the whole day (midnight to midnight, repeating) with one event per 5 minutes (192 events, up to 16 hours).
    // On iOS 17.4+ each event also counts what was used earlier today (includesPastActivity), so a restart never loses minutes.
    static func startMonitor(_ d: UserDefaults?, reason: String) throws {
        guard let data = d?.data(forKey: selectionKey),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            throw NSError(domain: "Conquer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Pick apps first"])
        }
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true)
        // The counter watches the picked categories and apps (pick All, then search for Safari and add it: Safari is in no category).
        // Websites are left out on purpose: Safari's own time already covers them, and counting both double counts.
        // History: picked categories + websites missed Safari (Nov 6: 1h vs iPhone 2h21m). An event with no filter
        // ("all activity", build 21) counted idle time (Nov 8: 12h30m vs 1h10m), so it is only watched for the log now.
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for m in stride(from: stepMinutes, through: maxMinutes, by: stepMinutes) {
            let name = DeviceActivityEvent.Name("m\(m)")
            if #available(iOS 17.4, *) {
                events[name] = DeviceActivityEvent(applications: selection.applicationTokens, categories: selection.categoryTokens, webDomains: [], threshold: DateComponents(minute: m), includesPastActivity: true)
            } else {
                events[name] = DeviceActivityEvent(applications: selection.applicationTokens, categories: selection.categoryTokens, webDomains: [], threshold: DateComponents(minute: m))
            }
        }
        // One time after build 21: today's stored total came from the no-filter counter (idle time included), so start today
        // over. The restart below makes iOS re-send today's real steps (includesPastActivity).
        if d?.bool(forKey: "reset-b22") != true {
            let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
            let day = f.string(from: Date())
            d?.removeObject(forKey: "minutes-" + day); d?.removeObject(forKey: "diag-" + day)
            d?.set(true, forKey: "reset-b22")
            log(d, "today's total reset (build 21 counted idle time)")
        }
        let center = DeviceActivityCenter()
        log(d, "restarting counter (" + reason + ")")
        // No stopMonitoring first: starting an activity that is already monitored replaces it, so the counter is never
        // left stopped if iOS suspends Blip between the two calls (Nov 15: daily was off from midnight until Blip opened).
        // Only if iOS refuses the replacement do we stop and start again.
        do { try center.startMonitoring(.daily, during: schedule, events: events) }
        catch {
            log(d, "counter replace refused (" + error.localizedDescription + "), stopping and starting")
            center.stopMonitoring([.daily])
            try center.startMonitoring(.daily, during: schedule, events: events)
        }
        log(d, "counter started, picked categories + apps (" + reason + ")")
        // The old per-category watcher ("cats") is retired: the "picked", "web" and "apps" watchers below replace it.
        center.stopMonitoring([DeviceActivityName("cats"), DeviceActivityName("apps")])
        // TestFlight check: three watchers that are logged only, never counted: websites only, the build 20 counter
        // (categories + apps + websites) and the build 21 counter (no filter).
        func part(_ name: String, apps: Set<ApplicationToken> = [], cats: Set<ActivityCategoryToken> = [], webs: Set<WebDomainToken> = [], all: Bool = false, upTo: Int = 240, step: Int = 15) {
            guard all || !apps.isEmpty || !cats.isEmpty || !webs.isEmpty else { return }
            var ev: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
            for m in stride(from: step, through: upTo, by: step) {
                let n = DeviceActivityEvent.Name("\(name)\(m)")
                if #available(iOS 17.4, *) {
                    ev[n] = DeviceActivityEvent(applications: apps, categories: cats, webDomains: webs, threshold: DateComponents(minute: m), includesPastActivity: true)
                } else {
                    ev[n] = DeviceActivityEvent(applications: apps, categories: cats, webDomains: webs, threshold: DateComponents(minute: m))
                }
            }
            let a = DeviceActivityName(name)
            center.stopMonitoring([a])
            do { try center.startMonitoring(a, during: schedule, events: ev) }
            catch { Self.log(d, name + " watcher failed: " + error.localizedDescription) }
        }
        part("web", webs: selection.webDomainTokens)
        // The build 20 way (picked apps, categories and websites) and the build 21 way (no filter), side by side.
        part("picked", apps: selection.applicationTokens, cats: selection.categoryTokens, webs: selection.webDomainTokens, upTo: 480)
        part("all", all: true, upTo: 480)
        // The retired "relay" test counter (builds 27-28) re-fired within a minute of each re-arm on iOS 26: stop it if still running.
        center.stopMonitoring([DeviceActivityName("relay")])
        log(d, d?.bool(forKey: "entireCategory") == true ? "whole categories incl. websites: on" : "whole categories incl. websites: OFF (re-pick in Change what counts)")
    }

    // Restarting the watchers is a slow call into iOS. Capacitor runs every plugin call on one shared queue, so a slow restart
    // used to hold up everything behind it (the Screen Time check timed out on Nov 8). Restarts now run on their own queue.
    static let work = DispatchQueue(label: "io.github.gamesbyvidal.lifetime.screentime")

    @objc func start(_ call: CAPPluginCall) {
        let d = defaults
        Self.work.async {
            do {
                try Self.startMonitor(d, reason: "connect or change what counts")
                d?.set(Date().timeIntervalSince1970, forKey: "last-resync")
                call.resolve(["started": true])
            } catch {
                call.reject("Could not start: \(error.localizedDescription)")
            }
        }
    }

    // Called each time the app opens. On iOS 17.4+ restarting with includesPastActivity makes iOS re-check today's
    // full total and re-send any 5-minute steps it missed. Older iOS would lose earlier minutes on a restart, so it skips.
    @objc func resync(_ call: CAPPluginCall) {
        guard #available(iOS 17.4, *) else { call.resolve(["resynced": false]); return }
        guard AuthorizationCenter.shared.authorizationStatus == .approved else { call.resolve(["resynced": false]); return }
        // At most every 10 minutes: each restart makes iOS re-send all of today's steps.
        let d = defaults
        if let last = d?.double(forKey: "last-resync"), Date().timeIntervalSince1970 - last < 600 { call.resolve(["resynced": false]); return }
        d?.set(Date().timeIntervalSince1970, forKey: "last-resync")
        Self.work.async {
            do {
                try Self.startMonitor(d, reason: "app opened, re-sync")
                call.resolve(["resynced": true])
            } catch {
                Self.log(d, "re-sync failed: " + error.localizedDescription)
                call.resolve(["resynced": false])
            }
        }
    }

    // day: "YYYY-MM-DD" in the phone's time zone. Returns the highest 5-minute step reached, or null.
    @objc func minutesFor(_ call: CAPPluginCall) {
        let day = call.getString("day") ?? ""
        defaults?.synchronize() // pick up steps the background counter just wrote
        if let m = defaults?.object(forKey: "minutes-" + day) as? Int { call.resolve(["minutes": m]) }
        else { call.resolve(["minutes": NSNull()]) }
    }

    // TestFlight "Screen Time check": the day's log of when each 5-minute step arrived, plus what is being counted.
    static func log(_ d: UserDefaults?, _ what: String) {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let t = DateFormatter(); t.locale = Locale(identifier: "en_US_POSIX"); t.dateFormat = "HH:mm"
        let key = "log-" + f.string(from: Date())
        var list = d?.stringArray(forKey: key) ?? []
        list.append(t.string(from: Date()) + " " + what)
        d?.set(list, forKey: key)
    }
    @objc func checkLog(_ call: CAPPluginCall) {
        let day = call.getString("day") ?? ""
        var apps = 0, cats = 0, webs = 0
        if let data = defaults?.data(forKey: Self.selectionKey), let sel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            apps = sel.applicationTokens.count; cats = sel.categoryTokens.count; webs = sel.webDomainTokens.count
        }
        let acts = DeviceActivityCenter().activities.map { $0.rawValue }
        call.resolve(["log": Array((defaults?.stringArray(forKey: "log-" + day) ?? []).suffix(300)), "apps": apps, "categories": cats, "webDomains": webs, "watching": acts,
                      "diag": defaults?.dictionary(forKey: "diag-" + day) ?? [:],
                      "hours": defaults?.dictionary(forKey: "hours-" + day) ?? [:],
                      "qt": defaults?.dictionary(forKey: "qt-best") ?? [:], "qtStart": defaults?.double(forKey: "qt-start") ?? 0])
    }

    // TestFlight quick test: four counting methods side by side from this moment for one hour, in 1-minute steps,
    // counting only use AFTER the tap (includesPastActivity false). Lets us compare against iPhone Screen Time many times a day.
    // Logged only, never counted toward the Blip.
    static let qtNames = ["qt-counter", "qt-web", "qt-all", "qt-cats"]
    @objc func quickTest(_ call: CAPPluginCall) {
        guard let d = defaults, let data = d.data(forKey: Self.selectionKey),
              let sel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else { call.reject("Pick apps first"); return }
        Self.work.async { Self.runQuickTest(d, sel, call) }
    }
    static func runQuickTest(_ d: UserDefaults, _ sel: FamilyActivitySelection, _ call: CAPPluginCall) {
        let cal = Calendar.current, now = Date()
        let startDate = now.addingTimeInterval(-120)
        var endDate = now.addingTimeInterval(3600)
        if !cal.isDate(endDate, inSameDayAs: now) { endDate = cal.date(bySettingHour: 23, minute: 59, second: 59, of: now) ?? endDate }
        if endDate.timeIntervalSince(startDate) < 16 * 60 { call.reject("Too close to midnight. Try after 12:05 AM."); return }
        let comps: (Date) -> DateComponents = { cal.dateComponents([.hour, .minute, .second], from: $0) }
        let schedule = DeviceActivitySchedule(intervalStart: comps(startDate), intervalEnd: comps(endDate), repeats: false)
        let center = DeviceActivityCenter()
        center.stopMonitoring(Self.qtNames.map { DeviceActivityName($0) })
        d.removeObject(forKey: "qt-best")
        d.set(now.timeIntervalSince1970, forKey: "qt-start")
        let sets: [(String, Set<ApplicationToken>, Set<ActivityCategoryToken>, Set<WebDomainToken>)] = [
            ("qt-counter", sel.applicationTokens, sel.categoryTokens, []),        // the real counter (categories + apps incl. Safari)
            ("qt-web", sel.applicationTokens, sel.categoryTokens, sel.webDomainTokens), // build 20 way (with websites)
            ("qt-all", [], [], []),                                               // build 21 way (no filter)
            ("qt-cats", [], sel.categoryTokens, [])                               // categories only (without Safari and other picked apps)
        ]
        var failed: [String] = []
        for (name, apps, cats, webs) in sets {
            var ev: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
            for m in 1...60 {
                let n = DeviceActivityEvent.Name("t\(m)")
                if #available(iOS 17.4, *) {
                    ev[n] = DeviceActivityEvent(applications: apps, categories: cats, webDomains: webs, threshold: DateComponents(minute: m), includesPastActivity: false)
                } else {
                    ev[n] = DeviceActivityEvent(applications: apps, categories: cats, webDomains: webs, threshold: DateComponents(minute: m))
                }
            }
            do { try center.startMonitoring(DeviceActivityName(name), during: schedule, events: ev) }
            catch { failed.append(name + ": " + error.localizedDescription) }
        }
        Self.log(d, "quick test started" + (failed.isEmpty ? "" : " (failed: " + failed.joined(separator: "; ") + ")"))
        call.resolve(["started": failed.count < sets.count, "failed": failed])
    }

    // Daily totals are only kept for about a week (privacy policy). Keys look like "minutes-YYYY-MM-DD".
    static let keepDays = 8
    static func purgeOld(_ d: UserDefaults?) {
        guard let d = d else { return }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -keepDays, to: Date()) else { return }
        let oldest = f.string(from: cutoff)
        for key in d.dictionaryRepresentation().keys {
            if key.hasPrefix("minutes-"), String(key.dropFirst(8)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("log-"), String(key.dropFirst(4)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("diag-"), String(key.dropFirst(5)) < oldest { d.removeObject(forKey: key) }
            if key.hasPrefix("hours-"), String(key.dropFirst(6)) < oldest { d.removeObject(forKey: key) }
        }
    }

    // Optional morning reminder, off until the player turns it on in Settings (the permission prompt shows only then).
    // One a day, and it only says the next year is ready: never results, minutes, streaks or the shop.
    static let reminderID = "blip-morning"
    @objc func remindOn(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "Conquer"
        let hour = call.getInt("hour") ?? 8, minute = call.getInt("minute") ?? 0
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { call.resolve(["granted": false]); return }
            let content = UNMutableNotificationContent()
            content.body = call.getString("body") ?? "\(name)'s next year is ready" // Nomad sends its own morning line
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
            center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
            center.add(UNNotificationRequest(identifier: Self.reminderID, content: content, trigger: trigger)) { err in
                call.resolve(["granted": err == nil])
            }
        }
    }
    // TestFlight builds have a sandbox receipt; App Store builds don't. Testing tools only show in TestFlight.
    // What Blip's widget draws besides the count: goal, name, age, streak and the Blip's look. On this phone only.
    @objc func widget(_ call: CAPPluginCall) {
        var info: [String: Any] = [:]
        info["goal"] = call.getInt("goal") ?? 120
        info["name"] = call.getString("name") ?? ""
        info["age"] = call.getInt("age") ?? 0
        info["streak"] = call.getInt("streak") ?? 0
        info["skin"] = call.getString("skin") ?? "#f1c27d"
        info["hair"] = call.getString("hair") ?? "#3b2a4a"
        info["girl"] = call.getBool("girl") ?? false
        info["glum"] = call.getBool("glum") ?? false
        // The player's own Blip, drawn by the app (only sent when the look changes).
        var newArt = false
        if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            for name in ["faceHappy", "faceGlum", "faceNeutral", "bodyHappy", "bodyGlum", "lineHappy", "lineGlum", "lineNeutral"] {
                if let b64 = call.getString(name), let data = Data(base64Encoded: b64) {
                    try? data.write(to: dir.appendingPathComponent("widget-" + name + ".png"), options: .atomic)
                    newArt = true
                }
            }
        }
        let old = defaults?.dictionary(forKey: "widget") as NSDictionary?
        if newArt || old == nil || !old!.isEqual(to: info) { defaults?.set(info, forKey: "widget") }
        // Always redraw while Blip is open (free for apps in the foreground), on top of the monitor's redraws.
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve()
    }

    @objc func env(_ call: CAPPluginCall) {
        call.resolve(["testflight": Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt",
                      "version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""])
    }
    @objc func remindOff(_ call: CAPPluginCall) {
        Conquer.clearMornings { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.reminderID]); call.resolve() }
    }
}

extension DeviceActivityName { static let daily = Self("daily") }

private struct PickerView: View {
    @State var selection: FamilyActivitySelection
    let done: (FamilyActivitySelection?) -> Void
    var body: some View {
        NavigationView {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle("Tick All, then search Safari")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { done(nil) } }
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { done(selection) } }
                }
        }
    }
}

// Fortress mode Live Activity. Keep FortressAttributes identical to the copy in BlipWidget.swift.
struct FortressAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var start: Date
        var end: Date
        var won: Bool
        var kind: String   // "fortress" or "banish"
    }
}

// "Claim victory" on the finished Fortress and Banish cards (Matthew 2026-12-04, iOS 17): one tap clears the card.
// Keep this identical in BlipWidget.swift and ScreenTimePlugin.swift (the button lives in the widget, the app runs it).
@available(iOS 17.0, *)
struct FortressDoneIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Claim victory"
    @Parameter(title: "Kind") var kind: String
    init() { kind = "fortress" }
    init(kind: String) { self.kind = kind }
    func perform() async throws -> some IntentResult {
        for a in Activity<FortressAttributes>.activities where a.content.state.kind == kind { await a.end(nil, dismissalPolicy: .immediate) }
        return .result()
    }
}

// ---------- Blip Nomad: the lock-screen countdown (Live Activity), started from the app ----------
// Keep BlipTripAttributes identical to the copy in BlipWidget.swift.
struct BlipTripAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var emoji: String
        var next: String
        var start: Date
        var end: Date
    }
    var name: String
}

extension ScreenTimePlugin {
    // Starts the countdown, or updates the one already showing. endsAt is in milliseconds (JavaScript time).
    @objc func liveStart(_ call: CAPPluginCall) {
        guard #available(iOS 16.2, *) else { call.resolve(["ok": false, "reason": "ios"]); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { call.resolve(["ok": false, "reason": "off"]); return }
        if let b64 = call.getString("icon"), let data = Data(base64Encoded: b64),
           let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            try? data.write(to: dir.appendingPathComponent("live-icon.png"), options: .atomic)
        }
        let end = Date(timeIntervalSince1970: (call.getDouble("endsAt") ?? Date().timeIntervalSince1970 * 1000) / 1000)
        let state = BlipTripAttributes.ContentState(title: call.getString("title") ?? "", emoji: call.getString("emoji") ?? "🎒",
                                                    next: call.getString("next") ?? "", start: Date(), end: max(end, Date().addingTimeInterval(60)))
        let content = ActivityContent(state: state, staleDate: state.end)
        let name = call.getString("name") ?? "Conquer"
        Task {
            if let a = Activity<BlipTripAttributes>.activities.first, a.attributes.name == name {
                await a.update(content)
                call.resolve(["ok": true])
                return
            }
            for a in Activity<BlipTripAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
            do {
                _ = try Activity.request(attributes: BlipTripAttributes(name: name), content: content, pushType: nil)
                call.resolve(["ok": true])
            } catch {
                call.resolve(["ok": false, "reason": error.localizedDescription])
            }
        }
    }
    @objc func liveEnd(_ call: CAPPluginCall) {
        guard #available(iOS 16.2, *) else { call.resolve(); return }
        Task {
            for a in Activity<BlipTripAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
            call.resolve()
        }
    }
}

// Blip Nomad widgets (build 33, Lawyer OK 2026-11-20): what Sam is up to, the Coins and the saving goal. Status only, never shop items,
// prices or promotions. Kept in the App Group on this phone only; the widget works out the next Coin from Blip's count.
extension ScreenTimePlugin {
    @objc func nomadWidget(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        var info: [String: Any] = [:]
        for k in ["name", "act", "emoji", "readyTitle", "save", "saveShort", "job"] { info[k] = call.getString(k) ?? "" }
        for k in ["coins", "today", "count", "goal", "prog", "need", "ready", "cost"] { info[k] = call.getInt(k) ?? 0 }
        info["down"] = call.getDouble("down") ?? 0
        info["t"] = call.getDouble("t") ?? Date().timeIntervalSince1970 * 1000
        for k in ["over", "room", "sunrise"] { info[k] = call.getBool(k) ?? false }
        if let b64 = call.getString("scene"), let data = Data(base64Encoded: b64),
           let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            try? data.write(to: dir.appendingPathComponent("nomad-scene.png"), options: .atomic)
        }
        d?.set(info, forKey: "nomad")
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve()
    }
    // When Blip's count took its last 5-minute step on a day (for the sunrise gem). Milliseconds, or 0 if there was none.
    @objc func lastStep(_ call: CAPPluginCall) {
        let day = call.getString("day") ?? ""
        let rec = UserDefaults(suiteName: Self.group)?.dictionary(forKey: "at-daily-" + day) as? [String: Double] ?? [:]
        call.resolve(["t": (rec["t"] ?? 0) * 1000, "m": rec["m"] ?? 0])
    }
}

// ---------- Blip friends game (build 1, plan v2 + Lawyer OK 2026-11-25) ----------
// Two tiers, each a fixed set of Apple categories the player ticks in Apple's picker: Red (Social, Entertainment),
// Orange (Games, Shopping & Food, Safari). Two tiers only (Matthew 2026-11-25: Yellow dropped to make setup easier).
// Anything not picked costs nothing (Free). Each tier is watched in 15-minute steps; only the highest step per tier per day
// is kept, in the App Group on this phone. The only thing that ever leaves the phone is the day's points total
// (BlipMonitor uploads it just after midnight; see MonitorExtension.swift). Never minutes, apps or tiers.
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
            guard let sel = selection(d, t), !(sel.applicationTokens.isEmpty && sel.categoryTokens.isEmpty) else { center.stopMonitoring([name]); d?.removeObject(forKey: "tier-since-" + t); continue }
            // Missions need proof the counter was running for their whole window: when this run of the watcher began.
            let wasOn = center.activities.contains(name)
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
            if !wasOn || d?.object(forKey: "tier-since-" + t) == nil { d?.set(Date().timeIntervalSince1970, forKey: "tier-since-" + t) }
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

// Apple's list with a card pinned above it that keeps showing what to tick, so the player never has to remember it
// or go back. The card counts ticks as they happen (Apple gives counts, never names) and turns green when they match.
// Styled in Blip Friends' Black and Gold look; the sheet is forced dark so Apple's list matches the card.
private enum ConquerStyle {
    static let bg = Color(red: 0x0d/255, green: 0x0d/255, blue: 0x0f/255)
    static let card = Color(red: 0x1c/255, green: 0x1c/255, blue: 0x21/255)
    static let ink = Color(red: 0xf5/255, green: 0xf1/255, blue: 0xe6/255)
    static let dim = Color(red: 0xb5/255, green: 0xad/255, blue: 0x99/255)
    static let ivory = Color(red: 0xec/255, green: 0xe4/255, blue: 0xd0/255)
    static let free = Color(red: 0x6f/255, green: 0xc2/255, blue: 0x9b/255)
    static let red = Color(red: 0xe8/255, green: 0x6a/255, blue: 0x74/255)
    static let orange = Color(red: 0xdc/255, green: 0x9c/255, blue: 0x55/255)
}
private struct TierPickerView: View {
    @State var selection: FamilyActivitySelection
    let title: String
    let tier: String
    let ticks: [String]
    let wantCategories: Int
    let wantApps: Int
    let done: (FamilyActivitySelection?, Bool, Int) -> Void
    // With includeEntireCategory, iPhone lists each app of a ticked category in applicationTokens too, so the raw app
    // count can't tell whether Safari was ticked (Matthew 2026-12-09: "All set" before ticking Safari). Instead count
    // the apps ticked on their own: a change in apps while the categories stay the same. A ticked category's apps may
    // arrive a moment after it, so nothing counts in the first second after a category changed.
    @State private var extra: Int
    @State private var lastCats: Int
    @State private var lastApps: Int
    @State private var catsAt = Date.distantPast
    init(selection: FamilyActivitySelection, title: String, tier: String, ticks: [String], wantCategories: Int, wantApps: Int, own: Int?,
         done: @escaping (FamilyActivitySelection?, Bool, Int) -> Void) {
        let c = selection.categoryTokens.count, a = selection.applicationTokens.count
        _selection = State(initialValue: selection)
        self.title = title; self.tier = tier; self.ticks = ticks
        self.wantCategories = wantCategories; self.wantApps = wantApps; self.done = done
        // A saved pick that passed before is taken as having its apps ticked. One that didn't pass brings its own count
        // along (a friend of Matthew's, 2026-12-30: after a try without Safari, the next try said Safari was ticked, and ticking it failed).
        _extra = State(initialValue: own ?? (c == wantCategories && a >= wantApps ? wantApps : 0))
        _lastCats = State(initialValue: c); _lastApps = State(initialValue: a)
    }
    private var cats: Int { selection.categoryTokens.count }
    private var matches: Bool { cats == wantCategories && (wantApps == 0 ? extra == 0 : extra >= wantApps) }
    private func track(_ s: FamilyActivitySelection) {
        let c = s.categoryTokens.count, a = s.applicationTokens.count
        if c != lastCats { catsAt = Date() }
        else if a < lastApps || Date().timeIntervalSince(catsAt) > 1 { extra = max(0, extra + a - lastApps) }
        lastCats = c; lastApps = a
    }
    private var tierColor: Color { tier == "red" ? ConquerStyle.red : ConquerStyle.orange }
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tick these, then tap Done").font(.subheadline).foregroundColor(ConquerStyle.dim)
                    ForEach(ticks, id: \.self) { t in
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle").foregroundColor(tierColor)
                            Text(t).fontWeight(.semibold).foregroundColor(ConquerStyle.ink)
                        }
                    }
                    HStack(spacing: 6) {
                        Image(systemName: matches ? "checkmark.circle.fill" : "circle.dashed")
                        Text(matches ? "All set. Tap Done." : "Ticked: \(cats) of \(wantCategories) categories" + (wantApps > 0 ? ", \(min(extra, wantApps)) of \(wantApps) app" : ""))
                    }
                    .font(matches ? Font.footnote.weight(.semibold) : Font.footnote)
                    .foregroundColor(matches ? ConquerStyle.free : ConquerStyle.dim)
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 18).fill(ConquerStyle.card))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(matches ? ConquerStyle.free.opacity(0.6) : Color.white.opacity(0.08), lineWidth: 1))
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 4)
                .background(ConquerStyle.bg)
                FamilyActivityPicker(selection: $selection)
                    .onChange(of: selection) { track($0) }
            }
            .background(ConquerStyle.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Circle().fill(tierColor).frame(width: 10, height: 10)
                        Text(title).font(.system(.headline, design: .serif)).foregroundColor(ConquerStyle.ink)
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { done(nil, false, 0) }.foregroundColor(ConquerStyle.dim)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: { done(selection, matches, extra) }) { Text("Done").fontWeight(.semibold) }.foregroundColor(ConquerStyle.ivory)
                }
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(ConquerStyle.ivory)
        .preferredColorScheme(.dark)
    }
}

extension ScreenTimePlugin {
    // tier: red | orange. ticks: the names to show above Apple's list. categories/apps: how many to expect.
    // Resolves with the counts picked, so the web side can say "that doesn't look right" if they don't match.
    @objc func tierPick(_ call: CAPPluginCall) {
        let tier = call.getString("tier") ?? ""
        guard Friends.tiers.contains(tier) else { call.reject("Unknown tier"); return }
        let d = UserDefaults(suiteName: Self.group)
        let titles = ["red": "Red: 40 soldiers per 15 min", "orange": "Orange: 20 soldiers per 15 min"]
        let ticks = (call.getArray("ticks", String.self) ?? []).filter { !$0.isEmpty }
        let wantCategories = call.getInt("categories") ?? 0, wantApps = call.getInt("apps") ?? 0
        DispatchQueue.main.async {
            var saved = FamilyActivitySelection(includeEntireCategory: true)
            // stage: the Settings "Red and Orange apps" flow (handoff 61) keeps picks aside until the player taps Save.
            let stage = call.getBool("stage") ?? false
            // practice: "Replay setup as a new player" in test builds (Matthew 2026-12-30). Apple's real list, but the picks stay in
            // their own place that nothing counts, so the player's own apps and rivals aren't touched. fresh: starts empty.
            let practice = call.getBool("practice") ?? false
            if practice && call.getBool("fresh") ?? false { for k in ["practice-", "pick-own-practice-"] { d?.removeObject(forKey: k + tier) } }
            let key = practice ? "practice-" + tier : stage && d?.data(forKey: "tier-try-" + tier) != nil ? "tier-try-" + tier
                : d?.data(forKey: "tier-next-" + tier) != nil ? "tier-next-" + tier : "tier-" + tier
            if let data = d?.data(forKey: key), let old = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) { saved = old }
            let picker = TierPickerView(selection: saved, title: titles[tier]!, tier: tier, ticks: ticks, wantCategories: wantCategories, wantApps: wantApps,
                                        own: d?.object(forKey: "pick-own-" + key) as? Int) { picked, ok, own in
                self.bridge?.viewController?.dismiss(animated: true)
                guard let picked = picked, let data = try? JSONEncoder().encode(picked) else { call.resolve(["picked": false]); return }
                // Before the first start, picks apply right away. After that, they apply from tomorrow.
                let later = !practice && d?.bool(forKey: "friends-ready") == true
                let to = (practice ? "practice-" : stage ? "tier-try-" : later ? "tier-next-" : "tier-") + tier
                if ok { d?.removeObject(forKey: "pick-own-" + to) } else { d?.set(own, forKey: "pick-own-" + to) }
                if practice { d?.set(data, forKey: to) }
                else if stage { d?.set(data, forKey: "tier-try-" + tier) }
                else if later { d?.set(data, forKey: "tier-next-" + tier); d?.set(Friends.dayString(), forKey: "tier-next-day") }
                else { d?.set(data, forKey: "tier-" + tier) }
                call.resolve(["picked": true, "tomorrow": later, "categories": picked.categoryTokens.count, "apps": picked.applicationTokens.count, "ok": ok])
            }
            let host = UIHostingController(rootView: picker)
            host.overrideUserInterfaceStyle = .dark  // Apple's list follows this, so it matches the Black and Gold card
            self.bridge?.viewController?.present(host, animated: true)
        }
    }
    // Save in the "Red and Orange apps" flow: the staged picks count from midnight (today keeps the old ones), and today's
    // total tells rivals the colors changed ("fsent-cc-<day>", sent as cc: true, never which apps).
    @objc func tierCommit(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        var n = 0
        for t in Friends.tiers { if let data = d?.data(forKey: "tier-try-" + t) { d?.set(data, forKey: "tier-next-" + t); d?.removeObject(forKey: "tier-try-" + t); n += 1 } }
        if n > 0 { d?.set(Friends.dayString(), forKey: "tier-next-day"); d?.set(true, forKey: "fsent-cc-" + Friends.dayString()) }
        call.resolve(["saved": n > 0, "day": Friends.dayString()])
    }
    @objc func tierCancel(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        for t in Friends.tiers { d?.removeObject(forKey: "tier-try-" + t); d?.removeObject(forKey: "pick-own-tier-try-" + t) }
        call.resolve([:])
    }
    // How many apps and categories each tier has (counts only; Apple never tells us which).
    @objc func tierStatus(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        var out: [String: Any] = ["ready": d?.bool(forKey: "friends-ready") == true, "pending": d?.string(forKey: "tier-next-day") != nil,
                                  "since": d?.string(forKey: "friends-since") ?? "", "sinceAt": d?.double(forKey: "friends-since-at") ?? 0]
        for t in Friends.tiers {
            let s = Friends.selection(d, t)
            out[t] = ["apps": s?.applicationTokens.count ?? 0, "categories": s?.categoryTokens.count ?? 0]
        }
        call.resolve(out)
    }
    @objc func friendsStart(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        Self.work.async {
            do { try Friends.startWatchers(d); d?.set(Date().timeIntervalSince1970, forKey: "friends-resync"); call.resolve(["started": true]) }
            catch { call.reject("Could not start: \(error.localizedDescription)") }
        }
    }
    // Each app open: apply tomorrow's tier changes once the day has turned, and (iOS 17.4+, at most every 10 minutes)
    // restart the watchers so iOS re-sends any 15-minute steps it missed.
    @objc func friendsResync(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        guard d?.bool(forKey: "friends-ready") == true, AuthorizationCenter.shared.authorizationStatus == .approved else { call.resolve(["resynced": false]); return }
        let applied = Friends.applyPending(d)
        var due = applied, recounted = false
        if #available(iOS 17.4, *) { due = due || Date().timeIntervalSince1970 - (d?.double(forKey: "friends-resync") ?? 0) > 600 }
        // Recount today after a fake-step burst (BlipMonitor sets "frecount-due"), and once on the first open of this build
        // (Matthew 2026-12-06: a burst turned 45m of Red into 270m). Not while a burst is still going (5 minutes).
        if #available(iOS 17.4, *), d?.bool(forKey: "frecount-due") == true || d?.string(forKey: "frecount-build") != "1",
           Date().timeIntervalSince1970 - (d?.double(forKey: "fburst-" + Friends.dayString()) ?? 0) >= 300 {
            Self.recountToday(d); due = true; recounted = true
        }
        guard due else { call.resolve(["resynced": false]); return }
        d?.set(Date().timeIntervalSince1970, forKey: "friends-resync")
        Self.work.async {
            do { try Friends.startWatchers(d); call.resolve(["resynced": true, "applied": applied, "recounted": recounted]) }
            catch { call.resolve(["resynced": false]) }
        }
    }
    // Clears today's Red and Orange minutes (and their hours and capture times); the watcher restart that follows makes
    // iPhone re-send today's real steps from its own totals (includesPastActivity), which count again from zero.
    static func recountToday(_ d: UserDefaults?) {
        let day = Friends.dayString()
        var was: [String] = []
        for t in Friends.tiers {
            was.append(t + " \(d?.integer(forKey: "fmin-" + t + "-" + day) ?? 0)m")
            for k in ["fmin-", "at-tier-", "fhist-", "fhour-", "fhour-cap-"] { d?.removeObject(forKey: k + t + "-" + day) }
        }
        d?.removeObject(forKey: "frecount-due"); d?.set("1", forKey: "frecount-build")
        d?.removeObject(forKey: "fburst-" + day); d?.set(Date().timeIntervalSince1970, forKey: "frecount-at")
        Weapons.log("recount today (was " + was.joined(separator: ", ") + ")")
    }
    // day: "YYYY-MM-DD". Minutes per tier (15-minute steps) and the day's points, on this phone only.
    @objc func friendsMinutes(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        d?.synchronize()
        let day = call.getString("day") ?? Friends.dayString()
        var out: [String: Any] = [:]
        var m: [String: Int] = [:]
        for t in Friends.tiers { let v = d?.integer(forKey: "fmin-" + t + "-" + day) ?? 0; m[t] = v; out[t] = v }
        out["points"] = Friends.points(red: m["red"]!, orange: m["orange"]!)
        out["sent"] = d?.bool(forKey: "fsent-" + day) == true
        Friends.purge(d)
        call.resolve(out)
    }
    // The results BlipMonitor brought to this phone at 7:45 AM: day, then match code, then p (rival), me, ti, cc. Also the friends
    // who joined overnight (match code, then other, startDay) and the last day it could look at every waiting invite.
    @objc func friendsMorning(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        d?.synchronize()
        call.resolve(["days": d?.dictionary(forKey: "friends-mornings") ?? [:], "joined": d?.dictionary(forKey: "friends-joined") ?? [:], "joinsDay": d?.string(forKey: "friends-joins-day") ?? ""])
    }
    // What BlipMonitor needs to send the points total at midnight: the online service's public key and project,
    // this player's anonymous sign-in token and the match code. Pass nothing to clear it.
    @objc func friendsSync(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        if let sent = call.getString("sentDay") { d?.set(true, forKey: "fsent-" + sent); call.resolve(); return }
        var info: [String: String] = [:]
        let need = ["apiKey", "projectId", "refreshToken", "uid"]   // and at least one battle, or an invite waiting for a friend
        // device, scoreFrom, scoreUntil (optional): this iPhone's ID and the days it scores (history protection, part 1).
        for k in need + ["match", "waiting", "rivals", "device", "scoreFrom", "scoreUntil", "title"] { if let v = call.getString(k), !v.isEmpty { info[k] = v } }
        if need.allSatisfy({ info[$0] != nil }), info["match"] != nil || info["waiting"] != nil { d?.set(info, forKey: "friends-sync") } else { d?.removeObject(forKey: "friends-sync") }
        // Joins the app knows about by now are done with.
        let open = Set((info["waiting"] ?? "").components(separatedBy: ","))
        if let joined = d?.dictionary(forKey: "friends-joined") { d?.set(joined.filter { open.contains($0.key) }, forKey: "friends-joined") }
        call.resolve()
    }
    // ---------- History protection, part 1 (Keychain) ----------
    // sync true: the player's iCloud Keychain (the army's anonymous sign-in, rival names, crests; end-to-end encrypted
    // by Apple, never sent to our server). sync false: this iPhone only (a random ID for the phone, survives reinstalls).
    private func kcQuery(_ key: String, _ sync: Bool) -> [String: Any] {
        return [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "conquer",
                kSecAttrAccount as String: key, kSecAttrSynchronizable as String: sync ? kCFBooleanTrue as Any : kCFBooleanFalse as Any]
    }
    @objc func keychainGet(_ call: CAPPluginCall) {
        guard let key = call.getString("key") else { call.resolve([:]); return }
        var q = kcQuery(key, call.getBool("sync") ?? false)
        q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: AnyObject?
        if SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data, let v = String(data: data, encoding: .utf8) {
            call.resolve(["value": v])
        } else { call.resolve([:]) }
    }
    @objc func keychainSet(_ call: CAPPluginCall) {
        guard let key = call.getString("key"), let data = call.getString("value")?.data(using: .utf8) else { call.resolve(["ok": false]); return }
        let sync = call.getBool("sync") ?? false, q = kcQuery(key, sync)
        let upd: [String: Any] = [kSecValueData as String: data]
        var st = SecItemUpdate(q as CFDictionary, upd as CFDictionary)
        if st == errSecItemNotFound {
            var add = q; add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = sync ? kSecAttrAccessibleAfterFirstUnlock : kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            st = SecItemAdd(add as CFDictionary, nil)
        }
        call.resolve(["ok": st == errSecSuccess])
    }
    @objc func keychainDelete(_ call: CAPPluginCall) {
        guard let key = call.getString("key") else { call.resolve([:]); return }
        SecItemDelete(kcQuery(key, call.getBool("sync") ?? false) as CFDictionary)
        call.resolve([:])
    }

    // ---------- History protection, part 2 (iCloud key-value storage) ----------
    // Dynasty history older than the server's 40 days lives only on the phone, so a copy goes to the player's own
    // iCloud (key-value storage, about 1 MB, never our server). Without the iCloud entitlement this simply doesn't sync.
    @objc func cloudGet(_ call: CAPPluginCall) {
        guard let key = call.getString("key") else { call.resolve([:]); return }
        let kv = NSUbiquitousKeyValueStore.default
        kv.synchronize()
        if let v = kv.string(forKey: key) { call.resolve(["value": v]) } else { call.resolve([:]) }
    }
    @objc func cloudSet(_ call: CAPPluginCall) {
        guard let key = call.getString("key"), let v = call.getString("value") else { call.resolve(["ok": false]); return }
        let kv = NSUbiquitousKeyValueStore.default
        kv.set(v, forKey: key)
        call.resolve(["ok": kv.synchronize()])
    }
    @objc func cloudDelete(_ call: CAPPluginCall) {
        guard let key = call.getString("key") else { call.resolve([:]); return }
        let kv = NSUbiquitousKeyValueStore.default
        kv.removeObject(forKey: key); kv.synchronize()
        call.resolve([:])
    }

    // "Delete my data": stops the watchers and removes everything this game kept on the phone.
    @objc func friendsWipe(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        DeviceActivityCenter().stopMonitoring((Friends.tiers.map { "tier-" + $0 } + ["fclock", "fretry"]).map { DeviceActivityName($0) })
        for key in (d?.dictionaryRepresentation() ?? [:]).keys where key.hasPrefix("fmin-") || key.hasPrefix("fsent-") || key.hasPrefix("at-tier-")
            || key.hasPrefix("tier-") || key.hasPrefix("friends-") { d?.removeObject(forKey: key) }
        Conquer.forgetWidget()
        Conquer.lowerWall(d)
        WidgetCenter.shared.reloadAllTimelines()
        Conquer.clearMornings { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.reminderID]); call.resolve() }
    }

    // ---------- Conquer Your Screen Time (build 4) ----------

    // The 8 AM notifications for the next 7 mornings, each with its own words (one rival, several, Monday).
    // items: [{day: "YYYY-MM-DD", body}]. Never a winner or a score. The wax seal is the picture; actions
    // "Break the seal" (opens the app, which shows the reveal) and "Remind me in an hour" (handled in AppDelegate).
    // Free week of Dynasty (handoff 49.5): one reminder on the last day, only if the player turned the recap on.
    // Lawyer wording, exactly: no price, nothing about subscribing.
    // Handoff 50: has the player answered Apple's notification pop-up? "unknown" = never asked, "off" = Don't Allow.
    @objc func notifyStatus(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current().getNotificationSettings { st in
            switch st.authorizationStatus {
            case .notDetermined: call.resolve(["status": "unknown"])
            case .denied: call.resolve(["status": "off"])
            case .provisional: call.resolve(["status": "quiet"])   // handoff 97: quiet alerts, not an answer yet
            default: call.resolve(["status": "on"])
            }
        }
    }
    @objc func openAppSettings(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            call.resolve()
        }
    }
    @objc func grantRecapNote(_ call: CAPPluginCall) {
        let id = "conquer-grant-recap", center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let at = call.getDouble("at") ?? 0
        guard call.getBool("on") == true, at > Date().timeIntervalSince1970 + 60 else { call.resolve(["scheduled": false]); return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { call.resolve(["scheduled": false]); return }
            let c = UNMutableNotificationContent(); c.body = "Your free week ends today. See what you conquered."; c.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: Date(timeIntervalSince1970: at))
            center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))) { _ in
                call.resolve(["scheduled": true]) }
        }
    }
    @objc func notifySchedule(_ call: CAPPluginCall) {
        let hour = call.getInt("hour") ?? 8
        let items = (call.getArray("items", JSObject.self) ?? []).compactMap { o -> (String, String)? in
            guard let day = o["day"] as? String, let body = o["body"] as? String else { return nil }
            // The words for that morning once tonight's army is known ("{n}" = the number). The midnight check fills them in.
            let gd = UserDefaults(suiteName: Conquer.group)
            if let army = o["army"] as? String { gd?.set(army, forKey: "morning-army-" + day) } else { gd?.removeObject(forKey: "morning-army-" + day) }
            return (day, body)
        }
        Conquer.shareSeal()
        let center = UNUserNotificationCenter.current()
        Conquer.registerCategory()
        // Handoff 97: "quiet" = Apple's provisional authorization (Notification Center only, no pop-up) for a player who hasn't chosen.
        // Without it, the normal request shows Apple's pop-up the first time (also upgrading from quiet).
        let opts: UNAuthorizationOptions = call.getBool("quiet") == true ? [.alert, .sound, .provisional] : [.alert, .sound]
        center.requestAuthorization(options: opts) { granted, _ in
            guard granted else { call.resolve(["granted": false]); return }
            Conquer.clearMornings {
                center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])  // the older single daily reminder
                let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
                let group = DispatchGroup()
                for (day, body) in items {
                    guard let date = f.date(from: day) else { continue }
                    var comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
                    comps.hour = hour; comps.minute = 0
                    let req = UNNotificationRequest(identifier: Conquer.morningPrefix + day, content: Conquer.content(body),
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
                    group.enter(); center.add(req) { _ in group.leave() }
                }
                group.notify(queue: .main) { call.resolve(["granted": true]) }
            }
        }
    }

    // What the widgets show besides today's points (handoffs 175 + 176): widgetInfo() in index.html, stored as it comes and read
    // by BlipWidget. Only days whose seal is broken. On this phone only.
    //  - info + pics: store it, remove pictures no longer named, answer which ones are missing.  - pics alone: which are missing.
    //  - neither: forget everything.
    @objc func conquerWidget(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group), info = call.getString("info")
        guard let pics = call.getArray("pics", String.self) else {
            Conquer.forgetWidget()
            WidgetCenter.shared.reloadAllTimelines()
            call.resolve(["missing": [String]()])
            return
        }
        let here = Set((try? FileManager.default.contentsOfDirectory(atPath: Conquer.widgetPics?.path ?? "")) ?? [])
        if let info {
            d?.set(Data(info.utf8), forKey: Conquer.widgetKey)
            for old in here.subtracting(pics) { if let f = Conquer.widgetPics?.appendingPathComponent(old) { try? FileManager.default.removeItem(at: f) } }
            Conquer.shareFont()
            WidgetCenter.shared.reloadAllTimelines()
        }
        call.resolve(["missing": pics.filter { !here.contains($0) }])
    }
    // One picture for the widgets, drawn by the page. Without a name: all are there, redraw the widgets.
    @objc func widgetPic(_ call: CAPPluginCall) {
        if let name = call.getString("name"), name.range(of: "^[A-Za-z0-9#-]+$", options: .regularExpression) != nil,
           let data = Data(base64Encoded: call.getString("data") ?? ""), let dir = Conquer.widgetPics {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            // Readable while the phone is locked, or the Lock Screen's shields would stay empty.
            try? data.write(to: dir.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } else {
            WidgetCenter.shared.reloadAllTimelines()
        }
        call.resolve()
    }

    // ---------- Fortress mode (Dynasty; was Shield Wall): one tap locks the Red apps for 1, 2 or 4 hours ----------
    // Uses the Red apps and categories the player ticked at setup. Apple's standard shield covers them until the time
    // is up; BlipMonitor lowers it when the "wall" interval ends, even if the app is closed. Scoring is unchanged.
    @objc func wallStart(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        // Handoff 39: 15 minutes (Apple's shortest schedule; the interval starts a minute early, so it's 16) to 8 hours (the Live Activity limit). Older pages send whole hours.
        let minutes = max(15, min(480, call.getInt("minutes") ?? (call.getInt("hours") ?? 1) * 60))
        guard let sel = Weapons.targets("wall") else { call.reject("No weapons list picked"); return }
        let now = Date(), end = now.addingTimeInterval(Double(minutes) * 60)
        Weapons.lock("wall", sel)
        d?.set(end.timeIntervalSince1970, forKey: "wall-until")
        let cal = Calendar.current, parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(intervalStart: cal.dateComponents(parts, from: now.addingTimeInterval(-60)),
                                              intervalEnd: cal.dateComponents(parts, from: end), repeats: false)
        let center = DeviceActivityCenter(), name = DeviceActivityName("wall")
        center.stopMonitoring([name])
        do { try center.startMonitoring(name, during: schedule) } catch { /* the app also lowers it when opened after the end */ }
        // The forged fortress (drawn by the page) for the Lock Screen card, then the Live Activity itself (handoff 35).
        if let b64 = call.getString("art"), let data = Data(base64Encoded: b64),
           let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            try? data.write(to: dir.appendingPathComponent("fortress-art.png"), options: .atomic)
        }
        Conquer.fortressLiveStart(start: now, end: end, kind: "fortress")
        call.resolve(["until": end.timeIntervalSince1970])
    }
    // Leaving early (after the 10-second wait in the app, handoff 117) or when time is up.
    @objc func wallStop(_ call: CAPPluginCall) {
        Conquer.lowerWall(UserDefaults(suiteName: Self.group))
        Conquer.fortressLiveSettle(kind: "fortress", early: true)
        call.resolve()
    }
    @objc func wallStatus(_ call: CAPPluginCall) {
        let d = UserDefaults(suiteName: Self.group)
        let until = d?.double(forKey: "wall-until") ?? 0
        if until > 0 && until <= Date().timeIntervalSince1970 { Conquer.lowerWall(d); Conquer.fortressLiveSettle(kind: "fortress", early: false); call.resolve(["until": 0]); return }
        if until == 0 { Conquer.fortressLiveSettle(kind: "fortress", early: false) }
        call.resolve(["until": until])
    }

    // Handoff section 13: seal = one firm tap; win = success haptic + one short chime; loss = one soft tap. Nothing else.
    // Apple's own rating box. iOS decides whether it appears (at most 3 times a year; never in TestFlight).
    @objc func askRating(_ call: CAPPluginCall) {
        Task { @MainActor in
            if let scene = self.bridge?.viewController?.view.window?.windowScene { AppStore.requestReview(in: scene) }
            call.resolve()
        }
    }

    // Opens the share sheet (sheet: true, the share card), or Messages with the To field empty. Never sends by itself.
    // png (base64, no prefix) is attached as the only content when given; text fills the body when given.
    // If this phone can't send messages, the share sheet opens instead.
    @objc func messageCompose(_ call: CAPPluginCall) {
        let text = call.getString("text") ?? ""
        let png = call.getString("png").flatMap { Data(base64Encoded: $0) }
        DispatchQueue.main.async {
            guard let vc = self.bridge?.viewController else { call.resolve(["sent": false]); return }
            let top = vc.presentedViewController ?? vc
            // sheet: true = the share sheet (Messages, Instagram Stories, Save Image...), for the weekly battle report (handoff 74).
            if !call.getBool("sheet", false) && MFMessageComposeViewController.canSendText() && (png == nil || MFMessageComposeViewController.canSendAttachments()) {
                let m = MFMessageComposeViewController()
                if !text.isEmpty { m.body = text }
                if let png = png { m.addAttachmentData(png, typeIdentifier: "public.png", filename: "Conquer.png") }
                let d = ComposeDelegate { result in
                    ComposeDelegate.current = nil
                    call.resolve(["sent": result == .sent, "via": "messages"])
                }
                ComposeDelegate.current = d
                m.messageComposeDelegate = d
                top.present(m, animated: true)
            } else {
                var items: [Any] = []
                if let png = png, let img = UIImage(data: png) { items.append(img) }
                if !text.isEmpty { items.append(text) }
                let a = UIActivityViewController(activityItems: items, applicationActivities: nil)
                a.popoverPresentationController?.sourceView = top.view
                a.completionWithItemsHandler = { _, done, _, _ in call.resolve(["sent": done, "via": "share"]) }
                top.present(a, animated: true)
            }
        }
    }

    @objc func haptic(_ call: CAPPluginCall) {
        let kind = call.getString("kind") ?? ""
        DispatchQueue.main.async {
            switch kind {
            case "seal": UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            case "sealHeavy":   // handoff 70: an unbroken army (all 1,000 kept) breaks the seal harder
                let g = UIImpactFeedbackGenerator(style: .heavy); g.impactOccurred(intensity: 1)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) { UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1) }
            case "win": UINotificationFeedbackGenerator().notificationOccurred(.success); Conquer.chime()
            case "loss": UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            case "medium": UIImpactFeedbackGenerator(style: .medium).impactOccurred()   // the 8 AM reveal: shields clash, swords lock
            case "heavy": UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)   // handoff 162: weapons turning on
            case "light": UIImpactFeedbackGenerator(style: .light).impactOccurred()
            case "tap": UISelectionFeedbackGenerator().selectionChanged()
            default: break
            }
            call.resolve()
        }
    }
}

enum Conquer {
    static let group = "group.io.github.gamesbyvidal.lifetime"
    static let widgetKey = "conquer-widget"
    static var widgetPics: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: ScreenTimePlugin.group)?.appendingPathComponent("widget-pics") }
    static func forgetWidget() {
        UserDefaults(suiteName: ScreenTimePlugin.group)?.removeObject(forKey: widgetKey)
        if let dir = widgetPics { try? FileManager.default.removeItem(at: dir) }
    }
    static let morningPrefix = "conquer-morning-"
    static let linkTapped = Notification.Name("conquer-link-tapped")
    static let category = "conquer-seal"
    static let actionBreak = "break-seal"
    static let actionLater = "remind-hour"
    private static var player: AVAudioPlayer?
    static let notes = ConquerNotes()

    // "Remind me in an hour": the same words again, an hour later. Any other tap opens Conquer, and the page asks with pendingLink() where
    // to go: the Royal Advisor's Monday report (58.3), or the medal of a "Side quest won" (194).
    static func handle(_ response: UNNotificationResponse, done: @escaping () -> Void) {
        guard response.actionIdentifier == actionLater else {
            let info = response.notification.request.content.userInfo
            if info["open"] as? String == "advisor" { UserDefaults.standard.set("advisor", forKey: "conquer-open-weapon") }
            if let quest = info["quest"] as? String { UserDefaults.standard.set(quest, forKey: "conquer-open-quest") }
            NotificationCenter.default.post(name: linkTapped, object: nil)
            done(); return
        }
        let req = UNNotificationRequest(identifier: "conquer-later-\(UUID().uuidString)", content: content(response.notification.request.content.body),
                                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false))
        UNUserNotificationCenter.current().add(req) { _ in done() }
    }

    // ---------- Fortress mode Live Activity (handoff 35): started from the app, so iOS allows it ----------
    // Fortress and Banish share one card design (handoff 35, 36); one card per weapon.
    static func fortressLiveStart(start: Date, end: Date, kind: String) {
        guard #available(iOS 16.2, *), ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = FortressAttributes.ContentState(start: start, end: end, won: false, kind: kind)
        Task {
            for a in Activity<FortressAttributes>.activities where a.content.state.kind == kind { await a.end(nil, dismissalPolicy: .immediate) }
            // Stale at the end time: the card turns gold ("The Fortress held") by itself, even if the app is closed.
            _ = try? Activity.request(attributes: FortressAttributes(), content: ActivityContent(state: state, staleDate: end), pushType: nil)
        }
    }
    // Ends the card once the Fortress is down: leaving early clears it at once; a full hold shows the gold win for a while.
    static func fortressLiveSettle(kind: String, early: Bool) {
        guard #available(iOS 16.2, *) else { return }
        Task {
            for a in Activity<FortressAttributes>.activities where a.content.state.kind == kind {
                let st = a.content.state
                if early || st.end > Date().addingTimeInterval(5) { await a.end(nil, dismissalPolicy: .immediate); continue }
                let won = FortressAttributes.ContentState(start: st.start, end: st.end, won: true, kind: kind)
                // Banish's morning card shows for 10 minutes after the end time, then goes (handoff 65.1); gone at once if that's past.
                let bye = st.end.addingTimeInterval(10 * 60)
                await a.end(ActivityContent(state: won, staleDate: nil),
                            dismissalPolicy: kind == "banish" ? (bye > Date() ? .after(bye) : .immediate) : .immediate)   // Fortress: gone at once (Matthew 2026-12-04)
            }
        }
    }
    // Banish's island shows "7 AM" overnight and a countdown in the last hour. The card redraws when it's updated,
    // so opening Conquer in that hour nudges it.
    static func banishLastHour() {
        guard #available(iOS 16.2, *) else { return }
        Task {
            for a in Activity<FortressAttributes>.activities where a.content.state.kind == "banish" && a.content.state.end.timeIntervalSinceNow < 3600 {
                await a.update(ActivityContent(state: a.content.state, staleDate: a.content.state.end))
            }
        }
    }
    static func lowerWall(_ d: UserDefaults?) {
        Weapons.unlock("wall")
        DeviceActivityCenter().stopMonitoring([DeviceActivityName("wall")])
        d?.removeObject(forKey: "wall-until")
    }
    static func registerCategory() {
        let open = UNNotificationAction(identifier: actionBreak, title: "Break the seal", options: [.foreground])
        let later = UNNotificationAction(identifier: actionLater, title: "Remind me in an hour", options: [])
        UNUserNotificationCenter.current().setNotificationCategories([UNNotificationCategory(identifier: category, actions: [open, later], intentIdentifiers: [], options: [])])
    }
    static func clearMornings(_ done: @escaping () -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { reqs in
            center.removePendingNotificationRequests(withIdentifiers: reqs.map { $0.identifier }.filter { $0.hasPrefix(morningPrefix) || $0.hasPrefix("conquer-later") })
            done()
        }
    }
    // The wax seal picture (www/seal.png in the app bundle). iOS moves an attachment's file, so each one gets its own copy.
    static func content(_ body: String) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.body = body
        c.sound = .default
        c.categoryIdentifier = category
        if let src = Bundle.main.url(forResource: "seal", withExtension: "png", subdirectory: "public") {
            let dst = FileManager.default.temporaryDirectory.appendingPathComponent("seal-\(UUID().uuidString).png")
            if (try? FileManager.default.copyItem(at: src, to: dst)) != nil,
               let a = try? UNNotificationAttachment(identifier: "seal", url: dst, options: nil) { c.attachments = [a] }
        }
        return c
    }
    // The widgets use Playfair Display too: a copy of the app's bundled font goes into the shared App Group once.
    // The seal picture goes into the shared App Group too, so the midnight check can attach it when it rewrites the morning words.
    static func shareSeal() {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
              let src = Bundle.main.url(forResource: "seal", withExtension: "png", subdirectory: "public") else { return }
        let dst = dir.appendingPathComponent("seal.png")
        if !FileManager.default.fileExists(atPath: dst.path) { try? FileManager.default.copyItem(at: src, to: dst) }
    }
    static func shareFont() {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
              let src = Bundle.main.url(forResource: "PlayfairDisplay-Bold", withExtension: "ttf", subdirectory: "public/fonts") else { return }
        let dst = dir.appendingPathComponent("PlayfairDisplay-Bold.ttf")
        if !FileManager.default.fileExists(atPath: dst.path) { try? FileManager.default.copyItem(at: src, to: dst) }
    }
    // One short, warm chime that follows the silent switch (.ambient).
    static func chime() {
        guard let url = Bundle.main.url(forResource: "chime", withExtension: "wav", subdirectory: "public") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.8
        player?.play()
    }
}

class ConquerNotes: NSObject, NotificationHandlerProtocol {
    func willPresent(notification: UNNotification) -> UNNotificationPresentationOptions { [.banner, .list, .sound] }
    func didReceive(response: UNNotificationResponse) { Conquer.handle(response) {} }
}


// ---------- Weapons against screen time (design handoff sections 18 to 20; the rules are in Shared/Weapons.swift) ----------
extension ScreenTimePlugin {
    // Everything My Armory shows. Counts and times only: Apple never tells the app which apps were picked.
    @objc func weaponStatus(_ call: CAPPluginCall) {
        let d = Weapons.d
        let s = Weapons.selection("sentry-sel")
        let pend = d?.array(forKey: "cease-next")
        let out: [String: Any] = [
            "sentry": ["mode": d?.string(forKey: "sentry-mode") ?? "off", "apps": s?.applicationTokens.count ?? 0, "since": d?.string(forKey: "sentry-since") ?? ""] as [String: Any],
            // Open Sentry passes, soonest first (the same order as the "pass" labels). Only end times, never which app.
            "passes": Weapons.passList().map { ["until": $0.1] },
            "holds": Weapons.holdsByDay(),
            "list": Weapons.listInfo(nil),
            "lists": Dictionary(uniqueKeysWithValues: Weapons.weaponNames.map { ($0, Weapons.listInfo($0)) }),
            "fortress": Weapons.fortressUntil,
            "banish": Weapons.banishUntil, "morning": Weapons.morningMinutes,
            "cease": pend ?? (Weapons.ceaseList() as [Any]), "ceasePending": pend != nil, "ceaseOn": Weapons.ceaseActive, "ceaseEnds": Weapons.ceaseActive ? (Weapons.ceaseEndsAt() ?? 0) : 0,
            "treasury": (d?.object(forKey: "treasury-next") as? Int) ?? Weapons.treasuryMinutes, "treasuryNow": Weapons.treasuryMinutes, "treasuryOut": Weapons.treasuryOut, "treasuryUsed": Weapons.treasuryUsedToday,
            "herald": d?.bool(forKey: "herald-on") == true, "heraldAt": d?.object(forKey: "herald-at") as? Int ?? 720,
        ]
        call.resolve(out)
    }
    // Each app open: apply changes that were waiting for a new day, and tidy up locks whose time has passed.
    @objc func weaponsResume(_ call: CAPPluginCall) {
        Self.work.async {
            Weapons.migrateToList()
            if Weapons.applyCeasePending() { Weapons.startCeasefires() } else { Weapons.ceaseEnsure() }
            if Weapons.applyTreasuryPending() { Weapons.startTreasury() } else { Weapons.treasuryEnsure() }
            if (Weapons.d?.double(forKey: "banish-until") ?? 0) > 0 && Weapons.banishUntil == 0 { Weapons.endBanish() }
            if (Weapons.d?.double(forKey: "wall-until") ?? 0) > 0 && Weapons.fortressUntil == 0 { Conquer.lowerWall(Weapons.d) }
            if (Weapons.d?.double(forKey: "wall-until") ?? 0) == 0 { Conquer.fortressLiveSettle(kind: "fortress", early: false) }
            if Weapons.banishUntil == 0 { Conquer.fortressLiveSettle(kind: "banish", early: false) } else { Conquer.banishLastHour() }
            if Weapons.d?.string(forKey: "treasury-out").map({ $0 != Weapons.dayString() }) == true { Weapons.treasuryNewDay() }
            if Weapons.ceaseActive && Weapons.ceaseEndsAt() == nil { Weapons.d?.removeObject(forKey: "cease-on"); Weapons.unlock("cease") }
            Weapons.applySentry(force: true)   // Conquer is on screen, so no guarded app is: safe to repair
            // Once after the update: old one-per-weekday Ceasefire watchers become one daily watcher per piece.
            if DeviceActivityCenter().activities.contains(where: { $0.rawValue.hasPrefix("cease-") && $0.rawValue.split(separator: "-").count == 4 }) { Weapons.startCeasefires() }
            Weapons.startQuests()   // retries a quest watcher that failed to start
            let day = Weapons.dayString(), d = Weapons.d
            Weapons.scheduleHerald(points: Friends.points(red: d?.integer(forKey: "fmin-red-" + day) ?? 0, orange: d?.integer(forKey: "fmin-orange-" + day) ?? 0))
            call.resolve()
        }
    }
    // The Sentry's one guarded app (free play). Picked only in Apple's list.
    @objc func sentryPick(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            // Apple's list opens with nothing ticked, so one tick changes the app: no need to untick the old one first.
            let picker = WeaponPickerView(selection: FamilyActivitySelection(), title: "Pick one app to guard") { picked in
                self.bridge?.viewController?.dismiss(animated: true)
                guard let picked = picked else { call.resolve(["picked": false]); return }
                if picked.applicationTokens.count != 1 || !picked.categoryTokens.isEmpty { call.resolve(["picked": false, "count": picked.applicationTokens.count + picked.categoryTokens.count]); return }
                if let data = try? JSONEncoder().encode(picked) {
                    Weapons.d?.set(data, forKey: "sentry-sel")
                    if Weapons.targets("") == nil { Weapons.d?.set(data, forKey: "wlist") }   // no targets yet: this app starts the list (handoff 189)
                }
                Weapons.d?.set(Weapons.dayString(), forKey: "sentry-since")
                Weapons.d?.set("one", forKey: "sentry-mode")
                Weapons.applySentry()
                call.resolve(["picked": true])
            }
            let host = UIHostingController(rootView: picker)
            host.overrideUserInterfaceStyle = .dark
            self.bridge?.viewController?.present(host, animated: true)
        }
    }
    // What the weapons lock: anything the player ticks (apps, whole categories, websites; handoff section 28c). Nothing is
    // picked for them: with no list yet, Apple's list opens empty, never filled from the battle choice.
    // weapon: nil or "" = the shared list. The first list ever picked, from anywhere, becomes the shared list; after that a
    // weapon's own edits are kept as "wlist-<weapon>".
    @objc func weaponListPick(_ call: CAPPluginCall) {
        let w = call.getString("weapon") ?? ""
        let key = (w.isEmpty || Weapons.d?.data(forKey: "wlist") == nil || !Weapons.weaponNames.contains(w)) ? "wlist" : "wlist-" + w
        // Handoff 140: the shared list's "Aimed at by" row, drawn in the page (forged art as PNG, label, dimmed or not).
        let aims: [ListAim] = (call.getArray("aims") as? [[String: Any]] ?? []).map { a in
            let img = (a["png"] as? String).flatMap { Data(base64Encoded: $0) }.flatMap { UIImage(data: $0) }
            return ListAim(label: a["label"] as? String ?? "", dim: a["dim"] as? Bool ?? false, image: img)
        }
        DispatchQueue.main.async {
            _ = Self.playfair
            var saved = FamilyActivitySelection()
            if let old = (w.isEmpty ? nil : Weapons.targets(w)) ?? Weapons.targets("") { saved = old }
            let picker = WeaponListPickerView(selection: saved, aims: aims) { picked in
                guard let picked = picked else { self.bridge?.viewController?.dismiss(animated: true); call.resolve(["picked": false]); return }
                if picked.applicationTokens.count > Weapons.listMax { self.bridge?.viewController?.dismiss(animated: true); call.resolve(["picked": false, "reason": "many"]); return }
                if let data = try? JSONEncoder().encode(picked) { Weapons.d?.set(data, forKey: key) }
                let result: [String: Any] = ["picked": true, "apps": picked.applicationTokens.count, "cats": picked.categoryTokens.count, "webs": picked.webDomainTokens.count]
                // A whole group ticked: second step, the apps inside it to leave unlocked (Matthew 2026-11-28).
                let openKey = key.replacingOccurrences(of: "wlist", with: "wlist-open")
                if picked.categoryTokens.isEmpty {
                    Weapons.d?.removeObject(forKey: openKey)
                    self.bridge?.viewController?.dismiss(animated: true)
                    Self.work.async { Weapons.relockActive(); call.resolve(result) }
                    return
                }
                self.bridge?.viewController?.dismiss(animated: true) {
                    self.presentLeaveOpen(openKey) { Self.work.async { Weapons.relockActive(); call.resolve(result) } }
                }
            }
            let host = UIHostingController(rootView: picker)
            host.overrideUserInterfaceStyle = .dark
            self.bridge?.viewController?.present(host, animated: true)
        }
    }
    // Step two of a list with whole groups: Apple's list again, for the apps to keep open. Cancel keeps what was there.
    private static let playfair: Void = {   // so SwiftUI can draw the Playfair heading (the page's copy lives in public/fonts)
        if let url = Bundle.main.url(forResource: "PlayfairDisplay-Bold", withExtension: "ttf", subdirectory: "public/fonts") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
    private func presentLeaveOpen(_ openKey: String, then: @escaping () -> Void) {
        _ = Self.playfair
        var old = FamilyActivitySelection()
        if let data = Weapons.d?.data(forKey: openKey), let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) { old = s }
        let listKey = openKey.replacingOccurrences(of: "wlist-open", with: "wlist")
        let groups = Weapons.d?.data(forKey: listKey).flatMap { try? JSONDecoder().decode(FamilyActivitySelection.self, from: $0) }?.categoryTokens ?? []
        let view = LeaveOpenPickerView(selection: old, groups: GuardOrder.cats(FamilyActivitySelection.with(groups))) { picked in
            self.bridge?.viewController?.dismiss(animated: true)
            // "Skip, lock them all" (nil) or nothing ticked: no exceptions.
            if let picked = picked, !picked.applicationTokens.isEmpty {
                var apps = FamilyActivitySelection(); apps.applicationTokens = picked.applicationTokens   // single apps only
                if let data = try? JSONEncoder().encode(apps) { Weapons.d?.set(data, forKey: openKey) }
            } else { Weapons.d?.removeObject(forKey: openKey) }
            then()
        }
        let host = UIHostingController(rootView: view)
        host.overrideUserInterfaceStyle = .dark
        self.bridge?.viewController?.present(host, animated: true)
    }
    // Edit only the "leave these unlocked" apps of a list (weapon: nil or "" = the shared list).
    @objc func weaponOpenPick(_ call: CAPPluginCall) {
        let w = call.getString("weapon") ?? ""
        guard let key = Weapons.listKey(w) else { call.resolve(["picked": false]); return }
        DispatchQueue.main.async {
            self.presentLeaveOpen(key.replacingOccurrences(of: "wlist", with: "wlist-open")) { Self.work.async { Weapons.relockActive(); call.resolve(["picked": true]) } }
        }
    }
    // TestFlight "Sentry check": what the phone is really guarding right now, and the end of today's log.
    // "Close my passes now": every open pass ends and the Sentry stands guard again at once.
    @objc func sentryClosePasses(_ call: CAPPluginCall) {
        Weapons.closePasses()
        call.resolve()
    }
    @objc func sentryCheck(_ call: CAPPluginCall) {
        Self.work.async {
            let d = Weapons.d, t = Weapons.sentryTarget(), st = ManagedSettingsStore(named: ManagedSettingsStore.Name("sentry"))
            let cats = st.shield.applicationCategories != nil ? "on" : "none"
            let passes = Weapons.passes().mapValues { Int(($0 - Weapons.now()) / 60) }
            call.resolve([
                "mode": d?.string(forKey: "sentry-mode") ?? "off",
                "listKey": Weapons.listKey("sentry") ?? "none",
                "target": ["apps": t?.applicationTokens.count ?? 0, "cats": t?.categoryTokens.count ?? 0, "webs": t?.webDomainTokens.count ?? 0],
                "shield": ["apps": st.shield.applications?.count ?? 0, "cats": cats, "webs": st.shield.webDomains?.count ?? 0],
                "passes": Array(passes.values),
                "watching": DeviceActivityCenter().activities.map { $0.rawValue },
                "log": Array((d?.stringArray(forKey: "log-" + Weapons.dayString()) ?? []).suffix(60))
            ])
        }
    }
    // A weapon goes back to following the shared list.
    @objc func weaponListReset(_ call: CAPPluginCall) {
        let w = call.getString("weapon") ?? ""
        guard Weapons.weaponNames.contains(w) else { call.resolve(); return }
        Weapons.d?.removeObject(forKey: "wlist-" + w); Weapons.d?.removeObject(forKey: "wlist-open-" + w)
        Self.work.async { Weapons.relockActive(); call.resolve() }
    }
    // Playtest P1: the Sentry never asks for notifications itself. Only the app's own "Notify me" screen (handoff 50)
    // spends Apple's one-time ask; if notifications are off, the Sentry ready banner simply doesn't show.
    // mode: "off", "one" (the picked app) or "all" (every app on the weapons list; Dynasty).
    @objc func sentrySet(_ call: CAPPluginCall) {
        let mode = call.getString("mode") ?? "off"
        Weapons.d?.set(["one", "all"].contains(mode) ? mode : "off", forKey: "sentry-mode")
        Weapons.applySentry()
        call.resolve()
    }
    // TestFlight timing sliders (Matthew 2026-12-06): when the "awaits your orders" banner comes and when Enter unlocks,
    // in seconds after "Wait 5 seconds". Pass nothing to read the current values.
    @objc func sentryTiming(_ call: CAPPluginCall) {
        if let r = call.getDouble("ready") { Weapons.d?.set(min(8, max(2, r)), forKey: "sentry-ready-delay") }
        if let e = call.getDouble("enter") { Weapons.d?.set(min(8, max(2, e)), forKey: "sentry-enter-delay") }
        call.resolve(["ready": Weapons.readyDelay, "enter": Weapons.enterDelay])
    }
    @objc func banishStart(_ call: CAPPluginCall) {
        let until = Weapons.banish()
        if until == 0 { call.reject("No Red apps picked"); return }
        if let b64 = call.getString("art"), let data = Data(base64Encoded: b64),
           let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            try? data.write(to: dir.appendingPathComponent("banish-art.png"), options: .atomic)
        }
        // The open gate for the morning card (handoff 65), same size as the closed one.
        if let b64 = call.getString("artOpen"), let data = Data(base64Encoded: b64),
           let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) {
            try? data.write(to: dir.appendingPathComponent("banish-open-art.png"), options: .atomic)
        }
        Conquer.fortressLiveStart(start: Date(), end: Date(timeIntervalSince1970: until), kind: "banish")
        call.resolve(["until": until])
    }
    @objc func banishMorning(_ call: CAPPluginCall) {
        Weapons.d?.set(max(240, min(720, call.getInt("minutes") ?? 420)), forKey: "banish-morning")
        call.resolve()
    }
    // A new ceasefire list. Before any ceasefire has been set it applies now; after that, from tomorrow.
    // Early exits (handoff 43), each after the 10-second wait in the app (handoff 117.1). None of them changes soldiers.
    @objc func banishStop(_ call: CAPPluginCall) {
        Weapons.log("banish called back early")
        Weapons.endBanish()
        Conquer.fortressLiveSettle(kind: "banish", early: true)
        call.resolve()
    }
    @objc func ceaseEndNow(_ call: CAPPluginCall) { Weapons.ceaseEndNow(); call.resolve() }
    @objc func treasuryOpen(_ call: CAPPluginCall) { Weapons.treasuryOpen(); call.resolve() }
    @objc func pendingLink(_ call: CAPPluginCall) {
        let w = UserDefaults.standard.string(forKey: "conquer-open-weapon") ?? ""
        UserDefaults.standard.removeObject(forKey: "conquer-open-weapon")
        let j = UserDefaults.standard.string(forKey: "conquer-open-join") ?? ""
        UserDefaults.standard.removeObject(forKey: "conquer-open-join")
        let p = UserDefaults.standard.string(forKey: "conquer-open-page") ?? ""
        UserDefaults.standard.removeObject(forKey: "conquer-open-page")
        let q = UserDefaults.standard.string(forKey: "conquer-open-quest") ?? ""
        UserDefaults.standard.removeObject(forKey: "conquer-open-quest")
        call.resolve(["weapon": w, "join": j, "page": p, "quest": q])
    }

    // Handoff 154. Does the clipboard probably hold a web link? Only asks iOS for a yes or no: nothing is read, so no alert.
    @objc func clipLink(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            UIPasteboard.general.detectPatterns(for: [.probableWebURL]) { result in
                var link = false
                if case .success(let found) = result { link = found.contains(.probableWebURL) }
                call.resolve(["link": link])
            }
        }
    }
    // Lays Apple's Paste button over the page at x, y, w, h (page points). Resolves with the invite's code after a paste
    // ("" when it isn't our invite), or hidden when the button goes away. The pasted text itself never leaves this file.
    @objc func pasteShow(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            guard let web = self.bridge?.webView else { call.resolve(["hidden": true]); return }
            self.pasteCall?.resolve(["hidden": true])
            self.pasteCall = call
            self.pasteView?.removeFromSuperview()
            let v = InvitePasteView(frame: CGRect(x: call.getDouble("x") ?? 0, y: call.getDouble("y") ?? 0,
                                                  width: call.getDouble("w") ?? 0, height: call.getDouble("h") ?? 0))
            v.onPaste = { [weak self] code in
                self?.pasteCall?.resolve(["code": code])
                self?.pasteCall = nil
            }
            web.addSubview(v)
            self.pasteView = v
        }
    }
    @objc func pasteHide(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.pasteView?.removeFromSuperview()
            self.pasteView = nil
            self.pasteCall?.resolve(["hidden": true])
            self.pasteCall = nil
            call.resolve()
        }
    }
    @objc func ceaseSet(_ call: CAPPluginCall) {
        let list = (call.getArray("list", JSObject.self) ?? []).prefix(6).map { w -> [String: Any] in
            // days: "all", "weekdays", or a list of weekdays 1 (Sunday) to 7 (handoff 42).
            let days: Any
            if let arr = w["days"] as? [Any] {
                days = Array(Set(arr.compactMap { ($0 as? NSNumber)?.intValue }.filter { (1...7).contains($0) })).sorted()
            } else { days = (w["days"] as? String) == "weekdays" ? "weekdays" : "all" }
            return ["name": (w["name"] as? String) ?? "", "start": (w["start"] as? Int) ?? 0, "end": (w["end"] as? Int) ?? 0,
                    "days": days, "on": (w["on"] as? Bool) == true]
        }
        let d = Weapons.d
        // Applies now, unless a ceasefire is holding right now: then from tomorrow (handoff 42.3).
        let first = d?.object(forKey: "cease-list") == nil || !Weapons.ceaseActive
        if first { d?.removeObject(forKey: "cease-next"); d?.removeObject(forKey: "cease-next-day") }
        Self.work.async {
            if first { d?.set(Array(list), forKey: "cease-list"); Weapons.startCeasefires() }
            else { d?.set(Array(list), forKey: "cease-next"); d?.set(Weapons.dayString(), forKey: "cease-next-day") }
            call.resolve(["tomorrow": !first])
        }
    }
    // Allowance in minutes (30, 60 or 120; 0 = off). Turning it on starts now; a change, or turning it off, starts tomorrow.
    // Until 2026-12-25 only the very first allowance started now, so turning it on again showed "Starts tomorrow".
    @objc func treasurySet(_ call: CAPPluginCall) {
        let m = [0, 30, 60, 120].contains(call.getInt("minutes") ?? 0) ? (call.getInt("minutes") ?? 0) : 60
        let d = Weapons.d
        Self.work.async {
            let now = Weapons.treasuryMinutes, later = now > 0 && m != now
            if later { d?.set(m, forKey: "treasury-next"); d?.set(Weapons.dayString(), forKey: "treasury-next-day") }
            else {
                d?.removeObject(forKey: "treasury-next"); d?.removeObject(forKey: "treasury-next-day")   // a change that was waiting
                if m != now { d?.set(m, forKey: "treasury-min"); Weapons.startTreasury() }
            }
            call.resolve(["tomorrow": later])
        }
    }
    // "Side quest won" banner from the background judge. Uses notifications only if already allowed.
    @objc func questBanner(_ call: CAPPluginCall) { Weapons.d?.set(call.getBool("on") ?? false, forKey: "quest-banner"); call.resolve(["on": call.getBool("on") ?? false]) }
    // Handoff 58.3: the Royal Advisor's report, every Monday at the player's results-alert hour (8 AM unless changed;
    // Dynasty, opt-in). A repeating local notification only; a tap opens the report.
    @objc func advisorPush(_ call: CAPPluginCall) {
        let id = "conquer-advisor-monday", center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard call.getBool("on") ?? false else { call.resolve(["on": false]); return }
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { call.resolve(["on": false]); return }
            let c = UNMutableNotificationContent()
            c.body = "Dispatch from your Royal Advisor: the week\u{2019}s battles, and where the enemy struck hardest."   // handoff 96: neutral, quiet
            c.userInfo = ["open": "advisor"]
            var when = DateComponents(); when.weekday = 2; when.hour = max(0, min(23, call.getInt("hour") ?? 8)); when.minute = 1   // a minute after the results alert
            center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))) { err in
                call.resolve(["on": err == nil])
            }
        }
    }
    @objc func heraldSet(_ call: CAPPluginCall) {
        let d = Weapons.d
        d?.set(call.getBool("on") ?? false, forKey: "herald-on")
        if let at = call.getInt("at") { d?.set(max(600, min(960, at)), forKey: "herald-at") }
        let go = {
            let day = Weapons.dayString()
            Weapons.scheduleHerald(points: Friends.points(red: d?.integer(forKey: "fmin-red-" + day) ?? 0, orange: d?.integer(forKey: "fmin-orange-" + day) ?? 0))
            call.resolve(["on": d?.bool(forKey: "herald-on") == true])
        }
        if d?.bool(forKey: "herald-on") == true {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in if !ok { d?.set(false, forKey: "herald-on") }; go() }
        } else { go() }
    }
    // Shows which apps a weapon guards. The page leaves empty boxes marked data-guard="sentry:0" or "red:3", and sends their
    // positions here. Apple's Label(token) draws each app's icon and name on top of the box. The app itself never learns the names.
    @objc func guardLabels(_ call: CAPPluginCall) {
        let items = call.getArray("items", JSObject.self) ?? []
        let color = UIColor(hex: call.getString("color") ?? "") ?? .white
        DispatchQueue.main.async {
            guard let web = self.bridge?.webView, let parent = web.superview else { call.resolve(); return }
            let layer = GuardLayer.shared
            if layer.superview !== parent { layer.removeFromSuperview(); parent.insertSubview(layer, aboveSubview: web) }
            layer.frame = web.frame
            layer.show(items.compactMap { o -> GuardSpot? in
                guard let key = o["key"] as? String, let i = (o["i"] as? Int) ?? (o["i"] as? Double).map({ Int($0) }) else { return nil }
                let n = { (k: String) -> CGFloat in CGFloat((o[k] as? Double) ?? Double((o[k] as? Int) ?? 0)) }
                return GuardSpot(key: key, i: i, part: (o["part"] as? String) ?? "both", size: n("size") > 0 ? n("size") : 15,
                                 rect: CGRect(x: n("x"), y: n("y"), width: n("w"), height: n("h")))
            }, color: Color(color))
            call.resolve()
        }
    }
    // Red and Orange minutes by hour for the last `days` days, and when Red minutes last grew. Read by Royal Advisor and Missions.
    @objc func redHours(_ call: CAPPluginCall) {
        let d = Weapons.d, n = max(1, min(40, call.getInt("days") ?? 14))
        if Weapons.settleGap(after: 60) { Self.work.async { Weapons.startQuests() } }   // the medal lands while Conquer is open too; then tomorrow's window is set
        var out: [String: Any] = [:]
        for i in 0..<n {
            guard let date = Calendar.current.date(byAdding: .day, value: -i, to: Date()) else { continue }
            let day = Weapons.dayString(date)
            out[day] = ["red": d?.integer(forKey: "fmin-red-" + day) ?? 0, "orange": d?.integer(forKey: "fmin-orange-" + day) ?? 0, "full": d?.bool(forKey: "rfull-" + day) ?? false,
                        "quests": ["early10", "keep800", "gap2"].reduce(into: [String: String]()) { q, id in if let v = d?.string(forKey: Weapons.questKey(id, day)) { q[id] = v } },
                        "hours": d?.dictionary(forKey: "fhour-red-" + day) ?? [:],
                        "ohours": d?.dictionary(forKey: "fhour-orange-" + day) ?? [:],   // handoff 93.2: Advisor counts Orange too
                        "caps": ["red": d?.stringArray(forKey: "fhour-cap-red-" + day) ?? [], "orange": d?.stringArray(forKey: "fhour-cap-orange-" + day) ?? []]] as [String: Any]
        }
        // Proof for Missions: is the Red counter running now, and since when (seconds; 0 = unknown).
        let on = DeviceActivityCenter().activities.contains(DeviceActivityName("tier-red"))
        var past = false; if #available(iOS 17.4, *) { past = true }   // a restarted counter recounts the day's earlier use
        call.resolve(["days": out, "redLast": d?.double(forKey: "fred-last") ?? 0, "redOn": on, "pastCounts": past, "questFail": d?.bool(forKey: "quest-watch-failed") ?? false, "gapEnd": d?.double(forKey: "q-gap-end") ?? 0, "redSince": on ? (d?.double(forKey: "tier-since-red") ?? 0) : 0,
                      "readAt": Date().timeIntervalSince1970])
    }
}

// One guarded item, drawn by Apple.
private enum GuardItem: Equatable {
    case app(ApplicationToken), cat(ActivityCategoryToken), web(WebDomainToken)
}
private struct GuardSpot { let key: String; let i: Int; let part: String; let size: CGFloat; let rect: CGRect }
// part: "icon" (the app's icon, filling the box), "title" (its name) or "both".
private struct GuardLabelView: View {
    let item: GuardItem
    let part: String
    let color: Color
    let size: CGFloat
    var body: some View {
        let label = Group {
            switch item {
            case .app(let t): Label(t)
            case .cat(let t): Label(t)
            case .web(let t): Label(t)
            }
        }
        switch part {
        case "icon":
            // Handoff 141 (Matthew 2026-12-15): Apple draws each kind at its own size and ignores a bigger font (build 133:
            // in a 40 pt box at font 25, app ~20 pt, website ~29 pt). So draw at the page's size and scale the drawing itself
            // per kind until every icon fills ~90% of its box. size = 0.62 x box. Categories draw bigger than apps.
            let k: CGFloat = { switch item { case .web: return 1.24; case .cat: return 1.26; default: return 1.8 } }()   // cats: 1.8 drew ~50 pt (build 134)
            label.labelStyle(.iconOnly).font(.system(size: size)).imageScale(.large)
                .scaleEffect(k, anchor: .center)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        case "title":
            label.labelStyle(.titleOnly).font(.system(size: size, weight: .semibold)).foregroundColor(color).lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        default:
            label.labelStyle(.titleAndIcon).font(.system(size: size, weight: .semibold)).foregroundColor(color).lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}
// A see-through layer over the web page that holds the labels. Touches pass through to the page.
private final class GuardLayer: UIView {
    static let shared: GuardLayer = { let v = GuardLayer(); v.isUserInteractionEnabled = false; v.clipsToBounds = true; v.backgroundColor = .clear; return v }()
    private var hosts: [String: UIHostingController<GuardLabelView>] = [:]
    private var cacheData: [String: Data] = [:]
    private var cacheItems: [String: [GuardItem]] = [:]

    // The items behind a key, in a fixed order so "red:3" always means the same app.
    private func list(_ key: String) -> [GuardItem] {
        // "sentry" = the free Sentry's app, "list" = the shared list, "list-<weapon>" = what that weapon locks.
        var dkey = "wlist"
        // "pass" = the open Sentry passes, soonest first. They change every few minutes, so they're never cached.
        if key == "pass" {
            return Weapons.passList().compactMap { k, _ in Weapons.appToken(k).map { GuardItem.app($0) } ?? Weapons.catToken(k).map { GuardItem.cat($0) } }
        }
        if key == "sentry" { dkey = "sentry-sel" }
        else if key == "open" || key.hasPrefix("open-") { dkey = (Weapons.listKey(key == "open" ? "" : String(key.dropFirst(5))) ?? "wlist").replacingOccurrences(of: "wlist", with: "wlist-open") }
        else if key.hasPrefix("list-"), Weapons.d?.data(forKey: "w" + key) != nil { dkey = "w" + key }
        guard let data = Weapons.d?.data(forKey: dkey) else { return [] }
        if cacheData[key] == data, let l = cacheItems[key] { return l }
        guard let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else { return [] }
        var l: [GuardItem] = GuardOrder.apps(s).map { GuardItem.app($0) }
        l.append(contentsOf: GuardOrder.cats(s).map { GuardItem.cat($0) })
        l.append(contentsOf: GuardOrder.webs(s).map { GuardItem.web($0) })
        cacheData[key] = data; cacheItems[key] = l
        return l
    }
    func show(_ items: [GuardSpot], color: Color) {
        var keep = Set<String>()
        for g in items {
            let l = list(g.key), i = g.i, rect = g.rect, size = g.size
            guard i >= 0, i < l.count, rect.width > 0, rect.height > 0 else { continue }
            let id = g.key + ":" + String(i) + ":" + g.part
            keep.insert(id)
            if let h = hosts[id] {
                // Leave an unchanged label alone: re-setting it makes Apple redraw the name, which flickers.
                if h.rootView.item != l[i] || h.rootView.size != size || h.rootView.color != color || h.rootView.part != g.part {
                    h.rootView = GuardLabelView(item: l[i], part: g.part, color: color, size: size)
                }
                if h.view.frame != rect { h.view.frame = rect }
            } else {
                let h = UIHostingController(rootView: GuardLabelView(item: l[i], part: g.part, color: color, size: size))
                h.view.backgroundColor = .clear
                h.view.isUserInteractionEnabled = false
                h.view.frame = rect
                addSubview(h.view)
                hosts[id] = h
            }
        }
        for (id, h) in hosts where !keep.contains(id) { h.view.removeFromSuperview(); hosts[id] = nil }
    }
}
// A fixed order for picked items, so "list:3" always means the same app: apps, then categories, then websites.
private enum GuardOrder {
    static func key<T: Encodable>(_ t: T) -> String { (try? JSONEncoder().encode(t))?.base64EncodedString() ?? "" }
    static func apps(_ s: FamilyActivitySelection) -> [ApplicationToken] {
        let pairs: [(String, ApplicationToken)] = s.applicationTokens.map { (key($0), $0) }
        return pairs.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
    static func cats(_ s: FamilyActivitySelection) -> [ActivityCategoryToken] {
        let pairs: [(String, ActivityCategoryToken)] = s.categoryTokens.map { (key($0), $0) }
        return pairs.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
    static func webs(_ s: FamilyActivitySelection) -> [WebDomainToken] {
        let pairs: [(String, WebDomainToken)] = s.webDomainTokens.map { (key($0), $0) }
        return pairs.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
}
private struct AnyEnc: Encodable {
    let e: Encodable
    init(_ e: Encodable) { self.e = e }
    func encode(to encoder: Encoder) throws { try e.encode(to: encoder) }
}
private extension UIColor {
    convenience init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("rgb") {
            let n = h.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted).compactMap { Double($0) }
            guard n.count >= 3 else { return nil }
            self.init(red: n[0] / 255, green: n[1] / 255, blue: n[2] / 255, alpha: n.count > 3 ? n[3] : 1); return
        }
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let v = Int(h, radix: 16) else { return nil }
        self.init(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
}

// Apple's list for the weapons, with a tip pinned above it (handoff section 28c). Anything can be ticked. The one limit is
// Apple's: a lock holds up to 50 single apps.
private struct ListAim: Identifiable {
    let id = UUID()
    let label: String
    let dim: Bool
    let image: UIImage?
}
// Handoff 140 (Matthew 2026-12-15): "Your targets", Playfair heading, gold chips for what's picked (none at 0), a tip,
// the weapons that aim at this list, gold Done, and Apple's list right under the card.
private struct WeaponListPickerView: View {
    @State var selection: FamilyActivitySelection
    let aims: [ListAim]
    let done: (FamilyActivitySelection?) -> Void
    private static let gold = Color(red: 0xc9/255, green: 0xa5/255, blue: 0x4a/255)
    private static let goldInk = Color(red: 0xec/255, green: 0xd2/255, blue: 0x83/255)
    private static let faint = Color(red: 0x9a/255, green: 0x93/255, blue: 0x7f/255)
    private var apps: Int { selection.applicationTokens.count }
    private var cats: Int { selection.categoryTokens.count }
    private var webs: Int { selection.webDomainTokens.count }
    private var ok: Bool { apps <= Weapons.listMax }
    private func chip(_ t: String) -> some View {
        Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Self.goldInk)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Self.gold.opacity(0.08)).clipShape(Capsule())
            .overlay(Capsule().stroke(Self.gold.opacity(0.6), lineWidth: 1))
    }
    var body: some View {
        NavigationView {
            VStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pick what pulls you in").font(.custom("PlayfairDisplay-Bold", size: 24)).foregroundColor(ConquerStyle.ink)
                    Text("Apps, whole categories or websites. Your weapons lock what you choose here.")
                        .font(.system(size: 14.5)).foregroundColor(ConquerStyle.dim).fixedSize(horizontal: false, vertical: true)
                    if apps + cats + webs > 0 {
                        HStack(spacing: 8) {
                            if apps > 0 { chip(apps == 1 ? "1 app" : "\(apps) apps") }
                            if cats > 0 { chip(cats == 1 ? "1 category" : "\(cats) categories") }
                            if webs > 0 { chip(webs == 1 ? "1 website" : "\(webs) websites") }
                        }.padding(.top, 2)
                    }
                    if apps > Weapons.listMax {
                        Text("Up to \(Weapons.listMax) apps. Untick a few.").font(.system(size: 14, weight: .semibold)).foregroundColor(ConquerStyle.red)
                    }
                    (Text("Tip: ").font(.system(size: 13.5, weight: .semibold)).foregroundColor(Self.gold)
                     + Text("tick a whole category like Social to catch new apps too.").font(.system(size: 13.5)).foregroundColor(Self.faint))
                        .fixedSize(horizontal: false, vertical: true).padding(.top, 2)
                    if !aims.isEmpty {
                        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1).padding(.top, 4)
                        Text("AIMED AT BY").font(.system(size: 11, weight: .semibold)).kerning(2).foregroundColor(Self.faint)
                        HStack(spacing: 4) {
                            ForEach(aims) { a in
                                VStack(spacing: 4) {
                                    if let img = a.image { Image(uiImage: img).resizable().scaledToFit().frame(width: 34, height: 37) }
                                    else { Color.clear.frame(width: 34, height: 37) }
                                    Text(a.label).font(.system(size: 10.5)).lineLimit(1).minimumScaleFactor(0.8)
                                        .foregroundColor(a.dim ? Self.faint : ConquerStyle.dim)
                                }
                                .frame(maxWidth: .infinity).opacity(a.dim ? 0.45 : 1)
                            }
                        }
                    }
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(ConquerStyle.card).clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.07), lineWidth: 1))
                .zIndex(1)   // drawn over Apple's list, so its empty top band slides under the card
                FamilyActivityPicker(selection: $selection)
                    .padding(.top, -28)   // Apple's list brings ~35 pt of empty top inset; its first row lands ~8 pt under the card
            }
            .padding(.horizontal, 12).padding(.top, 8)
            .background(ConquerStyle.bg.ignoresSafeArea())
            .navigationTitle("Your targets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { done(nil) } }
                ToolbarItem(placement: .confirmationAction) {
                    // 140.1: one gold capsule drawn by the system (our own pill nested inside iOS 26's toolbar glass).
                    Button { done(selection) } label: {
                        Text("Done").font(.system(size: 17, weight: .semibold)).foregroundColor(Color(red: 0x14/255, green: 0x12/255, blue: 0x10/255))
                    }.buttonStyle(.borderedProminent).tint(Self.gold).disabled(!ok)
                }
            }
        }
    }
}

// Step two when a list ticks whole groups (handoff 28f): the apps inside them to keep open (Messages, WhatsApp...).
private struct LeaveOpenPickerView: View {
    @State var selection: FamilyActivitySelection
    let groups: [ActivityCategoryToken]
    let done: (FamilyActivitySelection?) -> Void
    private static let gold = Color(red: 0xc9/255, green: 0xa5/255, blue: 0x4a/255)
    private static let goldInk = Color(red: 0xec/255, green: 0xd2/255, blue: 0x83/255)
    private static let faint = Color(red: 0x9a/255, green: 0x93/255, blue: 0x7f/255)
    private var one: Bool { groups.count == 1 }
    private var kept: Int { selection.applicationTokens.count }
    // Handoff 142 (Matthew 2026-12-16): "Keep these open", one card (groups, gold how-to line, tip, kept count), Apple's
    // list right under it, gold Done. A group's name only exists as Apple's label, so "Social" in the lines is that label.
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("STEP 2 OF 2").font(.system(size: 13, weight: .semibold)).kerning(1.5).foregroundColor(Self.gold)
            Text("Keep these open").font(.custom("PlayfairDisplay-Bold", size: 29)).foregroundColor(ConquerStyle.ink)
            Text(one ? "You picked a whole group. Tick any apps inside it that should stay open."
                     : "You picked whole groups. Tick any apps inside them that should stay open.")
                .font(.system(size: 15)).foregroundColor(ConquerStyle.dim).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                // The picked groups as full-width rows (icon + name), each a fixed height so Apple's labels get the width.
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(groups.enumerated()), id: \.offset) { i, g in
                        Label(g).labelStyle(.titleAndIcon).font(.system(size: 16, weight: .semibold)).foregroundColor(ConquerStyle.ink)
                            .frame(maxWidth: .infinity, minHeight: 38, maxHeight: 38, alignment: .leading)
                            .overlay(alignment: .top) { if i > 0 { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1) } }
                    }
                }
                Group {
                    if one, let g = groups.first {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text("Open")
                                Label(g).labelStyle(.titleOnly).lineLimit(1).fixedSize()
                                Text("below,")
                            }
                            Text("then tick the apps to keep open.")
                        }
                    } else {
                        Text("Open each group below, then tick the apps to keep open.").fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.system(size: 15, weight: .semibold)).foregroundColor(Self.goldInk)
                (Text("Tip: ").font(.system(size: 13.5, weight: .semibold)).foregroundColor(Self.gold)
                 + Text("Messages, WhatsApp, Phone and Maps are good ones to keep open.").font(.system(size: 13.5)).foregroundColor(Self.faint))
                    .fixedSize(horizontal: false, vertical: true)
                if kept > 0 {
                    Text(kept == 1 ? "1 app kept open" : "\(kept) apps kept open")
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(Self.goldInk)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Self.gold.opacity(0.08)).clipShape(Capsule())
                        .overlay(Capsule().stroke(Self.gold.opacity(0.6), lineWidth: 1))
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(ConquerStyle.card).clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.07), lineWidth: 1))
            .fixedSize(horizontal: false, vertical: true)
            .zIndex(1)   // drawn over Apple's list, so its empty top band slides under the card
            // Apple's picker gets all the height that's left, so its search bar and rows aren't squeezed.
            FamilyActivityPicker(selection: $selection)
                .padding(.top, -28)   // same pull-up as the targets picker (handoff 140)
                .frame(maxWidth: .infinity, maxHeight: .infinity).layoutPriority(1)
            Button { done(selection) } label: {
                Text("Done").font(.system(size: 17, weight: .semibold)).foregroundColor(Color(red: 0x14/255, green: 0x12/255, blue: 0x10/255))
                    .frame(maxWidth: .infinity).padding(.vertical, 15).background(Self.gold).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Button { done(nil) } label: {
                Group {
                    if one, let g = groups.first {
                        HStack(spacing: 4) { Text("Skip, lock all of"); Label(g).labelStyle(.titleOnly).lineLimit(1).fixedSize() }
                    } else {
                        Text("Skip, lock them all")
                    }
                }
                .font(.system(size: 15, weight: .semibold)).foregroundColor(ConquerStyle.dim).frame(maxWidth: .infinity)
            }.padding(.bottom, 6)
        }
        .padding(.horizontal, 16).padding(.top, 18)
        .background(ConquerStyle.bg.ignoresSafeArea())
        .interactiveDismissDisabled()
    }
}
private extension FamilyActivitySelection {
    static func with(_ cats: Set<ActivityCategoryToken>) -> FamilyActivitySelection { var s = FamilyActivitySelection(); s.categoryTokens = cats; return s }
}

private struct WeaponPickerView: View {
    @State var selection: FamilyActivitySelection
    let title: String
    let done: (FamilyActivitySelection?) -> Void
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Text("Keep Phone, Maps and Messages off this list.").font(.footnote).foregroundColor(.secondary).padding(.vertical, 8)
                FamilyActivityPicker(selection: $selection)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { done(nil) } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { done(selection) } }
            }
        }
    }
}

final class ComposeDelegate: NSObject, MFMessageComposeViewControllerDelegate {
    static var current: ComposeDelegate?   // kept alive while Messages is open
    let done: (MessageComposeResult) -> Void
    init(_ done: @escaping (MessageComposeResult) -> Void) { self.done = done }
    func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        controller.dismiss(animated: true) { self.done(result) }
    }
}

// ---------- Dynasty: Apple subscriptions (StoreKit 2). Whether someone has Dynasty stays on this phone. ----------
// No free trial or introductory offer (Matthew: nobody pays because they forgot to cancel). Apple's own sheet confirms every purchase.
enum Dynasty {
    static let ids = ["month": "io.github.gamesbyvidal.lifetime.dynasty.month", "year": "io.github.gamesbyvidal.lifetime.dynasty.yearly"]
    static var updates: Task<Void, Never>?
    // What Apple sells, kept from the last time the prices were read, so the button goes straight to Apple's sheet.
    @MainActor static var products: [String: Product] = [:]
    @MainActor static func keep(_ list: [Product]) { for p in list { products[p.id] = p } }
    @MainActor static func product(_ id: String) async throws -> Product? {
        if let p = products[id] { return p }
        keep(try await Product.products(for: [id]))
        return products[id]
    }
    // Renewals, refunds and purchases made elsewhere (Ask to Buy, another device) arrive here; finish them so Apple stops resending.
    static func listen() {
        guard updates == nil else { return }
        updates = Task.detached {
            for await result in StoreKit.Transaction.updates { if case .verified(let t) = result { await t.finish() } }
        }
    }
    static func plan(_ id: String) -> String { ids.first { $0.value == id }?.key ?? "month" }
    // What the player has now: plan, end of the period (ms), the first purchase day, and in "sub" whether it renews ("renews" is
    // left out if Apple doesn't say).
    static func status() async -> [String: Any] {
        var sub: StoreKit.Transaction?
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let t) = result, ids.values.contains(t.productID), t.revocationDate == nil,
                  let e = t.expirationDate, e > Date() else { continue }
            if sub == nil || e > (sub!.expirationDate ?? .distantPast) { sub = t }
        }
        guard let t = sub else { return ["active": false] }
        return ["active": true, "plan": plan(t.productID), "expires": (t.expirationDate?.timeIntervalSince1970 ?? 0) * 1000,
                "since": t.originalPurchaseDate.timeIntervalSince1970 * 1000, "sub": await renewal(t)]
    }
    static func renewal(_ t: StoreKit.Transaction) async -> [String: Any] {
        guard let group = t.subscriptionGroupID, let all = try? await Product.SubscriptionInfo.status(for: group) else { return [:] }
        for s in all {
            if case .verified(let info) = s.renewalInfo, info.originalTransactionID == t.originalID { return ["renews": info.willAutoRenew] }
        }
        return [:]
    }
}

extension ScreenTimePlugin {
    @objc func dynastyStatus(_ call: CAPPluginCall) {
        Task { call.resolve(await Dynasty.status()) }
    }
    // Apple's own prices for the Dynasty page: {plans: {year: {price, value, month}, month: {...}}}. "month" is a
    // twelfth of the price, written the way Apple writes it. A product Apple doesn't sell (yet) is left out.
    @objc func dynastyPlans(_ call: CAPPluginCall) {
        Task {
            do {
                var out: [String: Any] = [:]
                let list = try await Product.products(for: Array(Dynasty.ids.values))
                await Dynasty.keep(list)
                for p in list {
                    out[Dynasty.plan(p.id)] = ["price": p.displayPrice, "value": NSDecimalNumber(decimal: p.price).doubleValue,
                                               "month": (p.price / 12).formatted(p.priceFormatStyle)]
                }
                call.resolve(["plans": out])
            } catch { call.reject(error.localizedDescription) }
        }
    }
    // Apple's Manage Subscriptions screen over Conquer; answers when the player closes it.
    @objc func dynastyManage(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let scene = self.bridge?.viewController?.view.window?.windowScene else { call.reject("No window"); return }
            do { try await AppStore.showManageSubscriptions(in: scene); call.resolve() } catch { call.reject(error.localizedDescription) }
        }
    }
    // plan: "month" | "year". Resolves {bought: true, ...status} after Apple confirms, {bought: false} if cancelled or pending.
    @objc func dynastyBuy(_ call: CAPPluginCall) {
        guard let id = Dynasty.ids[call.getString("plan") ?? ""] else { call.reject("Unknown plan"); return }
        Task {
            do {
                guard let product = try await Dynasty.product(id) else { call.reject("Dynasty isn't available from Apple right now."); return }
                switch try await product.purchase() {
                case .success(let result):
                    guard case .verified(let t) = result else { call.reject("Apple couldn't confirm the purchase."); return }
                    await t.finish()
                    var out = await Dynasty.status(); out["bought"] = true; call.resolve(out)
                case .pending: call.resolve(["bought": false, "pending": true])
                case .userCancelled: call.resolve(["bought": false])
                @unknown default: call.resolve(["bought": false])
                }
            } catch { call.reject(error.localizedDescription) }
        }
    }
    // Age check (Lawyer, 2026-12-07: Texas SB 2420 and the state laws after it). Apple's Declared Age Range, only where
    // Apple says the law needs it (isEligibleForAgeFeatures). The answer stays on this phone: never sent, never logged.
    // status: "not-required" | "unavailable" | "declined" | "adult" | "minor"; by: "self" | "guardian" | "confirmed".
    @objc func ageCheck(_ call: CAPPluginCall) {
        #if canImport(DeclaredAgeRange)
        if #available(iOS 26.2, *) {
            Task { @MainActor in
                do {
                    guard try await AgeRangeService.shared.isEligibleForAgeFeatures else { call.resolve(["status": "not-required"]); return }
                    guard let vc = self.bridge?.viewController else { call.resolve(["status": "unavailable"]); return }
                    switch try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: vc) {
                    case .declinedSharing: call.resolve(["status": "declined"])
                    case .sharing(let r):
                        let decl: AgeRangeService.AgeRangeDeclaration? = r.ageRangeDeclaration
                        var by = "confirmed"
                        switch decl {
                        case .guardianDeclared?: by = "guardian"
                        case .selfDeclared?, nil: by = "self"
                        default: break
                        }
                        let minor = r.lowerBound == nil || (r.upperBound.map { $0 < 18 } ?? false)
                        call.resolve(["status": minor ? "minor" : "adult", "by": by])
                    @unknown default: call.resolve(["status": "unavailable"])
                    }
                } catch { call.resolve(["status": "unavailable"]) }
            }
            return
        }
        #endif
        call.resolve(["status": "unavailable"])
    }
    @objc func dynastyRestore(_ call: CAPPluginCall) {
        Task {
            try? await AppStore.sync()
            call.resolve(await Dynasty.status())
        }
    }
}

// Apple's Paste button in Conquer's cream, for the "Did a friend challenge you?" screen (handoff 154).
// Tapping it pastes without the permission alert. Only the code of a Conquer invite link is passed on.
final class InvitePasteView: UIView {
    var onPaste: ((String) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        pasteConfiguration = UIPasteConfiguration(acceptableTypeIdentifiers: ["public.url", "public.utf8-plain-text", "public.plain-text"])
        let c = UIPasteControl.Configuration()
        c.baseBackgroundColor = UIColor(red: 236 / 255, green: 228 / 255, blue: 208 / 255, alpha: 1)
        c.baseForegroundColor = UIColor(red: 20 / 255, green: 18 / 255, blue: 16 / 255, alpha: 1)
        c.cornerStyle = .fixed
        c.cornerRadius = 14
        c.displayMode = .iconAndLabel
        let b = UIPasteControl(configuration: c)
        b.frame = bounds
        b.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        b.target = self
        addSubview(b)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func paste(itemProviders: [NSItemProvider]) {
        guard let p = itemProviders.first(where: { $0.canLoadObject(ofClass: URL.self) || $0.canLoadObject(ofClass: String.self) }) else { finish(nil); return }
        if p.canLoadObject(ofClass: String.self) {
            _ = p.loadObject(ofClass: String.self) { text, _ in self.finish(text) }
        } else {
            _ = p.loadObject(ofClass: URL.self) { url, _ in self.finish(url?.absoluteString) }
        }
    }
    nonisolated private func finish(_ text: String?) {
        var code = ""
        if let t = text, let r = t.range(of: "invite\\.html\\?c=[A-Za-z0-9]{6}(?![A-Za-z0-9])", options: .regularExpression) {
            code = String(t[r].suffix(6)).uppercased()
        }
        DispatchQueue.main.async { self.onPaste?(code) }
    }
}

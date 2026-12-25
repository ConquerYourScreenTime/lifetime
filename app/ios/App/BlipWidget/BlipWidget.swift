import WidgetKit
import SwiftUI
import ActivityKit
import UIKit
import CoreText
import AppIntents

// Conquer Your Screen Time widgets (design handoffs 175 + 176, Matthew 2026-12-23; the Home Screen's look is 192 + 200, 2026-12-24).
//  - Home Screen, on plain black: today's count over one bar, and the week with the closest rival.
//    At 8 AM a wax seal, once it is broken the result for one hour, then the count again.
//  - Lock Screen: a line above the clock, a ring with today's count, and the rivalries as shields. No names there.
//  - A result is never shown before the seal is broken in the app.
//  - Reads only what the app and the Screen Time monitor already save on this phone (App Group). Nothing leaves the phone.

private let group = "group.io.github.gamesbyvidal.lifetime"
private let ink = Color(red: 0.961, green: 0.945, blue: 0.902)     // #f5f1e6
private let dim = Color(red: 0.710, green: 0.678, blue: 0.600)     // #b5ad99
private let faint = Color(red: 0.604, green: 0.576, blue: 0.498)   // #9a937f
private let gold = Color(red: 0.788, green: 0.647, blue: 0.290)    // #c9a54a
private let red = Color(hex: "#d4566a")
private let orange = Color(hex: "#d98a48")

// Playfair Display Bold (SIL OFL), bundled in this extension and listed under UIAppFonts. Fonts registered at
// run time from the App Group don't reach the Home Screen renderer, which left the Home widgets blank in build 4.
private enum Display {
    static func font(_ size: CGFloat) -> Font { .custom("PlayfairDisplay-Bold", size: size) }
    // Lining numerals ("7 AM", "1:24:05"): Playfair's default figures are old-style.
    static func lining(_ size: CGFloat) -> Font {
        guard let base = UIFont(name: "PlayfairDisplay-Bold", size: size) else { return font(size) }
        let desc = base.fontDescriptor.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberCaseType,
                                                                             UIFontDescriptor.FeatureKey.selector: kUpperCaseNumbersSelector]]])
        return Font(UIFont(descriptor: desc, size: size) as CTFont)
    }
}

private func fmt(_ n: Int) -> String {
    let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US")
    return f.string(from: NSNumber(value: n)) ?? "\(n)"
}
private func dayString(_ d: Date) -> String {
    let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"; return f.string(from: d)
}

// What the app hands over (widgetInfo in index.html): only days already opened, never today's battle or an unopened result.
private struct Info: Codable {
    struct Foe: Codable { let s: String; let p: String; let k: String }              // first battle day, crest, dim Lock Screen shield
    struct Lead: Codable { let n: String; let d: Int; let p: String; var y: String? }   // the closest rival this week: their crest, yours
    struct Pair: Codable { let y: String; let p: String }
    struct Row: Codable { let n: String; let d: Int; let w: Bool; let p: String }
    struct Shield: Codable { let p: String; let on: Bool }
    struct Lock: Codable { let t: String; let s: [Shield] }
    struct Result: Codable { let kind: String; let n: String; let d: Int; let p: String; let rows: [Row]; var sub: String?; var lock: Lock? }
    let day: String        // the last opened day
    let week: String       // the Monday of its week
    let opened: Int        // when its seal was broken
    let empty: String      // a day whose results haven't arrived, so there is no seal to break
    let foes: [Foe]
    var lead: Lead?
    var even: Pair?        // both crests while nobody leads
    let lock: Lock
    var result: Result?

    static func load() -> Info? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: "conquer-widget") else { return nil }
        return try? JSONDecoder().decode(Info.self, from: data)
    }
}

struct ConquerEntry: TimelineEntry {
    let date: Date
    var ready = true
    var red = 0            // minutes today, 15-minute steps
    var orange = 0
    fileprivate var info: Info? = nil

    var redCost: Int { (red / 15) * 40 }
    var orangeCost: Int { (orange / 15) * 20 }
    var left: Int { max(0, 1000 - redCost - orangeCost) }

    // The open result day: yesterday from 8 AM.
    private var openDay: String {
        let cal = Calendar.current
        return dayString(cal.date(byAdding: .day, value: cal.component(.hour, from: date) >= 8 ? -1 : -2, to: date) ?? date)
    }
    private var weekday: Int { Calendar.current.component(.weekday, from: date) }   // 1 = Sunday
    var hasRivals: Bool { !(info?.foes.isEmpty ?? true) }
    // Seal unbroken: a battle was fought on the open day and the app hasn't shown it.
    var sealed: Bool { guard let i = info else { return false }; return i.day < openDay && i.empty != openDay && !sealedFoes.isEmpty }
    fileprivate var sealedFoes: [Info.Foe] { (info?.foes ?? []).filter { $0.s <= openDay } }
    // The result stays for one hour (Matthew 2026-12-23).
    fileprivate var result: Info.Result? {
        guard let i = info, i.day == openDay, date.timeIntervalSince1970 < Double(i.opened + 3600) else { return nil }
        return i.result
    }
    // Is the last opened day in this week? Until Monday's own result opens, there is no week to lead.
    var thisWeek: Bool {
        guard let i = info, let monday = Calendar.current.date(byAdding: .day, value: -((weekday + 5) % 7), to: date) else { return false }
        return i.week == dayString(monday)
    }
    fileprivate var lead: Info.Lead? { thisWeek ? info?.lead : nil }
    // No result to lead with yet. Until Tuesday's 8 AM seal that is because the week is new.
    var pending: (title: String, line: String) {
        !hasRivals ? ("Challenge a friend", "") : weekday == 2 || weekday == 3 ? ("New week", "Sealed until 8 AM") : ("Sealed until 8 AM", "")
    }
    var openedName: String {
        let p = DateFormatter(); p.calendar = Calendar(identifier: .gregorian); p.locale = Locale(identifier: "en_US_POSIX"); p.dateFormat = "yyyy-MM-dd"
        guard let i = info, let d = p.date(from: i.day) else { return "" }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US"); f.dateFormat = "EEEE"; return f.string(from: d)
    }
    // The small line under the lead. Sunday has its own words (Matthew 2026-12-23).
    var through: String { weekday == 1 ? "Week ends tonight" : "through " + openedName }
}

struct Provider: TimelineProvider {
    func entry(at date: Date) -> ConquerEntry {
        let d = UserDefaults(suiteName: group), day = dayString(date)
        return ConquerEntry(date: date, ready: d?.bool(forKey: "friends-ready") == true,
                            red: d?.integer(forKey: "fmin-red-" + day) ?? 0, orange: d?.integer(forKey: "fmin-orange-" + day) ?? 0, info: Info.load())
    }

    func placeholder(in context: Context) -> ConquerEntry { ConquerEntry(date: Date(), red: 45, orange: 30) }

    func getSnapshot(in context: Context, completion: @escaping (ConquerEntry) -> Void) {
        let e = entry(at: Date())
        completion(context.isPreview && !e.ready ? placeholder(in: context) : e)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ConquerEntry>) -> Void) {
        let now = Date(), cal = Calendar.current
        var dates = [now]
        // Midnight: a fresh 1,000. 8 AM: the seal. One hour after the seal was broken: back to the day.
        if let midnight = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) { dates.append(midnight) }
        if let eight = cal.nextDate(after: now, matching: DateComponents(hour: 8, minute: 0), matchingPolicy: .nextTime) { dates.append(eight) }
        if let i = Info.load() {
            let end = Date(timeIntervalSince1970: Double(i.opened + 3600))
            if end > now { dates.append(end) }
        }
        // The monitor asks for a reload on every new 15-minute step; this is the fallback.
        completion(Timeline(entries: dates.sorted().map { entry(at: $0) }, policy: .after(now.addingTimeInterval(30 * 60))))
    }
}

// MARK: - The crown (the shipped app icon's crown) and the wax seal

private let crownPoints: [[CGPoint]] = [
    "20,66 13,29 34,52", "13,29 34,52 26,66 20,66", "34,52 50,24 50,58", "50,24 66,52 50,58", "34,52 50,58 26,66",
    "66,52 50,58 74,66", "50,58 26,66 74,66", "66,52 87,29 80,66 74,66", "87,29 80,66 74,66", "19,70 81,70 79,74 21,74",
    "21,74 79,74 81,78 19,78", "50,14.9 45.2,20.5 50,20.5", "50,14.9 54.8,20.5 50,20.5", "45.2,20.5 50,26.1 50,20.5",
    "54.8,20.5 50,26.1 50,20.5", "13,20.6 9.2,25.2 13,25.2", "13,20.6 16.8,25.2 13,25.2", "9.2,25.2 13,29.8 13,25.2",
    "16.8,25.2 13,29.8 13,25.2", "87,20.6 83.2,25.2 87,25.2", "87,20.6 90.8,25.2 87,25.2", "83.2,25.2 87,29.8 87,25.2",
    "90.8,25.2 87,29.8 87,25.2",
].map { s in s.split(separator: " ").map { p -> CGPoint in let v = p.split(separator: ",").compactMap { Double($0) }; return CGPoint(x: v[0], y: v[1]) } }
private let crownGold = ["#f2dc97","#d6b55f","#f6e4a8","#b8913a","#c9a54a","#9c772b","#ad8634","#a37d2e","#86641f","#e8cd7e","#9c772b","#fff7dc","#ead38e","#f6e4a8","#b8913a","#fff2c8","#e6cb80","#f2dc97","#d6b55f","#e9d08a","#b89140","#a37d2e","#86641f"]

extension Color {
    init(hex: String) {
        var s = hex; if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0; Scanner(string: s).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
}

// One facet of the crown, in the 84 x 68 box of the icon art. Drawn as plain shapes: Canvas isn't safe in widgets.
struct Facet: Shape {
    let pts: [CGPoint]
    func path(in r: CGRect) -> Path {
        let k = min(r.width / 84, r.height / 68)
        let ox = r.minX + (r.width - 84 * k) / 2, oy = r.minY + (r.height - 68 * k) / 2
        var p = Path()
        p.addLines(pts.map { CGPoint(x: ox + ($0.x - 8) * k, y: oy + ($0.y - 11) * k) })
        p.closeSubpath()
        return p
    }
}

// Lock Screen widgets draw in one tint, so there the crown keeps its facets as shades of white (design handoff
// section 17): each facet's brightness in the gold art becomes its opacity.
private let crownShade: [Double] = crownGold.map { h in
    var s = h; s.removeFirst(); var v: UInt64 = 0; Scanner(string: s).scanHexInt64(&v)
    let l = (0.299 * Double((v >> 16) & 0xff) + 0.587 * Double((v >> 8) & 0xff) + 0.114 * Double(v & 0xff)) / 255
    return 0.35 + 0.65 * l
}

// Handoff 173 (Matthew 2026-12-23): in full color, the gold (or pewter) crown picture. One flat color, the Lock Screen and
// Home Screens that iPhone tints keep the drawn facets.
struct Crown: View {
    var pewter = false
    var mono: Color? = nil
    var tint = false
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        Group {
            if mono == nil, !tint, mode == .fullColor, let img = UIImage(named: pewter ? "CrownPewter" : "CrownGold") {
                Image(uiImage: img).resizable()
            } else {
                ZStack {
                    ForEach(0..<crownPoints.count, id: \.self) { i in
                        let c = mono ?? Color.white.opacity(crownShade[i])
                        if mono != nil {
                            Facet(pts: crownPoints[i]).fill(c).overlay(Facet(pts: crownPoints[i]).stroke(c, lineWidth: 0.5))
                        } else {
                            Facet(pts: crownPoints[i]).fill(c)
                        }
                    }
                }
            }
        }
        .aspectRatio(84 / 68, contentMode: .fit)
    }
}

// MARK: - Pieces

private let paper = Color(hex: "#f8f1dc"), soft = Color(hex: "#cfc5ab")

// A picture the app drew into the App Group (index.html, drawWidgetPics): crests and shields.
private func saved(_ name: String) -> UIImage? {
    guard !name.isEmpty, let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { return nil }
    return UIImage(contentsOfFile: dir.appendingPathComponent("widget-pics").appendingPathComponent(name).path)
}
// On a tinted or clear Home Screen pictures turn gray. Without this, iPhone paints them as one white shape.
private struct Pic: View {
    let image: UIImage?
    var body: some View {
        if let image {
            if #available(iOS 18.0, *) { Image(uiImage: image).resizable().widgetAccentedRenderingMode(.desaturated) }
            else { Image(uiImage: image).resizable() }
        } else { Color.clear }
    }
}
// The dark coin behind a crest's crown. A picture, because a tinted Home Screen paints a drawn circle solid white.
private let crownCoin = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 120)).image { c in
    let r = CGRect(x: 2.5, y: 2.5, width: 115, height: 115)
    UIColor(red: 0.102, green: 0.090, blue: 0.078, alpha: 1).setFill(); c.cgContext.fillEllipse(in: r)
    UIColor(red: 0.788, green: 0.647, blue: 0.290, alpha: 1).setStroke(); c.cgContext.setLineWidth(5); c.cgContext.strokeEllipse(in: r)
}
private struct CrestPic: View {
    let name: String
    let width: CGFloat
    var crowned = false
    var body: some View {
        Pic(image: saved(name)).frame(width: width, height: width * 72 / 64)
            .overlay(alignment: .topTrailing) {
                if crowned {
                    ZStack {
                        Pic(image: crownCoin)
                        Pic(image: UIImage(named: "CrownGold")).frame(width: width * 0.31, height: width * 0.31 * 68 / 84)
                    }
                    .frame(width: width * 0.46, height: width * 0.46).offset(x: width * 0.18, y: -width * 0.14)
                }
            }
            .shadow(color: .black.opacity(0.6), radius: 3, y: 3)
    }
}
// Playfair in a row of a set height (its own line is taller than the design's); shrinks sideways only.
private struct Title: View {
    let text: String
    let size: CGFloat
    var color: Color = paper
    var foil = false
    var body: some View {
        Text(text).font(Display.lining(size)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(foil ? AnyShapeStyle(LinearGradient(colors: [Color(hex: "#d9b765"), Color(hex: "#f8ebc0"), Color(hex: "#cfa64f")], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(color))
            .fixedSize(horizontal: false, vertical: true).frame(height: size * 1.18)
    }
}
private struct Small: View {
    let text: String
    var size: CGFloat = 11.5
    var body: some View { Text(text).font(.system(size: size, weight: .medium)).foregroundColor(soft).lineLimit(1).minimumScaleFactor(0.75) }
}
// A line with a rival's name in it. A long name shrinks the line to 80%, then the name is cut, never the number.
private struct NameLine: View {
    let before: String, name: String, after: String
    let font: (CGFloat) -> Font
    let size: CGFloat
    let color: Color
    private var parts: [String] { [before, name, after].filter { !$0.isEmpty } }
    private func whole(_ k: CGFloat) -> some View { Text(parts.joined(separator: " ")).font(font(size * k)).foregroundColor(color).lineLimit(1).fixedSize() }
    var body: some View {
        ViewThatFits(in: .horizontal) {
            whole(1)
            whole(0.9)
            whole(0.8)
            HStack(spacing: size * 0.22) {
                if !before.isEmpty { Text(before).fixedSize() }
                Text(name).lineLimit(1).truncationMode(.tail)
                if !after.isEmpty { Text(after).fixedSize() }
            }
            .font(font(size * 0.8)).foregroundColor(color)
        }
    }
}
private func leadLine(_ l: Info.Lead, _ size: CGFloat, _ color: Color, _ font: @escaping (CGFloat) -> Font) -> NameLine {
    l.d > 0 ? NameLine(before: "You lead", name: l.n, after: "by " + fmt(l.d), font: font, size: size, color: color)
        : l.d < 0 ? NameLine(before: "", name: l.n, after: "leads by " + fmt(-l.d), font: font, size: size, color: color)
        : NameLine(before: "Even with", name: l.n, after: "", font: font, size: size, color: color)
}

// MARK: - Home Screen (handoffs 175 + 192; design sizes 158 x 158 and 338 x 158, a little smaller on the smallest iPhones)

// Soldiers left in gold, then what Red and Orange apps captured (wide only), as shares of the 1,000.
// Where iPhone paints everything in one color, the captured part is the fainter one.
private struct ArmyBar: View {
    let left: Int
    var red = 0, orange = 0
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        let full = mode == .fullColor, all = CGFloat(max(1000, left + red + orange))
        GeometryReader { g in
            HStack(spacing: 0) {
                Rectangle().fill(LinearGradient(stops: [.init(color: Color(hex: "#c39a45"), location: 0), .init(color: Color(hex: "#f1dc9c"), location: 0.6), .init(color: Color(hex: "#d9b765"), location: 1)],
                                                startPoint: .leading, endPoint: .trailing)).frame(width: g.size.width * CGFloat(left) / all)
                Rectangle().fill(Color(hex: "#a5303f")).opacity(full ? 1 : 0.5).frame(width: g.size.width * CGFloat(red) / all)
                Rectangle().fill(Color(hex: "#c47a3d")).opacity(full ? 1 : 0.35).frame(width: g.size.width * CGFloat(orange) / all)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .background(ink.opacity(0.16)).frame(height: 2).clipShape(Capsule())
    }
}
// The count in metal (handoff 200). The light runs over the figures themselves: Playfair's line is taller, above and below them.
private let metal = LinearGradient(stops: [.init(color: Color(hex: "#fffaf0"), location: 0.30), .init(color: Color(hex: "#f3e3b8"), location: 0.61), .init(color: Color(hex: "#cfae66"), location: 0.93)],
                                   startPoint: .top, endPoint: .bottom)
private struct Count: View {
    let n: Int
    let size: CGFloat, k: CGFloat
    var row: CGFloat = 58
    var body: some View {
        Text(fmt(n)).font(Display.lining(size * k)).kerning(-0.4).foregroundStyle(metal).lineLimit(1).minimumScaleFactor(0.7)
            .fixedSize(horizontal: false, vertical: true).frame(height: row * k)
    }
}
// The small widget's bar: the army as a share of its 1,000.
private struct HairBar: View {
    let n: Int
    let width: CGFloat
    let full: Bool
    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(ink.opacity(0.16)).frame(width: width, height: 2)
            Capsule().fill(LinearGradient(colors: [Color(hex: "#a97f35"), Color(hex: "#f8e8b8")], startPoint: .leading, endPoint: .trailing))
                .frame(width: width * CGFloat(min(1000, max(0, n))) / 1000, height: 2)
                .shadow(color: Color(hex: "#f0cd82").opacity(full ? 0.55 : 0), radius: 2.5)
        }
        .frame(width: width, height: 2)
    }
}

// During the day: the army's count, and the week with the closest rival up to the last opened day.
private struct DaySmall: View {
    let e: ConquerEntry
    @Environment(\.widgetRenderingMode) private var mode
    private var behind: Bool { (e.lead?.d ?? 0) < 0 }   // that rival leads the week: a silver crown
    var body: some View {
        GeometryReader { g in
            let k = min(1, g.size.height / 158)
            VStack(spacing: 0) {
                Crown(pewter: behind).frame(width: 54 * k).shadow(color: .black.opacity(mode == .fullColor ? 0.65 : 0), radius: 3, y: 4)
                Count(n: e.left, size: 41, k: k, row: 38).padding(.top, 3 * k)
                HairBar(n: e.left, width: 104 * k, full: mode == .fullColor).padding(.top, 6 * k)
                Spacer(minLength: 0)
                VStack(spacing: 2) {
                    if let l = e.lead { leadLine(l, 11.5, words) { .system(size: $0, weight: .medium) }; line(e.through) }
                    else {
                        Text(e.pending.title).font(.system(size: 11.5, weight: .medium)).foregroundColor(words).lineLimit(1).minimumScaleFactor(0.8)
                        if !e.pending.line.isEmpty { line(e.pending.line) }
                    }
                }
            }
            .padding(.vertical, 11 * k).padding(.horizontal, 12 * k)
            .frame(width: g.size.width, height: g.size.height)
            .background(alignment: .top) { if mode == .fullColor { light.frame(width: 150 * k, height: 150 * k).offset(y: -41 * k) } }
        }
    }
    private let words = Color(hex: "#efe8d6")
    // A soft light behind the crown. Not on tinted or clear Home Screens, where it would be a gray disc.
    private var light: some View {
        let c = behind ? Color(hex: "#bebaae") : Color(hex: "#deaa54"), far = behind ? Color(hex: "#827e74") : Color(hex: "#aa742c")
        return GeometryReader { g in
            RadialGradient(stops: [.init(color: c.opacity(behind ? 0.24 : 0.34), location: 0), .init(color: far.opacity(behind ? 0.09 : 0.14), location: 0.55), .init(color: far.opacity(0), location: 1)],
                           center: .center, startRadius: 0, endRadius: g.size.width / 2)
        }
    }
    private func line(_ t: String) -> some View {
        Text(t.uppercased()).font(.system(size: 8.5, weight: .semibold)).tracking(1).foregroundColor(gold).lineLimit(1).minimumScaleFactor(0.7)
    }
}
private struct DayWide: View {
    let e: ConquerEntry
    var body: some View {
        GeometryReader { g in
            let k = min(1, g.size.height / 158)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Count(n: e.left, size: e.left == 1000 ? 49 : 64, k: k)
                    ArmyBar(left: e.left, red: e.redCost, orange: e.orangeCost).padding(.top, 11 * k)
                    Spacer(minLength: 0)
                    HStack(spacing: 7 * k) {
                        if e.redCost + e.orangeCost == 0 { Small(text: "None captured") }
                        else { count(red, e.redCost, k); count(orange, e.orangeCost, k); Small(text: "captured", size: 11.5 * k) }
                    }
                    .padding(.bottom, 6 * k)
                }
                .padding(.top, 3 * k).padding(.leading, 18 * k).padding(.trailing, 16 * k).frame(width: g.size.width * 158 / 338)
                Rectangle().fill(Color(red: 0.925, green: 0.894, blue: 0.816).opacity(0.12)).frame(width: 1)
                VStack(spacing: 0) {
                    HStack(spacing: 22 * k) {
                        if let l = e.lead, let y = l.y { CrestPic(name: y, width: 50 * k, crowned: l.d > 0); CrestPic(name: l.p, width: 50 * k, crowned: l.d < 0) }
                        else if let v = e.info?.even {
                            CrestPic(name: v.y, width: 50 * k)
                            if e.hasRivals { CrestPic(name: v.p, width: 50 * k) }
                            else { ShieldShape().stroke(dim, style: StrokeStyle(lineWidth: 1.2, dash: [3.5, 3])).frame(width: 48 * k, height: 56 * k) }
                        }
                    }
                    .padding(.top, 3 * k)
                    Spacer(minLength: 0)
                    if let l = e.lead { leadLine(l, 15.5, paper) { Display.lining($0) }.frame(height: 18.5); line(e.through) }
                    else { Title(text: e.pending.title, size: 15.5); line(e.pending.line) }
                }
                .padding(.horizontal, 8).frame(maxWidth: .infinity)
            }
            .padding(.vertical, 17 * k).frame(width: g.size.width, height: g.size.height)
        }
    }
    private func count(_ c: Color, _ n: Int, _ k: CGFloat) -> some View {
        HStack(spacing: 4) { Circle().fill(c).frame(width: 7, height: 7); Small(text: fmt(n), size: 11.5 * k) }
    }
    @ViewBuilder private func line(_ t: String) -> some View {
        if !t.isEmpty { Text(t).font(.system(size: 12.5)).foregroundColor(dim).lineLimit(1).minimumScaleFactor(0.8).padding(.top, 3).padding(.bottom, 2) }
    }
}

// 8 AM: the wax seal, never the result. It stays until the seal is broken in the app; a tap opens the reveal.
private struct SealSmall: View {
    var body: some View {
        VStack(spacing: 0) {
            Pic(image: UIImage(named: "WaxSeal")).frame(width: 88, height: 88).shadow(color: .black.opacity(0.6), radius: 4, y: 4)
            Spacer(minLength: 0)
            Title(text: "Who won?", size: 17)
            Small(text: "Tap to break the seal")
        }
        .padding(.top, 13).padding(.bottom, 11).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
private struct SealWide: View {
    let e: ConquerEntry
    var body: some View {
        let foes = Array(e.sealedFoes.prefix(6))
        HStack(spacing: 20) {
            Pic(image: UIImage(named: "WaxSeal")).frame(width: 112, height: 112).shadow(color: .black.opacity(0.6), radius: 4, y: 4)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) { ForEach(foes.indices, id: \.self) { CrestPic(name: foes[$0].p, width: foes.count > 5 ? 23 : 27) } }.padding(.bottom, 8)
                Title(text: foes.count == 1 ? "The victor" : "The victors", size: 20)
                Title(text: foes.count == 1 ? "is sealed" : "are sealed", size: 20)
                Small(text: "Tap to break the seal", size: 12.5).padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 24).padding(.trailing, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// The seal is broken: the result, for one hour.
private struct WonSmall: View {
    let r: Info.Result
    var body: some View {
        VStack(spacing: 0) {
            if r.kind == "one" { CrestPic(name: r.p, width: 74, crowned: true).padding(.top, 15) } else { Crown().frame(width: 92).padding(.top, 24) }
            Spacer(minLength: 0)
            Title(text: headline(r), size: r.kind == "one" ? 15.5 : 18, foil: true)
            Small(text: r.kind == "one" ? margin(r) : r.sub ?? "")
        }
        .padding(.horizontal, 10).padding(.bottom, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
private func headline(_ r: Info.Result) -> String { r.kind != "one" ? r.n : r.n.isEmpty ? "Victory to you both" : "You defeated " + r.n }
private func margin(_ r: Info.Result) -> String { r.n.isEmpty ? "Both armies stood unbroken" : "by \(fmt(r.d)) " + (r.d == 1 ? "soldier" : "soldiers") }

private struct ResultWide: View {
    let e: ConquerEntry
    let r: Info.Result
    var body: some View {
        if r.kind == "many" {
            HStack(spacing: 0) {
                VStack(spacing: 7) { Crown().frame(width: 98); Title(text: r.n, size: 18, foil: true) }.frame(width: 146)
                Spacer(minLength: 8)
                VStack(spacing: 8) { ForEach(r.rows.indices, id: \.self) { row(r.rows[$0]) } }.frame(maxWidth: 168)
            }
            .padding(.leading, 9).padding(.trailing, 16).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            HStack(spacing: 30) {
                CrestPic(name: r.p, width: 88, crowned: true)
                VStack(alignment: .leading, spacing: 0) {
                    if r.kind == "lost" {
                        NameLine(before: "", name: r.n, after: "holds", font: { Display.lining($0) }, size: 20, color: paper)
                        Title(text: "the crown", size: 20).padding(.bottom, 5)
                        if e.thisWeek && r.d < 0 { Small(text: "Leads by \(fmt(-r.d)) through \(e.openedName).", size: 11.8) }
                        Small(text: "Take it back today.", size: 11.8)
                    } else {
                        Title(text: r.n.isEmpty ? "Victory" : "You defeated", size: 20, foil: true)
                        Title(text: r.n.isEmpty ? "to you both" : r.n, size: 20, foil: true).padding(.bottom, 5)
                        Small(text: margin(r), size: 12.5)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 38).padding(.trailing, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private func row(_ x: Info.Row) -> some View {
        HStack(spacing: 9) {
            CrestPic(name: x.p, width: 25)
            Text(x.n).font(.system(size: 13.5)).foregroundColor(x.w ? ink : faint).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 2)
            Text((x.d > 0 ? "+" : x.d < 0 ? "−" : "") + fmt(abs(x.d))).font(.system(size: 13.5, weight: .semibold)).monospacedDigit().foregroundColor(x.w ? Color(hex: "#ecd283") : faint).fixedSize()
            Crown(pewter: !x.w).frame(width: 17)
        }
    }
}

// MARK: - Lock Screen (handoff 176; one color, drawn by iPhone). No names, here or in the spoken words.

// Today only: the ring is soldiers left. Never a result, never the seal.
struct LockRing: View {
    let e: ConquerEntry
    var body: some View {
        Gauge(value: Double(e.left), in: 0...1000) {
            Text("LEFT")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Crown(tint: true).frame(width: 15).opacity(e.left == 0 ? 0.45 : 1)
                Text(fmt(e.left)).font(Display.lining(15)).minimumScaleFactor(0.5).lineLimit(1)
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .privacySensitive()
    }
}

private struct ShieldShape: Shape {
    func path(in r: CGRect) -> Path {
        let k = r.width / 24
        let pt = { (x: CGFloat, y: CGFloat) in CGPoint(x: r.minX + x * k, y: r.minY + y * k) }
        var p = Path()
        p.move(to: pt(12, 1.5)); p.addLine(to: pt(22, 4.6)); p.addLine(to: pt(22, 13))
        p.addCurve(to: pt(12, 26.5), control1: pt(22, 19.5), control2: pt(17.6, 24.2))
        p.addCurve(to: pt(2, 13), control1: pt(6.4, 24.2), control2: pt(2, 19.5))
        p.addLine(to: pt(2, 4.6)); p.closeSubpath()
        return p
    }
}

// The rivalries: a title, a shield for each rival (bright: you lead, or you won), and the day it counts to.
struct LockRect: View {
    let e: ConquerEntry
    var body: some View {
        GeometryReader { g in
            let k = min(1, g.size.height / 76)
            Group {
                if e.sealed {
                    HStack(spacing: 11 * k) {
                        Pic(image: UIImage(named: "LockSeal")).frame(width: 46 * k, height: 46 * k)
                        VStack(alignment: .leading, spacing: 1) { title("Who won?", k); line("Break the seal", k) }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 2 * k) {
                        if !e.hasRivals { title("Challenge a friend", k); line("Your army stands \(fmt(e.left)) strong", k) }
                        else if let l = e.result?.lock { title(l.t, k); shields(l.s, g.size.width, k); line("on " + e.openedName, k) }
                        else if e.thisWeek, let l = e.info?.lock, !l.s.isEmpty { title(l.t, k); shields(l.s, g.size.width, k); line(e.through, k) }
                        else { title("New week", k); shields((e.info?.foes ?? []).map { .init(p: $0.k, on: false) }, g.size.width, k); line("Sealed until 8 AM", k) }
                    }
                }
            }
            .foregroundColor(.white).frame(width: g.size.width, height: g.size.height, alignment: .leading)
        }
        .privacySensitive()
    }
    private func title(_ t: String, _ k: CGFloat) -> some View { Title(text: t, size: 18.5 * k, color: .white) }
    private func line(_ t: String, _ k: CGFloat) -> some View { Text(t).font(.system(size: 14 * k)).lineLimit(1).minimumScaleFactor(0.8) }
    // Up to 27 points each, smaller when there are many; under 18 points an emblem can't be read, so the shield stands plain.
    private func shields(_ s: [Info.Shield], _ width: CGFloat, _ k: CGFloat) -> some View {
        let n = CGFloat(max(1, s.count)), gap: CGFloat = s.count > 5 ? 3 : 5, w = min(27 * k, (width - gap * (n - 1)) / n)
        return HStack(spacing: gap) {
            ForEach(s.indices, id: \.self) { i in
                Group {
                    if w >= 18, let img = saved(s[i].p) { Image(uiImage: img).resizable() }
                    else {
                        ShieldShape().fill(s[i].on ? Color.white : Color(white: 0.22))
                            .overlay(ShieldShape().stroke(s[i].on ? Color.white : Color(white: 0.6), lineWidth: w * 0.055))
                    }
                }
                .frame(width: w, height: w * 28 / 24)
            }
        }
    }
}

struct LockLine: View {
    let e: ConquerEntry
    // No crown here: the line above the clock can only draw Apple's own crown symbol, which isn't ours.
    var body: some View { Text(e.sealed ? "Who won?" : "\(fmt(e.left)) strong") }
}

struct SetupView: View {
    var body: some View {
        VStack(spacing: 6) {
            Crown().frame(width: 34)
            Text("Open Conquer to set up.").font(.system(size: 11)).foregroundColor(dim).multilineTextAlignment(.center)
        }
    }
}

struct ConquerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var margins
    let e: ConquerEntry
    private var wide: Bool { family == .systemMedium }
    // Won none: the small widget goes straight back to the day.
    private var result: Info.Result? { e.result.flatMap { !wide && $0.kind == "lost" ? nil : $0 } }
    var body: some View {
        switch family {
        case .accessoryInline: LockLine(e: e)
        case .accessoryCircular:
            LockRing(e: e).padding(margins).widgetURL(URL(string: "conquer://today")).containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            LockRect(e: e).padding(margins).widgetURL(e.hasRivals ? nil : URL(string: "conquer://challenge"))
                .accessibilityElement(children: .ignore).accessibilityLabel(lockWords).containerBackground(for: .widget) { Color.clear }
        default:
            home.privacySensitive(e.ready)
                .widgetURL(e.ready && !e.hasRivals ? URL(string: "conquer://challenge") : nil)
                .accessibilityElement(children: .ignore).accessibilityLabel(words)
                .containerBackground(for: .widget) {   // iPhone takes this away on tinted and clear Home Screens
                    Color.black.overlay(ContainerRelativeShape().strokeBorder(Color(red: 0.925, green: 0.894, blue: 0.816).opacity(0.16), lineWidth: 0.7))
                }
        }
    }
    @ViewBuilder private var home: some View {
        if !e.ready { SetupView() }
        else if e.sealed { if wide { SealWide(e: e) } else { SealSmall() } }
        else if let r = result { if wide { ResultWide(e: e, r: r) } else { WonSmall(r: r) } }
        else if wide { DayWide(e: e) }
        else { DaySmall(e: e) }
    }
    private var words: String {
        if !e.ready { return "Open Conquer to set up." }
        if e.sealed { return "Who won? Tap to break the seal." }
        if let r = result { return r.kind == "lost" ? "\(r.n) holds the crown. Take it back today." : r.kind == "one" ? "\(headline(r)), \(margin(r))." : "\(r.n) yesterday. \(r.sub ?? "")" }
        let army = "Your army stands \(fmt(e.left)) strong. "
        guard let l = e.lead else { return army + (e.hasRivals ? "Sealed until 8 AM." : "Challenge a friend.") }
        let when = e.through.hasPrefix("through") ? " \(e.through)." : ". \(e.through)."
        return army + (l.d > 0 ? "You lead \(l.n) by \(fmt(l.d))" : l.d < 0 ? "\(l.n) leads by \(fmt(-l.d))" : "Even with \(l.n)") + when
    }
    private var lockWords: String {
        if e.sealed { return "Who won? Break the seal." }
        if !e.hasRivals { return "Challenge a friend." }
        if let l = e.result?.lock { return "\(l.t) on \(e.openedName)." }
        if e.thisWeek, let l = e.info?.lock, !l.s.isEmpty { return "\(l.t), \(e.through)." }
        return "New week. Sealed until 8 AM."
    }
}

struct BlipWidget: Widget {
    var body: some WidgetConfiguration {
        // Kind kept from earlier builds so widgets already on a Home Screen keep working.
        StaticConfiguration(kind: "BlipCount", provider: Provider()) { e in
            ConquerWidgetView(e: e)
        }
        .configurationDisplayName("Conquer")
        .description("Your army today, your rivals this week, and the seal at 8 AM.")
        .contentMarginsDisabled()   // the Home Screen ones set their own edges; the Lock Screen widgets add Apple's margins back themselves
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
        .disfavoredLocations([.iPhoneWidgetsOnMac], for: [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// ---------- Fortress mode Live Activity (handoff 35, Matthew 2026-11-29). Status only: no soldiers, prices or upsell. ----------
// Keep FortressAttributes identical to the copy in ScreenTimePlugin.swift.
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
private struct DoneButton: View {
    let kind: String
    var body: some View {
        if #available(iOS 17.0, *) {
            // Handoff 72, look A (Matthew 2026-12-04): crown-gold capsule, dark crown + "Claim victory" in Playfair.
            let darkInk = Color(hex: "#24170b")
            Button(intent: FortressDoneIntent(kind: kind)) {
                HStack(spacing: 8) {
                    Crown(mono: darkInk).frame(width: 18)
                    Text("Claim victory").font(Display.font(15.5)).foregroundColor(darkInk)
                }
                .frame(maxWidth: .infinity).frame(height: 40)
                .background(
                    Capsule().fill(LinearGradient(stops: [.init(color: Color(hex: "#f6e4a8"), location: 0), .init(color: Color(hex: "#e6cb80"), location: 0.4),
                                                          .init(color: Color(hex: "#c9a54a"), location: 0.75), .init(color: Color(hex: "#b8913a"), location: 1)],
                                                  startPoint: .top, endPoint: .bottom))
                        .overlay(Capsule().inset(by: 0.5).trim(from: 0, to: 1).stroke(LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.12)), lineWidth: 1))
                        .shadow(color: Color(red: 201 / 255, green: 165 / 255, blue: 74 / 255).opacity(0.25), radius: 14)
                )
            }.buttonStyle(.plain)
        }
    }
}

private let copper = Color(hex: "#C47A3D")
private let oxblood = Color(hex: "#6A1A26")

// The forged fortress, drawn by the app into the App Group when the Fortress is raised.
private struct FortressArt: View {
    let size: CGFloat
    var kind = "fortress"
    var open = false   // Banish's morning card: the gate with the portcullis raised (handoff 65)
    var body: some View {
        if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
           let img = UIImage(contentsOfFile: dir.appendingPathComponent(kind + (open ? "-open" : "") + "-art.png").path)
                ?? UIImage(contentsOfFile: dir.appendingPathComponent(kind + "-art.png").path) {
            Image(uiImage: img).resizable().scaledToFit().frame(width: size, height: size * 70 / 64)
        } else {
            Crown().frame(width: size * 0.8)
        }
    }
}
private func clockText(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US"); f.dateFormat = "h:mm a"; return f.string(from: d)
}
// "7 AM", or "6:30 AM" when the morning isn't on the hour.
private func hourText(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US")
    f.dateFormat = Calendar.current.component(.minute, from: d) == 0 ? "h a" : "h:mm a"; return f.string(from: d)
}
private struct FortressHeader: View {
    let won: Bool
    var kind = "fortress"
    var crown: CGFloat = 18
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                Crown().frame(width: crown)
                Text("Conquer").font(Display.font(15)).foregroundColor(ink)
                Spacer(minLength: 6)
                Text(won ? "VICTORY" : kind == "banish" ? "BANISH" : "FORTRESS MODE").font(.system(size: 11, weight: .semibold)).kerning(1.6).foregroundColor(won ? gold : faint)
            }
            LinearGradient(colors: [gold.opacity(0), gold.opacity(0.45), gold.opacity(0)], startPoint: .leading, endPoint: .trailing).frame(height: 1)
        }
    }
}
private struct FortressBar: View {
    let s: FortressAttributes.ContentState
    var body: some View {
        ZStack {
            Capsule().fill(oxblood.opacity(0.55))
            ProgressView(timerInterval: s.start...s.end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear).tint(copper).labelsHidden()
        }
        .frame(height: 4).clipShape(Capsule())
    }
}
private struct FortressBody: View {
    let s: FortressAttributes.ContentState
    let won: Bool
    var art: CGFloat = 42, title: CGFloat = 21, timer: CGFloat = 30, short = false
    var body: some View {
        let banish = s.kind == "banish"
        // Banish morning (handoff 65, Matthew 2026-12-03): title in white ink, not gold, so it doesn't read as "go use your apps".
        let head = banish ? (won ? "The gates are open" : "Banished until \(hourText(s.end))") : (won ? "Your fortress held" : "Drawbridge up")
        let sub = banish ? (won ? "You held the night. Now go win the day." : short ? "Your target apps stay locked tonight" : "All your target apps stay locked tonight.")
            : (won ? "The gates are open." : "Gates open at \(clockText(s.end))")
        HStack(spacing: 12) {
            FortressArt(size: art, kind: s.kind, open: banish && won)
            VStack(alignment: .leading, spacing: 3) {
                Text(head).font(Display.lining(title)).foregroundColor(won && !banish ? gold : ink).lineLimit(1).minimumScaleFactor(0.75)
                Text(sub).font(.system(size: 13)).foregroundColor(faint).lineLimit(2).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            if !won && !banish {
                Text(timerInterval: s.start...s.end, countsDown: true).font(Display.lining(timer)).monospacedDigit().foregroundColor(ink)
                    .multilineTextAlignment(.trailing).frame(width: timer * 3.6, alignment: .trailing)
            }
        }
    }
}

struct FortressLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FortressAttributes.self) { ctx in
            let won = ctx.state.won || ctx.isStale
            VStack(alignment: .leading, spacing: 12) {
                FortressHeader(won: won, kind: ctx.state.kind)
                FortressBody(s: ctx.state, won: won)
                if !won && ctx.state.kind == "banish" {
                    Text("Your apps return in the morning.").font(.system(size: 12.5)).foregroundColor(faint)
                } else if won && ctx.state.kind == "banish" {
                    Text("Your apps are back.").font(.system(size: 12.5)).foregroundColor(faint)
                } else if !won {
                    FortressBar(s: ctx.state)
                    Text("Lowering it early takes 30 seconds.").font(.system(size: 12.5)).foregroundColor(faint)
                }
                if won { DoneButton(kind: ctx.state.kind) }
            }
            .padding(16)
            .background(LinearGradient(colors: [Color(hex: "#141216"), Color(hex: "#0C0B0E")], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(gold.opacity(won ? 0.55 : 0.28), lineWidth: 1))
            .activityBackgroundTint(Color(hex: "#0C0B0E"))
            .activitySystemActionForegroundColor(ink)
            .widgetURL(URL(string: "conquer://weapon/" + (ctx.state.kind == "banish" ? "banish" : "fortress")))
        } dynamicIsland: { ctx in
            let won = ctx.state.won || ctx.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 10) {
                        FortressHeader(won: won, kind: ctx.state.kind, crown: 16)
                        FortressBody(s: ctx.state, won: won, art: 38, title: 19, timer: 28, short: true)
                        if !won && ctx.state.kind != "banish" { FortressBar(s: ctx.state) }
                        if won { DoneButton(kind: ctx.state.kind).padding(.top, 2) }   // 12pt under the content (handoff 72)
                    }
                }
            } compactLeading: {
                Crown().frame(width: 20)
            } compactTrailing: {
                if won { Text("Held").font(.system(size: 14, weight: .semibold)).foregroundColor(gold) }
                else if ctx.state.kind == "banish" && ctx.state.end.timeIntervalSinceNow > 3600 {
                    // Overnight: just the morning time. In the last hour, the countdown (see banishLastHour in the app).
                    Text(hourText(ctx.state.end)).font(.system(size: 14, weight: .semibold)).foregroundColor(ink)
                } else {
                    Text(timerInterval: ctx.state.start...ctx.state.end, countsDown: true).font(.system(size: 14, weight: .semibold)).monospacedDigit()
                        .foregroundColor(ink).multilineTextAlignment(.trailing).frame(width: 62)
                }
            } minimal: {
                Crown().frame(width: 18)
            }
            .widgetURL(URL(string: "conquer://weapon/" + (ctx.state.kind == "banish" ? "banish" : "fortress")))
        }
    }
}

@main
struct ConquerWidgets: WidgetBundle {
    var body: some Widget {
        BlipWidget()
        FortressLive()
    }
}

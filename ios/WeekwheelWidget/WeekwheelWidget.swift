import SwiftUI
import WidgetKit

// Reads the payload written by lib/services/widget_sync.dart (home_widget, app group defaults).
private let appGroup = "group.com.benahmetcelik.weekwheel"
private let palette: [Color] = [
  Color(red: 0.18, green: 0.49, blue: 0.42), Color(red: 0.18, green: 0.44, blue: 0.71),
  Color(red: 0.88, green: 0.63, blue: 0.19), Color(red: 0.42, green: 0.64, blue: 0.23),
  Color(red: 0.85, green: 0.41, blue: 0.30), Color(red: 0.48, green: 0.37, blue: 0.65),
  Color(red: 0.71, green: 0.28, blue: 0.37), Color(red: 0.37, green: 0.42, blue: 0.45),
]

struct ChoreItem { let name: String; let date: Date; let color: Int }

struct Payload {
  var pro = false
  var items: [ChoreItem] = []
  var today = "Today", tomorrow = "Tomorrow", inDays = "in {n} days"
  var empty = "No chores yet", locked = "This widget needs Weekwheel Pro", title = "Next up"

  static func load() -> Payload {
    var p = Payload()
    guard let raw = UserDefaults(suiteName: appGroup)?.string(forKey: "ww_widget"),
          let data = raw.data(using: .utf8),
          let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return p }
    p.pro = j["pro"] as? Bool ?? false
    p.today = j["today"] as? String ?? p.today
    p.tomorrow = j["tomorrow"] as? String ?? p.tomorrow
    p.inDays = j["in_days"] as? String ?? p.inDays
    p.empty = j["empty"] as? String ?? p.empty
    p.locked = j["locked"] as? String ?? p.locked
    p.title = j["title"] as? String ?? p.title
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.calendar = Calendar(identifier: .gregorian)
    let start = Calendar.current.startOfDay(for: Date())
    for o in (j["items"] as? [[String: Any]] ?? []) {
      if let n = o["name"] as? String, let ds = o["date"] as? String, let d = f.date(from: ds), d >= start {
        p.items.append(ChoreItem(name: n, date: d, color: o["color"] as? Int ?? 0))
      }
    }
    return p
  }

  func relative(_ d: Date, from now: Date) -> String {
    let c = Calendar.current
    let n = c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: d)).day ?? 0
    return n == 0 ? today : n == 1 ? tomorrow : inDays.replacingOccurrences(of: "{n}", with: String(n))
  }
}

struct Entry: TimelineEntry { let date: Date; let payload: Payload }

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry {
    Entry(date: Date(), payload: Payload(pro: true, items: [ChoreItem(name: "Bins", date: Date().addingTimeInterval(86400), color: 0)]))
  }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(context.isPreview ? placeholder(in: context) : Entry(date: Date(), payload: .load()))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let now = Date()
    let p = Payload.load()
    // Refresh after midnight so "Tomorrow" becomes "Today" without opening the app.
    let midnight = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now)) ?? now.addingTimeInterval(3600)
    completion(Timeline(entries: [Entry(date: now, payload: p), Entry(date: midnight.addingTimeInterval(60), payload: p)], policy: .after(midnight.addingTimeInterval(120))))
  }
}

struct WidgetView: View {
  @Environment(\.widgetFamily) var family
  let entry: Entry
  var body: some View {
    let p = entry.payload
    VStack(alignment: .leading, spacing: 6) {
      Text(p.title).font(.caption).bold().foregroundColor(palette[0])
      if family == .systemMedium && !p.pro {
        Text(p.locked).font(.subheadline)
      } else if p.items.isEmpty {
        Text(p.empty).font(.subheadline)
      } else if family == .systemSmall {
        let it = p.items[0]
        HStack { Circle().fill(palette[((it.color % 8) + 8) % 8]).frame(width: 12, height: 12); Text(it.name).font(.headline).lineLimit(2) }
        Text(p.relative(it.date, from: entry.date)).font(.subheadline).foregroundColor(.secondary)
      } else {
        ForEach(Array(p.items.prefix(3).enumerated()), id: \.offset) { _, it in
          HStack {
            Circle().fill(palette[((it.color % 8) + 8) % 8]).frame(width: 10, height: 10)
            Text(it.name).font(.subheadline).lineLimit(1)
            Spacer()
            Text(p.relative(it.date, from: entry.date)).font(.caption).foregroundColor(.secondary)
          }
        }
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .containerBackground(for: .widget) { Color(red: 0.965, green: 0.953, blue: 0.918) }
  }
}

@main
struct WeekwheelWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "WeekwheelWidget", provider: Provider()) { WidgetView(entry: $0) }
      .configurationDisplayName("Weekwheel")
      .description("Your next chores. The 3-chore size needs Weekwheel Pro.")
      .supportedFamilies([.systemSmall, .systemMedium])
  }
}

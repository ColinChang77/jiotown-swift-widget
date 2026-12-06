import SwiftUI
import WidgetKit
import UIKit

/// 這份 Codable 是 RN 與 Swift 的小型契約；只有畫面必需的資料。
struct TownSnapshot: Codable {
  let schemaVersion: Int
  let crewName: String
  let day: String
  let todayNames: [String]
  let project: String
  let remaining: String
  let progress: Double
  let updatedAt: Double
  let image: String
  let demo: Bool
}

struct TownEntry: TimelineEntry {
  let date: Date
  let snapshot: TownSnapshot?
}

struct TownProvider: TimelineProvider {
  func placeholder(in context: Context) -> TownEntry { TownEntry(date: Date(), snapshot: nil) }
  func getSnapshot(in context: Context, completion: @escaping (TownEntry) -> Void) {
    completion(TownEntry(date: Date(), snapshot: readSnapshot()))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<TownEntry>) -> Void) {
    let now = Date()
    var taiwan = Calendar(identifier: .gregorian)
    taiwan.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
    let midnight = taiwan.startOfDay(for: now).addingTimeInterval(24 * 3600)
    let snapshot = readSnapshot()
    // 預先排入換日與過期狀態，App 沒開著時也不會把昨天說成今天。
    let staleAt = snapshot.map { Date(timeIntervalSince1970: $0.updatedAt + 6 * 3600) } ?? midnight
    let dates = [now, midnight, staleAt].filter { $0 >= now }.sorted()
    completion(Timeline(entries: dates.map { TownEntry(date: $0, snapshot: snapshot) }, policy: .after(midnight)))
  }
  private func readSnapshot() -> TownSnapshot? {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "TownWidgetAppGroup") as? String,
          let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
          let data = try? Data(contentsOf: directory.appendingPathComponent("town-widget.json")),
          let snapshot = try? JSONDecoder().decode(TownSnapshot.self, from: data),
          snapshot.schemaVersion == 1 else { return nil }
    return snapshot
  }
}

struct TownWidgetView: View {
  let entry: TownEntry
  private let ink = Color(red: 0.14, green: 0.19, blue: 0.23)
  private let teal = Color(red: 0.20, green: 0.49, blue: 0.44)
  private var today: String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 8 * 3600)
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: entry.date)
  }
  var body: some View {
    Group {
      if let town = entry.snapshot {
        let stale = entry.date.timeIntervalSince1970 - town.updatedAt >= 6 * 3600
        let names = town.day == today ? town.todayNames : []
        HStack(spacing: 8) {
          VStack(alignment: .leading, spacing: 7) {
            Text(town.demo ? "我們的小鎮 · 示範" : "我們的小鎮")
              .font(.system(size: 10, weight: .semibold)).foregroundStyle(teal)
            Text(town.crewName).font(.system(size: 18, weight: .bold)).lineLimit(1)
            Text(stale ? "小鎮近況，等你回來看看" : (names.isEmpty ? "今天先歇一下，小鎮一直都在。" : "今天，\(names.joined(separator: "、"))來過了。"))
              .font(.system(size: 12)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text(town.project).font(.system(size: 11, weight: .semibold)).lineLimit(1)
            ProgressView(value: min(1, max(0, town.progress))).tint(teal)
            Text(stale ? "上次同步的工程進度" : town.remaining)
              .font(.custom("Rubik-SemiBold", size: 10)).lineLimit(1).minimumScaleFactor(0.8)
          }.frame(maxWidth: .infinity, alignment: .leading)
          if let data = Data(base64Encoded: town.image), let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFit().frame(width: 145)
              .accessibilityLabel("大家一起蓋的小鎮，休息時房子也會留下")
          }
        }
      } else {
        VStack(alignment: .leading, spacing: 8) {
          Text("我們的小鎮").font(.system(size: 18, weight: .bold))
          Text("打開揪城，把你們的小鎮帶過來。")
            .font(.system(size: 13))
          Text("每一次回來，都算數。")
            .font(.system(size: 12)).foregroundStyle(teal)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      }
    }
    .foregroundStyle(ink)
    .widgetURL(URL(string: "jiotown://"))
    .modifier(TownBackground())
    .privacySensitive()
  }
}

/// iOS 17 起由系統管理小工具背景；保留 iOS 16 的相容畫法。
struct TownBackground: ViewModifier {
  func body(content: Content) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      content.containerBackground(for: .widget) { Color(red: 1, green: 0.97, blue: 0.90) }
    } else {
      content.padding().background(Color(red: 1, green: 0.97, blue: 0.90))
    }
  }
}

@main
struct TownWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TownWidget", provider: TownProvider()) { entry in
      TownWidgetView(entry: entry)
    }
    .configurationDisplayName("我們的小鎮")
    .description("朋友的努力留在這裡。休息一下，小鎮也一直都在。")
    .supportedFamilies([.systemMedium])
  }
}

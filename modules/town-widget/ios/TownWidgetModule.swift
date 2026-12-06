import ExpoModulesCore
import WidgetKit

/// App 與小工具只共享這份顯示快照，不共享登入 token、照片或健康資料。
public class TownWidgetModule: Module {
  public func definition() -> ModuleDefinition {
    Name("TownWidget")
    Constant("available") {
      guard let group = Bundle.main.object(forInfoDictionaryKey: "TownWidgetAppGroup") as? String else { return false }
      return !group.isEmpty
    }
    AsyncFunction("writeSnapshot") { (json: String) in
      guard let group = Bundle.main.object(forInfoDictionaryKey: "TownWidgetAppGroup") as? String,
            let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
      else { throw NSError(domain: "TownWidget", code: 1, userInfo: [NSLocalizedDescriptionKey: "找不到小工具共享空間"]) }
      let destination = directory.appendingPathComponent("town-widget.json")
      // JSON 與圖片同檔原子替換，小工具不會讀到一半更新的資料。
      if json.isEmpty {
        if FileManager.default.fileExists(atPath: destination.path) {
          try FileManager.default.removeItem(at: destination)
        }
      } else {
        guard let data = json.data(using: .utf8), data.count <= 2_000_000,
              (try JSONSerialization.jsonObject(with: data)) is [String: Any]
        else { throw NSError(domain: "TownWidget", code: 2, userInfo: [NSLocalizedDescriptionKey: "小工具資料格式錯誤"]) }
        try data.write(to: destination, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      }
      // 這是更新請求；真正顯示時間仍由 iOS 的小工具排程決定。
      WidgetCenter.shared.reloadTimelines(ofKind: "TownWidget")
    }
  }
}

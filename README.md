# 我們的小鎮：JioTown 的 SwiftUI 主畫面小工具

台大「行動載具應用程式設計入門 FOREST5098」期末作業，2026 年 12 月。

朋友揪運動，常常熱鬧幾天就安靜下來。JioTown（揪城）讓團員的運動變成建材，一起蓋一座小鎮。休息時，小鎮可以冷清，但蓋好的房子不會被摧毀。這個 Swift 原生功能把小鎮帶到 iPhone 主畫面，提醒大家：之前一起努力過的事情還在。

![安靜的小鎮](media/widget-quiet.png)
![朋友回來了](media/widget-active.png)
![操作示範](media/widget-demo.gif)
![App 的離線示範面板](media/app-demo.png)

## 功能

中型 WidgetKit 小工具顯示團名、小鎮等角插畫、今天運動的團員暱稱、目前工程與尚缺建材。安靜時顯示「今天先歇一下，小鎮一直都在。」點小工具可回到揪城。台灣午夜後不會把昨天的團員說成今天；資料超過六小時會改成提醒回 App 看近況的文字。

錄影使用明確標記的離線示範資料。按「朋友回來了」只變更展示快照，不會送出打卡或修改正式遊戲資料。正式流程從 App 的 store 同步團員已完成的運動與既有 domain 算出的工程進度。

## 這個 repo 包含什麼

這是功能原始碼的公開摘錄，不是完整 JioTown。主 App 使用 Expo / React Native，完整專案仍維持私人；這裡只放新增的 Swift module、SwiftUI 小工具與產生原生 target 的 config plugin，不含後端、帳號、環境檔或任何正式憑證。

- `modules/town-widget/ios/TownWidgetModule.swift`：Expo Modules API，將 JSON 快照寫入 App Group，再請 WidgetKit 重新整理。
- `modules/town-widget/widget/TownWidget.swift`：Codable、TimelineProvider、SwiftUI 畫面、跨日與過期狀態。
- `plugins/with-town-widget.js`：prebuild 產生 extension target、共用 App Group、字型資源與嵌入關係。

Swift 原始碼附中文注解。小工具不連網、不算建材、不讀照片或 Apple Health；JSON 只保存團名、暱稱、日期、工程顯示資料和小鎮 PNG。

## 執行方式

需要 macOS、Xcode 與 iOS 模擬器。這次使用 Expo SDK 57、React Native 0.86.3、Xcode 26.3、iOS 26.2 模擬器。

這份摘錄須放進 Expo SDK 57 專案整合，不能單獨啟動完整揪城：

1. 把 `modules/town-widget` 與 `plugins/with-town-widget.js` 複製到專案根目錄。
2. 使用 Expo CLI 安裝相容的字型套件：`npx expo install @expo-google-fonts/rubik`。
3. 設定 `ios.bundleIdentifier`（例如 `com.example.TownWidgetDemo`），並將 `./plugins/with-town-widget.js` 加到 Expo config 的 `plugins`。
4. 執行 `npx expo prebuild --platform ios`，再執行 `npx expo run:ios`。不能使用 Expo Go。
5. 在主畫面長按空白處，加入「我們的小鎮」中型小工具。

原生 module 會自動連結。RN 端可用以下介面寫入顯示快照（`image` 是小鎮 PNG 的純 base64，不含 data URL 前綴）：

```ts
import { requireOptionalNativeModule } from 'expo';
const widget = requireOptionalNativeModule<{ writeSnapshot(json: string): Promise<void> }>('TownWidget');
await widget?.writeSnapshot(JSON.stringify({
  schemaVersion: 1,
  crewName: '下課動一下',
  day: '2026-12-06', // 請使用台灣日期
  todayNames: ['小安'],
  project: '一起蓋花園',
  remaining: '花草 5 就能完成',
  progress: 25 / 30,
  updatedAt: Date.now() / 1000, // 正式整合請傳真正抓到資料的時間
  image: '', // 空字串仍可顯示文字；整合完整 App 時傳入小鎮圖片
  demo: true,
}));
// 登出時清掉快照，並請系統更新小工具。
await widget?.writeSnapshot('');
```

App Group 由 bundle id 推導為 `group.<bundle id>.town`。模擬器使用本機 ad-hoc 簽章（`CODE_SIGN_IDENTITY=-`）以嵌入 App Group entitlement，不需要正式憑證；實體裝置需由自己的 Apple Developer team 設定主 App 與 extension 相同的 App Group capability。此 repo 沒有任何簽章材料，也不會執行 EAS 或上架。

## 限制與驗證

WidgetKit 的 `reloadTimelines` 是更新請求，iOS 決定刷新時間，不能保證每次即時。小工具反映 App 最近一次已取得的快照；App 沒開啟時不會自己抓朋友的新運動。登出後也需等待系統刷新顯示。

完整 App 通過 TypeScript、lint、280 個 Jest 測試、server typecheck、prebuild、iPhone Air 模擬器建置與 XCUITest 的小工具更新斷言；公開摘錄本身不含私有專案的測試套件。模擬器展示不等同實體裝置簽章或上架驗證。

## AI 協作

這次使用 OpenAI Codex 協助讀作業需求、設計 Expo module 與 config plugin、撰寫 SwiftUI、跑測試，以及整理文章草稿。題目方向、保留休息空間的產品精神與發布範圍由擁有者決定。文章附本次真實提示與 AI 回覆節錄，沒有把 AI 產出的程式當成完全手寫。

參考：[Expo SDK 57](https://docs.expo.dev/versions/v57.0.0/)、[Expo Modules API](https://docs.expo.dev/modules/module-api/)、[Config plugins](https://docs.expo.dev/config-plugins/plugins/)、[WidgetKit](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension)。

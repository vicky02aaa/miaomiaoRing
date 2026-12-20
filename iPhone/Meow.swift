import SwiftUI
import AlarmKit
import AppIntents

struct CatInfo: AlarmMetadata {}
struct Wake: LiveActivityIntent {
    static var title: LocalizedStringResource = "起床挑战"
    static var openAppWhenRun: Bool = true
    @Parameter(title: "闹钟") var id: String
    init() {}
    init(_ id: UUID) { self.id = id.uuidString }
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(id, forKey: "challenge")
        await MainActor.run { NotificationCenter.default.post(name: .challenge, object: nil) }
        return .result()
    }
}
extension Notification.Name { static let challenge = Notification.Name("wake") }

@main struct Meow: App {
    var body: some Scene { WindowGroup { Home() } }
}
struct Home: View {
    @Environment(\.scenePhase) var phase
    @State private var date = Date().addingTimeInterval(300)
    @State private var daily = false
    @State private var alarms: [Alarm] = []
    @State private var busy = false
    @State private var error = ""
    @State private var challenge: UUID?
    @State private var a = 0
    @State private var b = 0
    @State private var answer = ""
    @AppStorage("cat") private var cat = 0
    let cats = ["团子","薄荷","星豆","橘宝","雪团","乌米"]
    let manager = AlarmManager.shared
    func refresh() {
        do { alarms = try manager.alarms.sorted { time($0) < time($1) } }
        catch { self.error = error.localizedDescription }
        if let s = UserDefaults.standard.string(forKey:"challenge"), let id = UUID(uuidString:s), challenge != id {
            a = Int.random(in:10...49); b = Int.random(in:1...20)
            answer = ""; challenge = id
        }
    }
    func time(_ alarm: Alarm) -> String {
        switch alarm.schedule {
        case .fixed(let d): return d.formatted(date:.abbreviated,time:.shortened)
        case .relative(let r): return String(format:"%02d:%02d · 每天",r.time.hour,r.time.minute)
        default: return "闹钟"
        }
    }
    func add() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            guard try await manager.requestAuthorization() == .authorized else {
                error = "请在系统设置中允许喵喵铃使用闹钟。"; return
            }
            let id = UUID()
            let c = Calendar.current
            let h = c.component(.hour,from:date), m = c.component(.minute,from:date)
            guard let next = c.nextDate(after:Date(),matching:DateComponents(hour:h,minute:m),matchingPolicy:.nextTime) else { error = "无法计算下次响铃时间"; return }
            let schedule: Alarm.Schedule = daily ? .relative(.init(time:.init(hour:h,minute:m),repeats:.weekly([.monday,.tuesday,.wednesday,.thursday,.friday,.saturday,.sunday]))) : .fixed(next)
            let alert = AlarmPresentation.Alert(title:"喵喵铃 · 起床啦",stopButton:.init(text:"停止",textColor:.white,systemImageName:"stop.fill"),secondaryButton:.init(text:"起床挑战",textColor:.white,systemImageName:"pawprint.fill"),secondaryButtonBehavior:.custom)
            let attributes = AlarmAttributes(presentation:AlarmPresentation(alert:alert),metadata:CatInfo(),tintColor:.orange)
            let config = AlarmManager.AlarmConfiguration.alarm(schedule:schedule,attributes:attributes,secondaryIntent:Wake(id))
            _ = try await manager.schedule(id:id,configuration:config)
            refresh()
        } catch { self.error = error.localizedDescription }
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let path = Bundle.main.path(forResource:"friend\(cat)",ofType:"png"), let photo = UIImage(contentsOfFile:path) {
                        Image(uiImage:photo).resizable().scaledToFit().frame(height:145).frame(maxWidth:.infinity)
                    } else { Image(systemName:"cat.fill").font(.largeTitle) }
                    Picker("猫咪伙伴",selection:$cat) {
                        ForEach(cats.indices,id:\.self) { i in Text(cats[i]).tag(i) }
                    }
                }
                Section("添加闹钟") {
                    DatePicker("响铃时间",selection:$date,displayedComponents:.hourAndMinute)
                    Toggle("每天重复",isOn:$daily)
                    Button("添加闹钟") { Task { await add() } }.disabled(busy)
                }
                Section("我的闹钟") {
                    if alarms.isEmpty { Text("还没有开启的闹钟").foregroundStyle(.secondary) }
                    ForEach(alarms,id:\.id) { alarm in
                        Text(time(alarm)).font(.title2.monospacedDigit()).swipeActions {
                            Button("删除",role:.destructive) {
                                do { try manager.cancel(id:alarm.id); refresh() }
                                catch { self.error = error.localizedDescription }
                            }
                        }
                    }
                }
                Text("喵喵铃 0.5.3 · iOS 预览版\n数据仅保存在本机。响铃时可选择起床挑战或系统停止。").font(.footnote).foregroundStyle(.secondary)
            }.navigationTitle("🐾 喵喵铃")
        }.tint(.orange)
        .onAppear { refresh() }
        .onChange(of:phase) { if phase == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for:.challenge)) { _ in refresh() }
        .task { for await _ in manager.alarmUpdates { refresh() } }
        .alert("提示",isPresented:Binding(get:{ !error.isEmpty },set:{ if !$0 { error = "" } })) { Button("知道了") {} } message:{ Text(error) }
        .fullScreenCover(isPresented:Binding(get:{ challenge != nil },set:{ _ in })) {
            VStack(spacing:24) {
                Text("起床挑战").font(.largeTitle)
                Text("\(a) + \(b) = ?").font(.title)
                TextField("输入答案",text:$answer).keyboardType(.numberPad).multilineTextAlignment(.center)
                Button("完成挑战") {
                    if let id = challenge, alarms.contains(where:{ $0.id == id && $0.state == .alerting }) {
                        do { try manager.stop(id:id) } catch { self.error = error.localizedDescription }
                    }
                    UserDefaults.standard.removeObject(forKey:"challenge"); challenge = nil; refresh()
                }.buttonStyle(.borderedProminent).disabled(Int(answer) != a+b)
            }
        }
    }
}
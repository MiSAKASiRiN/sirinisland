import AppKit
import ServiceManagement
import SwiftUI

private enum SettingsPage: Hashable {
    case general, appearance, island(IslandTab), about

    var title: String {
        switch self {
        case .general: return "通用"
        case .appearance: return "外观"
        case .island(let tab): return tab.title
        case .about: return "关于"
        }
    }

    var color: Color {
        switch self {
        case .general: return .gray
        case .appearance: return .orange
        case .island(.music): return .pink
        case .island(.focus): return .indigo
        case .island(.shelf): return .blue
        case .island(.codex): return .teal
        case .island(.terminal): return .black
        case .about: return .gray
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .appearance: return "paintpalette.fill"
        case .island(let tab): return tab.symbol
        case .about: return "info.circle"
        }
    }
}

private struct LoginItemSettings: View {
    @State private var status: SMAppService.Status = .notRegistered
    @State private var errorMessage: String?
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        Section("启动") {
            Toggle("开机自启", isOn: Binding(get: { status == .enabled }, set: setEnabled))
                .help("登录 macOS 时自动启动 SirinIsland")
            if status == .requiresApproval {
                LabeledContent("需要在系统设置中允许") {
                    Button("打开登录项…", action: SMAppService.openSystemSettingsLoginItems)
                }
            } else if let errorMessage {
                Text(errorMessage).font(.callout).foregroundStyle(.secondary)
            }
        }
        .animation(IslandMotion.settle(0.24, reduced: reduced), value: status)
        .animation(IslandMotion.settle(0.24, reduced: reduced), value: errorMessage)
        .onAppear { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        status = SMAppService.mainApp.status
        errorMessage = nil
    }

    private func setEnabled(_ enabled: Bool) {
        let service = SMAppService.mainApp
        refresh()
        guard enabled != (status == .enabled) else { return }
        if enabled && status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        do {
            if enabled { try service.register() }
            else { try service.unregister() }
            refresh()
        } catch {
            refresh()
            errorMessage = "无法更改开机自启。\(error.localizedDescription)"
        }
    }
}

private struct IslandSettings: View {
    @ObservedObject var model: IslandModel
    let updates: SoftwareUpdates
    @State private var selection: SettingsPage = .general
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    var body: some View {
        HStack(spacing: 0) {
            List(selection: $selection) {
                row(.general)
                row(.appearance)
                Section("岛内功能") {
                    row(.island(.music))
                    row(.island(.codex))
                    row(.island(.focus))
                    row(.island(.shelf))
                    row(.island(.terminal))
                }
                Section { row(.about) }
            }
            .listStyle(.sidebar)
            .frame(width: 166)
            Divider()
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(selection.title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 22)
                        .padding(.top, 20)
                    detail
                }
                .id(selection)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .transition(IslandMotion.Surface.settings.transition(reduced: reducedMotion))
            }
            .clipped()
            .animation(IslandMotion.exchange(IslandMotion.pageDuration, reduced: reducedMotion), value: selection)
        }
        .formStyle(.grouped)
        .toggleStyle(.switch)
        .frame(minWidth: 644, minHeight: 434)
    }

    private func row(_ page: SettingsPage) -> some View {
        Label {
            Text(page.title)
        } icon: {
            Image(systemName: page.symbol).font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(page.color.gradient, in: RoundedRectangle(cornerRadius: 6))
        }
        .padding(.vertical, 3)
        .tag(page)
    }

    @ViewBuilder private var detail: some View {
        switch selection {
        case .general:
            GeneralSettings(appearance: model.appearance, volumeKeysActive: model.volumeKeysActive)
        case .appearance:
            AppearanceSettings(appearance: model.appearance, codex: model.codex)
        case .island(.focus):
            Form {
                Section("专注计时") {
                    Picker("计时时长", selection: Binding(get: { model.clock.minutes }, set: model.reset)) {
                        ForEach(FocusClock.durations, id: \.self) { Text("\($0) 分钟").tag($0) }
                    }
                    .disabled(!model.clock.canChangeDuration)
                    if !model.clock.canChangeDuration {
                        LabeledContent(model.clock.phase == .running ? "计时中" : "已暂停", value: model.digits)
                            .monospacedDigit()
                    }
                }
            }
        case .island(.shelf):
            Form {
                Section("暂存文件") {
                    if model.items.isEmpty {
                        Text("将文件拖到灵动岛即可暂存").foregroundStyle(.secondary)
                    }
                    ForEach(model.items) { item in
                        HStack {
                            Image(systemName: "doc")
                            Text(URL(fileURLWithPath: item.path).lastPathComponent)
                                .lineLimit(1).truncationMode(.middle).help(item.path)
                            Spacer()
                            Button("移出暂存架") { model.remove(item.id) }
                        }
                    }
                }
            }
        case .island(.terminal):
            Form {
                Section("会话") {
                    LabeledContent("登录 Shell", value: IslandTerminal.shellPath)
                    LabeledContent("起始目录", value: NSHomeDirectory())
                }
            }
        case .island(.codex):
            CodexQuotaSettings(monitor: model.codex)
        case .island(.music):
            MusicSettings(model: model)
        case .about:
            AboutSettings(updates: updates)
        }
    }
}

private struct GeneralSettings: View {
    @ObservedObject var appearance: IslandAppearance
    let volumeKeysActive: Bool

    var body: some View {
        Form {
            LoginItemSettings()
            Section {
                Toggle("隐藏菜单栏图标", isOn: $appearance.hideMenuIcon)
            } header: { Text("菜单栏") } footer: {
                Text("右键点击灵动岛，仍可打开设置或退出 SirinIsland。")
            }
            Section("系统提示") {
                LabeledContent("音量与屏幕亮度") {
                    if volumeKeysActive { Text("由灵动岛显示") }
                    else { Button("授权接管调节键…", action: SystemVolume.openAccess) }
                }
            }
        }
    }
}

private struct MusicSettings: View {
    @ObservedObject var model: IslandModel
    @State private var showingLyricFilters = false

    var body: some View {
        Form {
            Section("歌词") {
                Picker("歌词渲染器", selection: $model.lyricRenderer) {
                    Text("Swift 原生").tag(LyricRenderer.native)
                    Text("AMLL").tag(LyricRenderer.amll)
                }
                Toggle("收起时显示歌词", isOn: $model.keepsCompactLyrics)
                LabeledContent("歌词过滤") {
                    Button("管理规则…") { showingLyricFilters = true }
                }
            }
            Section("切歌预览") {
                Toggle("切歌时自动展开", isOn: $model.autoExpandsOnTrackChange)
                Stepper(value: Binding(get: { model.previewSeconds }, set: model.setPreviewSeconds),
                        in: IslandModel.previewSecondsRange) {
                    LabeledContent("展开停留时间", value: "\(model.previewSeconds) 秒").monospacedDigit()
                }
                .accessibilityValue("\(model.previewSeconds) 秒")
                .disabled(!model.autoExpandsOnTrackChange)
            }
        }
        .animation(IslandMotion.curve(0.18), value: model.autoExpandsOnTrackChange)
        .sheet(isPresented: $showingLyricFilters) { LyricFilterSettings(lyrics: model.lyrics) }
    }
}

private struct AboutSettings: View {
    let updates: SoftwareUpdates

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 80, height: 80)
                    .accessibilityHidden(true)
                Text("SirinIsland").font(.title.bold())
                if let version = (Bundle.main.object(forInfoDictionaryKey: "SirinReleaseVersion")
                                  ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString")) as? String,
                   let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
                    Text("版本 \(version) (\(build))").font(.callout).foregroundStyle(.secondary)
                }
                if let controller = updates.controller {
                    UpdateSettings(controller: controller)
                } else {
                    LocalUpdateCheck()
                }
                Text("Designed by Sirin").padding(.top, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.vertical, 16)
        }
    }
}

final class SettingsWindow: NSWindowController {
    init(model: IslandModel, updates: SoftwareUpdates) {
        let window = NSWindow(contentViewController: NSHostingController(rootView: IslandSettings(model: model, updates: updates)))
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.title = "SirinIsland 设置"
        window.isReleasedWhenClosed = false
        window.animationBehavior = .utilityWindow
        window.collectionBehavior = [.moveToActiveSpace]
        window.setContentSize(NSSize(width: 724, height: 526))
        window.center()
        window.setFrameAutosaveName("SirinIslandSettings")
        super.init(window: window)
    }

    required init?(coder: NSCoder) { fatalError() }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}

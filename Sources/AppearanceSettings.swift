import SwiftUI
import UniformTypeIdentifiers

struct AppearanceSettings: View {
    @ObservedObject var appearance: IslandAppearance
    @ObservedObject var codex: CodexQuotaMonitor
    @State private var imageError = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    private static let symbols = [
        "sparkles", "star.fill", "heart.fill", "moon.stars.fill", "sun.max.fill", "cloud.fill",
        "bolt.fill", "flame.fill", "leaf.fill", "pawprint.fill", "bird.fill", "hare.fill",
        "gamecontroller.fill", "headphones", "music.note", "camera.fill", "paperplane.fill",
        "command", "terminal.fill", "apple.logo"
    ]

    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    preview
                    HStack(spacing: 6) {
                        ForEach(IdleIcon.allCases, id: \.self) { style in option(style) }
                    }
                }.padding(.vertical, 6)
            } header: { Text("静态图标") } footer: {
                Text("暂停或没有播放媒体时，图标显示在收起的灵动岛左侧。")
            }
            switch appearance.idleIcon {
            case .codex:
                Section("额度窗口") {
                    Picker("显示额度", selection: $appearance.secondaryQuota) {
                        ForEach([false, true], id: \.self) { secondary in
                            let slot = secondary ? "secondary" : "primary"
                            let window = codex.quota?.windows.first { $0.slot == slot }?.window
                            Text(window?.label(slot: slot) ?? (secondary ? "次要额度" : "主要额度")).tag(secondary)
                        }
                    }.pickerStyle(.segmented)
                    if let window = appearance.quotaWindow(codex.quota) {
                        LabeledContent("当前剩余", value: window.percent)
                    } else {
                        Text(codex.quota == nil ? codex.status : "暂无额度窗口").foregroundStyle(.secondary)
                    }
                }
            case .battery:
                Section("本机电量") {
                    LabeledContent("Mac 电池", value: appearance.batteryPercent.map { "\($0)%" } ?? "无可用数据")
                }
            case .custom:
                Section("自定义图标") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 10), spacing: 6) {
                        ForEach(Self.symbols, id: \.self) { name in
                            let selected = appearance.image == nil && appearance.symbol == name
                            Button { appearance.selectSymbol(name) } label: {
                                Image(systemName: name).font(.system(size: 16))
                                    .frame(maxWidth: .infinity).frame(height: 31)
                                    .foregroundStyle(selected ? Color.accentColor : .primary)
                                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.accentColor.opacity(selected ? 0.16 : 0)))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }.padding(.vertical, 3)
                    LabeledContent("本地图片") {
                        Button(appearance.image == nil ? "选择图片…" : "更换图片…", action: chooseImage)
                    }
                }
            default: EmptyView()
            }
        }
        .animation(IslandMotion.settle(0.26, reduced: reduced), value: appearance.idleIcon)
        .alert("无法读取图标", isPresented: $imageError) {
            Button("好", role: .cancel) {}
        } message: { Text("请重新选择一张有效的图片。") }
    }

    private var preview: some View {
        HStack {
            IdleIconView(appearance: appearance, codex: codex, diameter: 22)
            Spacer()
            Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold)).foregroundStyle(.gray)
        }
        .padding(.horizontal, 15)
        .frame(width: 254, height: 40)
        .background(.black, in: Capsule())
        .frame(maxWidth: .infinity).frame(height: 84)
        .background(LinearGradient(colors: [Color(red: 0.25, green: 0.28, blue: 0.42),
                                            Color(red: 0.50, green: 0.41, blue: 0.52),
                                            Color(red: 0.87, green: 0.57, blue: 0.38)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 10))
        .accessibilityHidden(true)
    }

    private func option(_ style: IdleIcon) -> some View {
        let selected = appearance.idleIcon == style
        return Button { appearance.idleIcon = style } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle().fill(.black)
                    if style == .hidden {
                        Image(systemName: "eye.slash").foregroundStyle(.gray)
                    } else {
                        IdleIconView(appearance: appearance, codex: codex, preview: style, diameter: 20)
                    }
                }.frame(width: 32, height: 32)
                Text(style.title).font(.caption).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color.accentColor.opacity(selected ? 0.12 : 0)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.accentColor.opacity(selected ? 0.9 : 0)))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
        .accessibilityLabel(style.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func chooseImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.prompt = "选择"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try appearance.selectImage(url) }
        catch { imageError = true }
    }
}

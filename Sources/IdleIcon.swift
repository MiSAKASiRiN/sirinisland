import SwiftUI
import ImageIO

enum IdleIcon: String, CaseIterable {
    case standard, codex, battery, custom, hidden

    var title: String {
        switch self {
        case .standard: return "默认"
        case .codex: return "Codex 额度"
        case .battery: return "电量"
        case .custom: return "自定义"
        case .hidden: return "隐藏"
        }
    }
}

final class IslandAppearance: ObservableObject {
    private let defaults: UserDefaults
    @Published var hideMenuIcon: Bool {
        didSet { defaults.set(hideMenuIcon, forKey: "hideMenuIcon") }
    }
    @Published var idleIcon: IdleIcon {
        didSet { defaults.set(idleIcon.rawValue, forKey: "idleIcon") }
    }
    @Published var secondaryQuota: Bool {
        didSet { defaults.set(secondaryQuota, forKey: "idleSecondaryQuota") }
    }
    @Published private(set) var symbol: String
    @Published private(set) var image: NSImage?
    @Published var batteryPercent: Int?

    init(defaults: UserDefaults) {
        self.defaults = defaults
        hideMenuIcon = defaults.bool(forKey: "hideMenuIcon")
        idleIcon = defaults.string(forKey: "idleIcon").flatMap(IdleIcon.init(rawValue:)) ?? .standard
        secondaryQuota = defaults.bool(forKey: "idleSecondaryQuota")
        symbol = defaults.string(forKey: "idleSymbol") ?? "sparkles"
        image = defaults.data(forKey: "idleImage").flatMap(NSImage.init(data:))
    }

    func selectSymbol(_ name: String) {
        symbol = name
        image = nil
        defaults.set(name, forKey: "idleSymbol")
        defaults.removeObject(forKey: "idleImage")
    }

    // Persist a thumbnail, so the original can move or be deleted.
    func selectImage(_ url: URL) throws {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 128
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let png = NSBitmapImageRep(cgImage: thumbnail).representation(using: .png, properties: [:]),
              let icon = NSImage(data: png) else { throw CocoaError(.fileReadCorruptFile) }
        image = icon
        defaults.set(png, forKey: "idleImage")
    }

    func quotaWindow(_ quota: CodexQuota?) -> CodexWindow? {
        let windows = quota?.windows ?? []
        return windows.first { $0.slot == (secondaryQuota ? "secondary" : "primary") }?.window ?? windows.first?.window
    }
}

struct IdleIconView: View {
    @ObservedObject var appearance: IslandAppearance
    @ObservedObject var codex: CodexQuotaMonitor
    var preview: IdleIcon? = nil
    var diameter: CGFloat = 18
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let style = preview ?? appearance.idleIcon
        ZStack {
            switch style {
            case .standard:
                Image(nsImage: IslandLogo.idleImage).resizable().scaledToFit().padding(1)
            case .battery:
                StatusRing(symbol: "laptopcomputer", percent: appearance.batteryPercent, diameter: diameter)
            case .codex:
                let percent = appearance.quotaWindow(codex.quota).map { Int($0.remaining.rounded()) }
                StatusRing(symbol: IslandTab.codex.symbol, percent: percent, diameter: diameter)
            case .custom:
                if let image = appearance.image {
                    Image(nsImage: image).resizable().scaledToFit()
                } else {
                    Image(systemName: appearance.symbol).resizable().scaledToFit().padding(1)
                }
            case .hidden:
                Color.clear
            }
        }
        .frame(width: diameter, height: diameter)
        .foregroundStyle(.white)
        .animation(IslandMotion.curve(reduced ? 0.1 : 0.2), value: style)
        .accessibilityLabel(style.title)
    }
}

final class IdleIconHost: NSHostingView<IdleIconView> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

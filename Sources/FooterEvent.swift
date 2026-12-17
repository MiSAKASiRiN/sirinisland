import SwiftUI

enum FooterEvent: Equatable {
    case volume(OutputVolume)
    case brightness(Float)
    case battery(BatteryNotice)
    case banner(BannerNotice)
    case focus(SystemFocusNotice)

    var isRealtime: Bool {
        switch self {
        case .volume, .brightness, .focus: return true
        case .battery, .banner: return false
        }
    }

    var soloDuration: TimeInterval {
        switch self {
        case .banner: return 4.6
        case .focus: return 3
        default: return 2.2
        }
    }

    var queueDuration: TimeInterval {
        if case .banner = self { return 2.4 }
        return 1.7
    }

    var presentationID: String {
        switch self {
        case let .banner(notice): return "banner-" + notice.id
        case let .focus(notice): return "focus-" + notice.label
        case .volume: return "volume"
        case .brightness: return "brightness"
        case let .battery(notice): return notice.device.id + notice.kind.rawValue
        }
    }

    var level: CGFloat {
        switch self {
        case let .volume(volume): return volume.muted ? 0 : CGFloat(volume.level)
        case let .brightness(value): return CGFloat(value)
        case .focus, .banner: return 0
        case let .battery(notice): return CGFloat(notice.parts.first?.percent ?? 0) / 100
        }
    }

    var label: String {
        switch self {
        case let .banner(notice): return notice.title
        case let .focus(notice): return notice.label
        case .volume: return "系统音量"
        case .brightness: return "屏幕亮度"
        case let .battery(notice): return notice.device.name + " " + notice.kind.rawValue
        }
    }

    var percentage: Int? {
        if case let .volume(volume) = self, volume.muted { return nil }
        return Int((level*100).rounded())
    }

    var valueText: String {
        percentage.map { "\($0)%" } ?? "静音"
    }

    var icon: String {
        switch self {
        case let .volume(volume):
            if volume.muted { return "speaker.slash.fill" }
            if volume.level == 0 { return "speaker.fill" }
            return "speaker.wave." + String(min(3,max(1,Int(ceil(volume.level*3))))) + ".fill"
        case .banner: return "app.dashed"
        case let .focus(notice): return notice.symbol
        case .brightness: return "sun.max.fill"
        case let .battery(notice): return notice.device.symbol(for: notice.parts.first)
        }
    }
}

struct FooterOverlay: ViewModifier {
    let event: FooterEvent?
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        // Leave the underlying lyrics mounted so their clock keeps advancing.
        content
            .modifier(ExchangePose(visibility: event == nil ? 1 : 0, x: 0,
                                   y: reduced ? 0 : -4, scale: reduced ? 1 : 0.95, reduced: reduced))
            .allowsHitTesting(event == nil)
            .accessibilityHidden(event != nil)
            .overlay {
                if let event {
                    readout(event)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .id(event.presentationID)
                        .transition(IslandMotion.Surface.footer.transition(reduced: reduced))
                }
            }
            .clipped()
            .animation(IslandMotion.exchange(IslandMotion.footerDuration, reduced: reduced),
                       value: event?.presentationID)
    }

    @ViewBuilder private func readout(_ event: FooterEvent) -> some View {
        switch event {
        case let .banner(notice): BannerReadout(notice: notice)
        case .focus:
            Label(event.label, systemImage: event.icon)
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.7)
        case let .battery(notice): BatteryReadout(notice: notice)
        case .volume, .brightness: AdjustmentReadout(event: event)
        }
    }
}

private struct BannerReadout: View {
    let notice: BannerNotice
    @State private var icon: NSImage?

    var body: some View {
        HStack(spacing: 5) {
            Group {
                if let icon { Image(nsImage: icon).resizable() }
                else { Image(systemName: "app.dashed").resizable() }
            }.scaledToFit().frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: notice.title).font(.system(size: 11, weight: .semibold))
                if !notice.preview.isEmpty {
                    Text(verbatim: notice.preview).font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }.lineLimit(1).truncationMode(.tail)
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { icon = notice.applicationIcon }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([notice.application, notice.title, notice.preview].filter { !$0.isEmpty }.joined(separator: "，"))
    }
}

private struct AdjustmentReadout: View {
    let event: FooterEvent
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        GeometryReader { bounds in
            let narrow = bounds.size.width < 130
            HStack(spacing:narrow ? 3 : 7) {
                IslandSymbol(name:event.icon).font(.system(size:12,weight:.semibold)).frame(width:narrow ? 14 : 19)
                GeometryReader { track in
                    ZStack(alignment:.leading) {
                        Capsule().fill(.white.opacity(0.22))
                        Capsule().fill(.white).frame(width:track.size.width*(revealed ? event.level : 0))
                            .animation(IslandMotion.settle(0.34,reduced:reduced),value:event.level)
                            .animation(IslandMotion.settle(0.54,reduced:reduced),value:revealed)
                    }.clipShape(Capsule())
                }.frame(height:4)
                PercentageLabel(value:event.percentage)
            }
            .padding(.horizontal,narrow ? 1 : 4)
            .frame(maxHeight:.infinity)
        }
        .foregroundStyle(.white)
        .onAppear { revealed = true }
        .accessibilityElement(children:.ignore).accessibilityLabel(event.label)
        .accessibilityValue(event.valueText)
    }
}

private struct PercentageLabel: View {
    let value: Int?
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ZStack(alignment:.trailing) {
            HStack(spacing:0) {
                // Reserve three actual digit advances so the suffix and track stay put at 100%.
                Text(verbatim:"100").hidden().overlay(alignment:.trailing) {
                    if let value { RollingNumber(value:value) }
                }.clipped()
                Text(verbatim:"%").opacity(value == nil ? 0 : 1)
            }
            if value == nil { Text("静音").transition(.opacity) }
        }
        .font(.system(size:11,weight:.semibold)).monospacedDigit()
        .lineLimit(1).fixedSize()
        .animation(IslandMotion.curve(reduced ? 0.12 : 0.18),value:value == nil)
    }
}

private struct RollingNumber: View {
    let value: Int
    @State private var shown: Int
    @State private var descending = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    init(value: Int) {
        self.value = value
        _shown = State(initialValue:value)
    }

    var body: some View {
        Text(verbatim:String(shown))
            .contentTransition(reduced ? .opacity : .numericText(countsDown:descending))
            .onChange(of:value) { next in
                withAnimation(IslandMotion.settle(0.32,reduced:reduced)) {
                    descending = next < shown
                    shown = next
                }
            }
    }
}

import AppKit
import SwiftUI

private struct CompactLyricContent: View {
    @ObservedObject var model: IslandModel
    let running: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let song = model.departingCompactSong ?? model.song
        let showLyrics = model.keepsCompactLyrics && song?.playing == true
        GeometryReader { bounds in
            let height = stripHeight(width: bounds.size.width - 18)
            LyricStrip(song: song, lyrics: model.lyrics, visible: running && showLyrics,
                       renderer: model.lyricRenderer, showsStatus: false)
                .frame(height: height)
                .animation(IslandMotion.exchange(IslandMotion.resizeDuration, reduced: reduced), value: height)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(showLyrics ? 1 : 0)
                .modifier(FooterOverlay(event: model.footerEvent))
                .padding(.horizontal, 9).padding(.bottom, 3)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .clipped()
    }

    private func stripHeight(width: CGFloat) -> CGFloat? {
        if case let .battery(notice) = model.footerEvent {
            return BatteryReadout.contentHeight(parts: notice.parts.count, width: width)
        }
        return (model.departingCompactSong ?? model.song)?.playing == true ? nil : 26
    }
}

// Only the bottom corners are rounded. The straight top edge overlaps the
// canvas all the way to the start of its corner, including on rapid reversals.
private final class StripBacking: NSView {
    var radius: CGFloat = 10

    override func draw(_ dirtyRect: NSRect) {
        var shape = bounds
        shape.size.height += radius
        NSColor.black.setFill()
        NSBezierPath(roundedRect: shape, xRadius: radius, yRadius: radius).fill()
    }
}

// A separate, mouse-transparent surface keeps the original island's hit area intact.
// Its top few pixels sit behind the crown to join the two black shapes.
final class CompactLyricsPanel: NSPanel {
    private let model: IslandModel
    private var host: NSHostingView<CompactLyricContent>?
    private var rendering = false
    private let backing = StripBacking()
    private var rowHeight: CGFloat = 0

    init(model: IslandModel) {
        self.model = model
        super.init(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        contentView = backing
        ignoresMouseEvents = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func hide(below body: NSPanel) {
        if rendering {
            rendering = false
            host?.rootView = CompactLyricContent(model: model, running: false)
            body.removeChildWindow(self)
            orderOut(nil)
        }
        if !model.keepsCompactLyrics && model.footerEvent == nil {
            host?.removeFromSuperview()
            host = nil
        }
    }

    func present(below body: NSPanel, height: CGFloat, expansion: CGFloat,
                 fullHeight: CGFloat, compactWidth: CGFloat) {
        guard height > 0.5, body.isVisible else {
            hide(below: body)
            return
        }
        let frame = body.frame
        let radius = min(frame.height / 2, 10 + 14 * expansion)
        let bounds = NSRect(x: frame.minX + 7, y: frame.minY - height,
                            width: frame.width - 14, height: height + radius)
        if self.frame != bounds { setFrame(bounds, display: false) }
        backing.radius = radius
        backing.needsDisplay = true
        if !rendering {
            let view = CompactLyricContent(model: model, running: true)
            if let host { host.rootView = view } else {
                let hosting = NSHostingView(rootView: view)
                hosting.sizingOptions = []
                backing.addSubview(hosting)
                host = hosting
            }
        }
        // Move the row with the bottom edge. A stable viewport avoids relaying
        // out long or bilingual lines on every frame of the expansion.
        if fullHeight > 0 { rowHeight = fullHeight }
        let width = min(bounds.width, compactWidth - 14)
        let visible = IslandMotion.fade(height / max(1, rowHeight))
        let handoff = IslandMotion.fade((expansion - 0.28) / 0.34)
        let inset = min((bounds.width - width) / 2, 7 * expansion)
        host?.frame = NSRect(x: inset, y: 0, width: width, height: max(rowHeight, height))
        host?.alphaValue = visible * (1 - handoff)
        if !rendering {
            rendering = true
            level = body.level
            body.addChildWindow(self, ordered: .below)
        }
    }
}

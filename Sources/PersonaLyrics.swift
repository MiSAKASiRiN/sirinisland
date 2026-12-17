import AppKit

enum PersonaMusic {
    private static let marker = try! NSRegularExpression(
        pattern: #"(?i)(?<![a-z0-9])(?:persona|ペルソナ|女神[异異][闻聞][录錄]?)\s*5(?![0-9])|(?<![a-z0-9])p5(?:r|s|t|x|d)?(?![a-z0-9])"#)
    private static let lynSongs: Set<String> = [
        "last surprise", "life will change", "rivers in the desert", "beneath the mask",
        "wake up get up get out there", "the whims of fate", "break in to break out",
        "dark sun", "infinity", "autonomy", "colors flying high", "take over", "i believe",
        "throw away your mask", "no more what ifs", "you are stronger", "daredevil",
        "what you wish for", "counter strike", "axe to grind", "last surprise scramble",
        "星と僕らと", "僕らの光", "願いへ", "towards a dream"
    ]

    static func matches(title: String, artist: String, album: String) -> Bool {
        let metadata = "\(album) \(title) \(artist)".precomposedStringWithCompatibilityMapping
        if marker.firstMatch(in: metadata, range: NSRange(metadata.startIndex..., in: metadata)) != nil {
            return true
        }
        guard artist.lowercased().split(whereSeparator: { !$0.isLetter }).contains("lyn") else { return false }
        let base = title.prefix { !"(（[~〜～-–—".contains($0) }
        let key = base.lowercased().split(whereSeparator: { !$0.isLetter }).joined(separator: " ")
        return lynSongs.contains(key)
    }
}

// One paper cutout per grapheme. The index spans the whole row, so splitting a
// word into timed syllables does not reshuffle its letters.
struct PersonaScrap {
    let seed: Int
    let font: NSFont
    var dark: Bool { seed % 3 == 0 }

    init(_ character: Character, index: Int) {
        seed = (index * 37 + Int(character.unicodeScalars.first!.value) * 13) % 997
        if !character.isASCII {
            font = .systemFont(ofSize: 12, weight: seed.isMultiple(of: 2) ? .heavy : .bold)
        } else {
            let styles = ["", "Georgia-Bold", "HelveticaNeue-CondensedBlack", "TimesNewRomanPS-BoldItalicMT"]
            let style = character == "f" ? 0 : seed % styles.count
            font = style == 0 ? .systemFont(ofSize: 13, weight: .black)
                : NSFont(name: styles[style], size: style == 2 ? 14 : 13) ?? .boldSystemFont(ofSize: 13)
        }
    }

    func layer(ink: CALayer, x: CGFloat, y: CGFloat, width: CGFloat, reduced: Bool) -> CALayer {
        // Keep the letter and paper together under the normal karaoke mask and emphasis transforms.
        let wrapper = CALayer()
        wrapper.frame = CGRect(x: x, y: y, width: width, height: 17)
        let paper = CAShapeLayer()
        paper.frame = wrapper.bounds
        paper.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(seed % 15 - 7) * .pi / 180))
        paper.fillColor = (dark ? NSColor.black : NSColor.white).cgColor
        if dark {
            paper.strokeColor = NSColor.white.cgColor
            paper.lineWidth = 0.65
        }
        func outline(_ a: CGFloat, _ b: CGFloat) -> CGPath {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: 0.6 + a))
            path.addLine(to: CGPoint(x: width - b * 0.6, y: 0.6))
            path.addLine(to: CGPoint(x: width, y: 16.4 - b))
            path.addLine(to: CGPoint(x: a * 0.6, y: 16.4))
            path.closeSubpath()
            return path
        }
        paper.path = outline(1, 1)
        if !reduced {
            let flutter = CABasicAnimation(keyPath: "path")
            flutter.fromValue = outline(0, 2)
            flutter.toValue = outline(2, 0)
            flutter.duration = 0.78 + Double(seed % 5) * 0.08
            flutter.timeOffset = Double(seed % 17) / 10
            flutter.autoreverses = true
            flutter.repeatCount = .infinity
            flutter.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            // Both the muted and highlighted copies share the song clock.
            flutter.beginTime = 0.000001
            paper.add(flutter, forKey: "corners")
        }
        ink.position = CGPoint(x: width / 2, y: 8.5)
        paper.addSublayer(ink)
        wrapper.addSublayer(paper)
        return wrapper
    }
}

import AppKit

enum PersonaLyricStyle: String {
    case standard, pixel, television, collage

    private static let p3 = try! NSRegularExpression(
        pattern: #"(?i)(?<![a-z0-9])(?:persona|ペルソナ|女神[异異][闻聞][录錄]?)\s*3(?![0-9])|(?<![a-z0-9])p3(?:re?|p|d|fes|m|reload)?(?![a-z0-9])"#)
    private static let p4 = try! NSRegularExpression(
        pattern: #"(?i)(?<![a-z0-9])(?:persona|ペルソナ|女神[异異][闻聞][录錄]?)\s*4(?![0-9])|(?<![a-z0-9])p4(?:g|ga|au?|u2?|d|dan|r|revival)?(?![a-z0-9])"#)
    private static let p5 = try! NSRegularExpression(
        pattern: #"(?i)(?<![a-z0-9])(?:persona|ペルソナ|女神[异異][闻聞][录錄]?)\s*5(?![0-9])|(?<![a-z0-9])p5(?:r|s|t|x|d)?(?![a-z0-9])"#)
    private static let lynSongs: Set<String> = [
        "last surprise", "life will change", "rivers in the desert", "beneath the mask",
        "wake up get up get out there", "the whims of fate", "break in to break out",
        "dark sun", "infinity", "autonomy", "colors flying high", "take over", "i believe",
        "throw away your mask", "no more what ifs", "you are stronger", "daredevil",
        "what you wish for", "counter strike", "axe to grind", "last surprise scramble",
        "星と僕らと", "僕らの光", "願いへ", "towards a dream"
    ]

    private static let p3Songs: Set<String> = [
        "burn my dread", "mass destruction", "when the moon s reaching out stars",
        "when the moons reaching out stars", "want to be close", "changing seasons",
        "deep breath deep breath", "deep breath", "joy", "memories of you", "キミの記憶",
        "君の記憶", "brand new days", "heartful cry",
        "soul phrase", "a way of life", "wiping all out", "time", "sun",
        "full moon full life", "color your night", "it s going down now", "its going down now",
        "don t", "disconnected", "our moment"
    ]
    private static let p3Artists = [
        "lotus juice", "azumi takahashi", "高橋あず美", "yumi kawamura", "川村ゆみ",
        "mayumi fujita", "藤田真由美", "shoji meguro", "目黒将司", "atlus sound team", "atlus game music"
    ]

    private static let p4Songs: Set<String> = [
        "pursuing my true self", "signs of love", "your affection", "heartbeat heartbreak",
        "heartbeat heart break", "reach out to the truth", "heaven", "never more", "nevermore",
        "shadow world", "time to make history", "true story", "snowflakes", "key plus words",
        "sky s the limit", "beauty of destiny", "dazzling smile", "next chance to move on",
        "dance", "backside of the tv", "calystegia", "break out of", "now i know",
        "today", "like a dream come true", "i ll face myself", "the almighty",
        "specialist", "new world fool", "the fog", "breakin through", "breaking through"
    ]
    private static let p4Artists = [
        "shihoko hirata", "hirata shihoko", "平田志穂子", "平田志穗子", "rise kujikawa", "久慈川りせ",
        "lotus juice", "rie kugimiya", "釘宮理恵", "shoji meguro", "目黒将司", "atlus sound team", "atlus game music"
    ]

    static func resolve(title: String, artist: String, album: String) -> Self {
        let metadata = "\(album) \(title) \(artist)".precomposedStringWithCompatibilityMapping
        let range = NSRange(metadata.startIndex..., in: metadata)
        if p5.firstMatch(in: metadata, range: range) != nil { return .collage }
        if p4.firstMatch(in: metadata, range: range) != nil { return .television }
        if p3.firstMatch(in: metadata, range: range) != nil { return .pixel }

        // Untagged singles need a title AND a matching performer. Common names
        // such as “Time” must not change unrelated tracks.
        let base = title.prefix { !"(（[~〜～-–—".contains($0) }
        let key = base.lowercased().split(whereSeparator: { !$0.isLetter }).joined(separator: " ")
        let credit = artist.lowercased().precomposedStringWithCompatibilityMapping
        if lynSongs.contains(key), credit.split(whereSeparator: { !$0.isLetter }).contains("lyn") { return .collage }
        if p4Songs.contains(key), p4Artists.contains(where: credit.contains) { return .television }
        if p3Songs.contains(key), p3Artists.contains(where: credit.contains) { return .pixel }
        return .standard
    }
}

// Create private faces directly from the same bundled files WebKit uses.
// No font registration or changes to the user's installed fonts.
enum PersonaFonts {
    private static func load(_ name: String, _ size: CGFloat) -> NSFont {
        guard let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "LyricRenderer"),
              let data = CGDataProvider(url: url as CFURL), let font = CGFont(data) else {
            NSLog("SirinIsland could not load bundled font %@", name)
            return .boldSystemFont(ofSize: size)
        }
        return CTFontCreateWithGraphicsFont(font, size, nil, nil) as NSFont
    }

    static let pixel = load("fusion-pixel-12px-proportional-ja", 12)
    static let rounded = load("MPLUSRounded1c-Black", 14)
    static let paperCJK = rounded.withSize(12)
    static let paperFaces = [
        rounded.withSize(13), load("PatuaOne-Regular", 13),
        load("Anton-Regular", 14), load("CreteRound-Italic", 13)
    ]
}

// One paper cutout per grapheme. The index spans the whole row, so splitting a
// word into timed syllables does not reshuffle its letters.
struct PersonaScrap {
    static let red = NSColor(srgbRed: 1, green: 42 / 255, blue: 63 / 255, alpha: 1)
    let seed: Int
    let font: NSFont
    var dark: Bool { seed % 3 == 0 }

    init(_ character: Character, index: Int) {
        seed = (index * 37 + Int(character.unicodeScalars.first!.value) * 13) % 997
        if !character.isASCII {
            font = PersonaFonts.paperCJK
        } else {
            let faces = PersonaFonts.paperFaces
            font = faces[character == "f" ? 0 : seed % faces.count]
        }
    }

    func layer(ink: CALayer, x: CGFloat, y: CGFloat, width: CGFloat, highlighted: Bool, reduced: Bool) -> CALayer {
        // Keep the letter and paper together under the normal karaoke mask and emphasis transforms.
        let wrapper = CALayer()
        wrapper.frame = CGRect(x: x, y: y, width: width, height: 17)
        let paper = CAShapeLayer()
        paper.frame = wrapper.bounds
        paper.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(seed % 15 - 7) * .pi / 180))
        let accent = highlighted ? Self.red : NSColor.white
        paper.fillColor = (dark ? NSColor.black : accent).cgColor
        if dark {
            paper.strokeColor = accent.cgColor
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

// Main-line ink only. Keep the existing song clock, word masks, and annotation layers.
enum PersonaTV {
    private static let yellow = NSColor(srgbRed: 1, green: 230 / 255, blue: 0, alpha: 1)
    private static let red = NSColor(srgbRed: 1, green: 0.14, blue: 0.27, alpha: 1)
    private static let blue = NSColor(srgbRed: 0, green: 0.69, blue: 1, alpha: 1)

    static func draw(_ line: CTLine, in context: CGContext, highlighted: Bool) {
        let baseline = context.textPosition
        // Shear about the middle of the cap height so the advance stays unchanged.
        context.textMatrix = CGAffineTransform(a: 1, b: 0, c: tan(.pi / 30), d: 1, tx: 0, ty: 0)
        context.setFillColor((highlighted ? yellow : NSColor.white).cgColor)
        let origin = CGPoint(x: baseline.x - 0.5, y: baseline.y)
        context.textPosition = origin
        context.setLineWidth(0.85)
        context.setLineJoin(.round)
        context.setStrokeColor(NSColor.black.cgColor)
        context.setTextDrawingMode(.fillStroke)
        CTLineDraw(line, context)
        // Refill the inside half of the outline, especially on dense kanji.
        context.setTextDrawingMode(.fill)
        context.textPosition = origin
        CTLineDraw(line, context)
    }

    // Slide the two tints together to keep their combined width and brightness
    // steady. The foreground and its karaoke mask never move with them.
    static func edged(_ ink: CALayer, start: Double, duration: Double, moving: Bool) -> CALayer {
        guard let image = ink.contents else { return ink }
        let wrapper = CALayer()
        wrapper.frame = ink.frame
        let edges = CALayer()
        edges.frame = wrapper.bounds
        wrapper.addSublayer(edges)
        for (color, x) in [(red, -1.8), (blue, 1.8)] {
            let tint = CALayer()
            tint.frame = edges.bounds.offsetBy(dx: x, dy: -0.5)
            tint.backgroundColor = color.cgColor
            let mask = CALayer()
            mask.frame = tint.bounds
            mask.contentsScale = ink.contentsScale
            mask.contents = image
            tint.mask = mask
            edges.addSublayer(tint)
        }
        ink.frame = wrapper.bounds
        wrapper.addSublayer(ink)
        if moving {
            // Mirror the 90 ms samples in WebLyrics/persona-lyrics.ts.
            let drift = CAKeyframeAnimation(keyPath: "transform.translation.x")
            drift.values = [0, -1.1, 1.1, -0.75, 0.55, 0, 0]
            drift.keyTimes = [0, 0.05, 0.10, 0.15, 0.20, 0.25, 1]
            drift.beginTime = max(0.000001, start + min(0.4, duration * 0.2))
            drift.duration = 1.8
            drift.repeatCount = Float(max(1, ceil((duration - 0.85) / 1.8)))
            drift.isRemovedOnCompletion = false
            edges.add(drift, forKey: "edgeDrift")
        }
        return wrapper
    }
}

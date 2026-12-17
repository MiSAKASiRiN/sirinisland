// Preserve AMLL's word and emphasis elements: their masks and transforms stay
// on the parents. Only decorate leaf text in the main lyric, never readings.
const segmenter = new Intl.Segmenter(undefined, {granularity: "grapheme"});

function mainLeaves(main: HTMLElement) {
    const walker = document.createTreeWalker(main, NodeFilter.SHOW_TEXT);
    const leaves: Text[] = [];
    while (walker.nextNode()) {
        const node = walker.currentNode as Text;
        if (!node.parentElement?.closest("rt, .lyric_player_rubyWord, .lyric_player_romanWord")) leaves.push(node);
    }
    return leaves;
}

export function decorateLyrics(main: HTMLElement, words: {word: string}[]) {
    if (!main.querySelector(".scrap")) {
        let index = 0;
        for (const node of mainLeaves(main)) {
            const pieces = document.createDocumentFragment();
            for (const {segment} of segmenter.segment(node.data)) {
                const seed = (index++ * 37 + segment.codePointAt(0)! * 13) % 997;
                const piece = document.createElement("i");
                piece.textContent = segment;
                const style = seed % 3 === 0 ? "dark" : "light";
                const face = segment.codePointAt(0)! > 127 ? "cjk" : segment === "f" ? 0 : seed % 4;
                piece.className = segment.trim() ? `scrap ${style} face-${face}` : "scrap-space";
                piece.style.rotate = `${seed % 15 - 7}deg`;
                piece.style.animationDelay = `-${seed % 17 / 10}s`;
                pieces.append(piece);
            }
            node.replaceWith(pieces);
        }
    }
    const letters = main.querySelectorAll<HTMLElement>(".scrap");
    let index = 0;
    return words.map(({word}) => {
        let width = 0;
        for (const {segment} of segmenter.segment(word)) {
            width += segment.trim() ? letters[index++]?.offsetWidth ?? 0 : 7;
        }
        return width;
    });
}

const reduced = matchMedia("(prefers-reduced-motion: reduce)");

// Shift both colored edges in phase. Keep the glyph and its fill mask fixed.
const edgeSamples = [0, -1.1, 1.1, -0.75, 0.55, 0];
function edgeShift(elapsed: number) {
    if (elapsed < 0) return 0;
    const phase = (elapsed % 1800) / 90;
    const i = Math.floor(phase);
    if (i >= edgeSamples.length - 1) return 0;
    return edgeSamples[i] + (edgeSamples[i + 1] - edgeSamples[i]) * (phase - i);
}

type TimedWord = {word: string; startTime: number; endTime: number};

export function colorLyrics(main: HTMLElement, words: TimedWord[], timed: boolean,
                            style: "pixel" | "television" | "collage") {
    const tv = style === "television";
    const inkClass = tv ? "tv-ink" : "pixel-ink";
    // AMLL splits CJK and emphasized words into multiple nodes. Match the
    // original word clock by text position, skipping readings and whitespace.
    if (style === "collage") {
        // Keep both colors on the same moving scrap so the corners stay aligned.
        for (const ink of main.querySelectorAll<HTMLElement>(".scrap")) {
            ink.dataset.ink = ink.textContent!;
        }
    } else if (!main.querySelector("." + inkClass)) {
        for (const node of mainLeaves(main)) {
            if (!node.data.trim()) continue;
            const ink = document.createElement("i");
            ink.className = inkClass;
            ink.textContent = ink.dataset.ink = node.data;
            node.replaceWith(ink);
        }
    }
    const length = (text: string) => text.replace(/\s/g, "").length;
    const spans = words.filter(w => length(w.word) > 0);
    let index = 0, offset = 0;
    const parts = Array.from(main.querySelectorAll<HTMLElement>("[data-ink]"), ink => {
        const word = spans[index] ?? words[words.length - 1];
        const count = Math.max(1, length(word.word));
        const duration = Math.max(1, word.endTime - word.startTime);
        const start = word.startTime + duration * offset / count;
        const size = length(ink.dataset.ink!);
        offset += size;
        if (offset >= count) { index++; offset = 0; }
        return {ink, start, duration: duration * size / count, previous: -1,
            shift: NaN, onset: word.startTime + Math.min(400, duration * 0.2),
            cycles: Math.max(1, Math.ceil((duration - 850) / 1800))};
    });
    return (ms: number, playing: boolean) => {
        for (const part of parts) {
            const value = timed ? Math.round(Math.max(0, Math.min(1, (ms - part.start) / part.duration)) * 100) : 100;
            if (part.previous !== value) {
                part.ink.style.setProperty("--lyric-fill", value + "%");
                part.previous = value;
            }
            if (!tv) continue;
            const elapsed = ms - part.onset;
            const shift = playing && !reduced.matches && elapsed < part.cycles * 1800 ? edgeShift(elapsed) : 0;
            if (part.shift !== shift) {
                part.ink.style.setProperty("--tv-shift", shift.toFixed(2) + "px");
                part.shift = shift;
            }
        }
    };
}

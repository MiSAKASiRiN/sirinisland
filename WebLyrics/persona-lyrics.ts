// Preserve AMLL's word and emphasis elements: their masks and transforms stay
// on the parents. Only the leaf text of the primary line becomes paper.
const segmenter = new Intl.Segmenter(undefined, {granularity: "grapheme"});

export function decorateLyrics(main: HTMLElement, words: {word: string}[]) {
    if (!main.querySelector(".scrap")) {
        const walker = document.createTreeWalker(main, NodeFilter.SHOW_TEXT);
        const leaves: Text[] = [];
        while (walker.nextNode()) {
            const node = walker.currentNode as Text;
            if (!node.parentElement?.closest("rt, .lyric_player_rubyWord, .lyric_player_romanWord")) leaves.push(node);
        }
        let index = 0;
        for (const node of leaves) {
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

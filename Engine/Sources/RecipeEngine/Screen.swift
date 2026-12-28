import Foundation

/// A piece of on-screen text and how long it stayed there.
struct Shown { var text: String; var start: Double; var end: Double; var height: Double; var y: Double; var frames: Int; var votes: [String: Int] }

struct OnScreen { var title: String?; var serves: String?; var minutes: Int?; var items: [Found] = []; var steps: [Said] = [] }

enum ScreenReader {
    static func read(_ frames: [ScreenFrame], speech: [TimedText]) -> OnScreen {
        var out = OnScreen()
        let shown = settle(frames)
        guard !shown.isEmpty else { return out }
        let length = max(1, (frames.last?.time ?? 0) - (frames.first?.time ?? 0))
        let spoken = speech.map { (Set(tokens(Numbers.normalise($0.text)).map(\.l)), $0.start, $0.end) }

        var events: [(at: Double, end: Double, verb: String?, text: String, items: [Found])] = []
        for s in shown {
            let line = s.text.trimmed
            let low = line.lowercased()
            // The TikTok mark, usernames and web addresses.
            if low.contains("tiktok") || low.contains("@") || low.contains(".com") || low.range(of: "^(d ?tik|tik ?tok|capcut|follow|like|save|share|subscribe|link in bio)", options: .regularExpression) != nil { continue }
            if line.filter(\.isLetter).count < 3 { if times(tokens(Numbers.normalise(line))).isEmpty { continue } }
            // Subtitles of what is being said are already in the speech.
            let mine = Set(tokens(Numbers.normalise(line)).filter { $0.kind != .mark }.map(\.l))
            let heard = spoken.filter { $0.2 >= s.start - 3 && $0.1 <= s.end + 3 }.reduce(into: Set<String>()) { $0.formUnion($1.0) }
            let measured = ingredients(in: tokens(Numbers.normalise(line))).contains { $0.amount != nil }
            if overlap(mine, heard) >= (measured ? 0.99 : 0.75), mine.count > 1 || s.end - s.start < 2 { continue }

            if out.serves == nil { out.serves = Titles.serves(low) }
            if out.minutes == nil { out.minutes = Titles.ready(low) }
            let t = tokens(Numbers.normalise(SpeechReader.fixHearing(line == line.uppercased() ? low : line)))
            let early = s.start <= (frames.first?.time ?? 0) + 4
            if out.title == nil, early, amount(t, 0) == nil || t.count > 3 && ["ingredient", "ingredients", "minute"].contains(t[1].l), t.count >= 2, t.count <= 9, Titles.looksLikeDish(low), s.height >= (shown.filter { $0.start <= s.start + 1 }.map(\.height).max() ?? 0) * 0.8,
               t.contains(where: { $0.isAny(Titles.dishes) }) || s.end - s.start > length * 0.5 || s.start <= (frames.first?.time ?? 0) + 1 && SpeechReader.instruction(t) == nil && t.count >= 3 {
                out.title = Titles.tidy(line); continue
            }
            if s.end - s.start > length * 0.8, length > 12 { continue }
            if low.range(of: "^(ingredients|method|for the |you need|recipe|step \\d+$)", options: .regularExpression) != nil, t.count <= 4 { continue }

            if let (b, verb) = SpeechReader.instruction(t), !(Foods.find(t, 0) != nil && t.count <= 3) {
                events.append((s.start, s.end, verb, sentenceCase(Numbers.prettify(RecipeEngineText.clean(text(b)))).trimming(".,;:"), ingredients(in: b)))
                continue
            }
            let items = ingredients(in: t).filter { f in f.amount != nil || t.filter(\.isWord).count <= 4 && t.allSatisfy { x in !x.isWord || stopWords.contains(x.l) || Foods.describing.contains(x.l) || f.name.contains(x.l) || Foods.known.contains(singular(x.l)) } }
            if !items.isEmpty { events.append((s.start, s.end, nil, "", items)) }
            else if let secs = times(t).first, secs >= 10, t.count <= 8 { events.append((s.start, s.end, "time", Numbers.prettify(text(t)), [])) }
            else if t.contains(where: { $0.l.hasPrefix("°") }), t.count <= 6 { events.append((s.start, s.end, "time", Numbers.prettify(text(t)), [])) }
        }
        events.sort { $0.at < $1.at }
        out.items = events.flatMap(\.items)

        // A full list shown at once is an ingredients list, not the order of cooking.
        func inList(_ n: Int) -> Bool { events.filter { $0.verb == nil && abs($0.at - events[n].at) < 0.6 }.count >= 4 }
        var pending: [Found] = [], pendingAt = 0.0
        func flush() {
            guard !pending.isEmpty else { return }
            let names = pending.map { RecipeEngineText.phrase($0.amount?.text ?? "", $0.name) }
            let s = names.count == 1 ? names[0] : names.dropLast().joined(separator: ", ") + " and " + names.last!
            out.steps.append(Said(text: "Add " + s, start: pendingAt, verb: "add")); pending = []
        }
        for (n, e) in events.enumerated() {
            if let v = e.verb {
                if v == "time" {
                    flush()
                    if let last = out.steps.last, !last.text.lowercased().contains(e.text.lowercased()) { out.steps[out.steps.count - 1].text = last.text + (e.text.first!.isNumber ? ", " : ". ") + e.text }
                    continue
                }
                flush(); out.steps.append(Said(text: e.text, start: e.at, verb: v))
            } else if !inList(n) {
                if pending.count + e.items.count > 3 || !pending.isEmpty && e.at - pendingAt > 5 { flush() }
                if pending.isEmpty { pendingAt = e.at }
                pending += e.items
            }
        }
        flush()
        out.steps = SpeechReader.joined(out.steps)
        return out
    }

    /// Follows each line from frame to frame, and keeps the reading seen most often.
    static func settle(_ frames: [ScreenFrame]) -> [Shown] {
        var open: [Shown] = [], done: [Shown] = []
        let sorted = frames.sorted { $0.time < $1.time }
        let gap = sorted.count > 1 ? max(1.1, 2.6 * (sorted.last!.time - sorted[0].time) / Double(sorted.count - 1)) : 1.1
        for f in sorted {
            for line in rows(f.lines) {
                if let n = open.firstIndex(where: { abs($0.y - line.y) < 0.12 && closeness($0.text, line.text) > 0.72 }) {
                    open[n].end = f.time; open[n].frames += 1; open[n].votes[line.text, default: 0] += 1
                    // Animated text grows: prefer the longer reading on a tie.
                    open[n].text = open[n].votes.max { ($0.value, $0.key.count) < ($1.value, $1.key.count) }!.key
                } else {
                    open.append(Shown(text: line.text, start: f.time, end: f.time, height: line.height, y: line.y, frames: 1, votes: [line.text: 1]))
                }
            }
            done += open.filter { f.time - $0.end > gap }
            open.removeAll { f.time - $0.end > gap }
        }
        done += open
        // The same words coming back later are not a new instruction.
        var out: [Shown] = []
        for s in done.sorted(by: { ($0.start, $0.y) < ($1.start, $1.y) }) {
            if let n = out.firstIndex(where: { closeness($0.text, s.text) > 0.85 }), s.start - out[n].end < 6 || s.text.count > 12 { out[n].end = max(out[n].end, s.end); continue }
            // Text typed on letter by letter: the finished line replaces the start of it.
            if let n = out.lastIndex(where: { s.start - $0.end < 1.5 && s.text.count > $0.text.count && s.text.lowercased().hasPrefix($0.text.lowercased()) }) { out[n].text = s.text; out[n].end = s.end; continue }
            out.append(s)
        }
        return out
    }

    /// Joins wrapped lines of one text box: "50g" above "butter", or a sentence over three lines.
    static func rows(_ lines: [ScreenLine]) -> [ScreenLine] {
        var out: [ScreenLine] = []
        for l in lines.sorted(by: { ($0.y, $0.x) < ($1.y, $1.x) }) where !l.text.trimmed.isEmpty {
            if let p = out.last {
                let close = l.y - p.y < 2.1 * max(p.height, l.height) + p.height * Double(max(0, p.text.split(separator: " ").count / 6))
                let alike = min(p.height, l.height) / max(p.height, l.height, 0.0001) > 0.6
                let t = tokens(Numbers.normalise(p.text)), u = tokens(Numbers.normalise(l.text))
                let onlyAmount = amount(t, 0).map { $0.1 >= t.count } ?? false
                let bullet = u.first.map { $0.kind == .mark } ?? false
                let fresh = amount(u, 0) != nil
                let unfinished = !fresh && !bullet && (SpeechReader.instruction(t) != nil || t.last.map { stopWords.contains($0.l) || $0.l == "," } ?? false || u.first.map { stopWords.contains($0.l) } ?? false)
                    && !(SpeechReader.instruction(u) != nil && Cooking.forms[u[0].l] != nil && l.text.first!.isUppercase)
                if close, alike, onlyAmount || unfinished {
                    out[out.count - 1].text += " " + l.text
                    out[out.count - 1].height = max(p.height, l.height)
                    continue
                }
            }
            out.append(l)
        }
        return out
    }
}

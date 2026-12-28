import Foundation

struct Written { var title: String?; var serves: String?; var minutes: Int?; var items: [Found] = []; var steps: [String] = [] }

enum CaptionReader {
    private static let listHead = "(?i)^\\W*(the )?(ingredients?( list)?|you('ll| will)? need|what you('ll)? need|shopping list|what i used)\\b[^:\\n]{0,40}:?"
    private static let methodHead = "(?i)^\\W*(the )?(method|instructions?|directions?|steps|how to make( it)?|how to|preparation|what to do|recipe steps)\\b[^:\\n]{0,20}(:|$)"
    private static let stopHead = "(?i)^\\W*(macros?|nutrition(al)?|calories|per serving|notes?|tips?|storage|follow|save this|enjoy|kcal|cals)\\b"

    static func read(_ caption: String) -> Written {
        var out = Written()
        var raw = caption.replacingOccurrences(of: "\r", with: "\n")
        raw = raw.replacingOccurrences(of: "https?://\\S+|www\\.\\S+", with: "", options: .regularExpression)
        raw = raw.replacingOccurrences(of: "[#@][\\p{L}\\p{N}_.]+", with: "", options: .regularExpression)
        raw = raw.replacingOccurrences(of: "[1-9]\u{FE0F}?\u{20E3}", with: "\n1. ", options: .regularExpression)
        // Emoji and bullets often stand in for line breaks.
        raw = String(raw.map { ch -> Character in
            if "•●▪◦‣·✅✔☑➡→▶*".contains(ch) { return "\n" }
            if let u = ch.unicodeScalars.first, u.properties.isEmojiPresentation || u.value >= 0x1F000 || u.value >= 0x2600 && u.value < 0x2B60 || u.value == 0xFE0F { return "\n" }
            return ch })
        // Headings squashed into one long line.
        raw = raw.replacingOccurrences(of: "(?i)([.!?)\\s])((?:ingredients|method|instructions|directions|steps|you'?ll need)\\s*:)", with: "$1\n$2\n", options: .regularExpression)
        raw = raw.replacingOccurrences(of: "(?i)\\b(step \\d+)\\s*[:.)-]", with: "\n$1: ", options: .regularExpression)
        raw = raw.replacingOccurrences(of: "(?<=[.a-z)!])\\s+(\\d{1,2})[.)]\\s+(?=[A-Z])", with: "\n$1. ", options: .regularExpression)

        enum Part { case intro, list, method, done }
        var part = Part.intro, group: String?
        let low = raw.lowercased()
        out.serves = Titles.serves(low); out.minutes = Titles.ready(low)
        for rawLine in raw.split(separator: "\n") {
            var line = String(rawLine).trimmed.trimming("-–—")
            if line.isEmpty { continue }
            if line.range(of: listHead, options: .regularExpression) != nil, line.range(of: listHead + "\\W*$", options: .regularExpression) != nil || line.contains(":") {
                part = .list; group = nil
                guard let c = line.firstIndex(of: ":") else { continue }
                line = String(line[line.index(after: c)...]).trimmed
                if line.isEmpty { continue }
            } else if line.range(of: methodHead, options: .regularExpression) != nil, line.split(separator: " ").count < 6 || line.contains(":") {
                part = .method
                guard let c = line.firstIndex(of: ":") else { continue }
                line = String(line[line.index(after: c)...]).trimmed
                if line.isEmpty { continue }
            } else if words(line) <= 9, line.range(of: "(?i)^\\W*(serves|servings|makes|prep( time)?|cook(ing)? time|total( time)?|time|difficulty)\\b\\s*:?.*\\d", options: .regularExpression) != nil { continue
            } else if line.range(of: stopHead, options: .regularExpression) != nil, part != .intro { part = .done }
            if part == .done { continue }

            let words = line.split(separator: " ").count
            // "For the sauce:" or "Sauce:"
            if line.hasSuffix(":"), words <= 6, part != .method { group = sentenceCase(line.trimming(":")); part = .list; continue }
            if part != .method, words <= 5, line.range(of: "(?i)^for (the|your) ", options: .regularExpression) != nil, ingredients(in: tokens(Numbers.normalise(line))).allSatisfy({ $0.amount == nil }) { group = sentenceCase(line); part = .list; continue }

            let numbered = line.range(of: "^(\\(?\\d{1,2}[.):]\\s+|(?i:step) \\d+\\s*[:.)-]*\\s*)", options: .regularExpression)
            let body = numbered.map { String(line[$0.upperBound...]).trimmed } ?? line
            let t = tokens(Numbers.normalise(SpeechReader.fixHearing(body)))
            let acts = SpeechReader.instruction(t) != nil
            let startsWithAmount = amount(t, 0) != nil

            if part == .method || numbered != nil && acts || part == .list && acts && !startsWithAmount && words > 4 && Foods.find(t, 0) == nil {
                part = .method
                out.steps += split(body)
                continue
            }
            let entries = part == .list || startsWithAmount ? items(line: body, loose: part == .list) : manyItems(body)
            if !entries.isEmpty {
                if part == .intro, startsWithAmount { part = .list }
                out.items += entries.map { var e = $0; e.group = group; return e }
                continue
            }
            if part == .intro {
                if out.title == nil, words <= 14 || line.contains(where: { ".!:|".contains($0) }) {
                    let head = line.split(whereSeparator: { "!.:|(".contains($0) }).first.map(String.init) ?? line
                    let s = Titles.tidy(head)
                    if Titles.looksLikeDish(s), s.split(separator: " ").count <= 9 { out.title = s; continue }
                }
                // A caption that is just a chatty method.
                if words > 6 {
                    let said = SpeechReader.read([TimedText(body)])
                    if said.steps.count >= 2 { out.steps += said.steps.map(\.text); out.items += said.items }
                }
            }
        }
        return out
    }

    private static func words(_ s: String) -> Int { s.split(separator: " ").count }

    /// A line holding several ingredients squashed together.
    private static func manyItems(_ line: String) -> [Found] {
        let f = ingredients(in: tokens(Numbers.normalise(line)))
        return f.filter { $0.amount?.low != nil }.count >= 3 ? items(line: line, loose: true) : []
    }

    /// Reads "2 tbsp soy sauce, 1 tsp honey" or one ingredient written as a line.
    static func items(line: String, loose: Bool) -> [Found] {
        let norm = Numbers.normalise(line)
        let whole = tokens(norm)
        let found = ingredients(in: whole)
        let measured = found.filter { $0.amount != nil }.count
        // One entry: keep the writer's own words after the amount.
        if measured <= 1, found.count <= 1 || !norm.contains(",") || amount(whole, 0) != nil && !loosely(whole) {
            if let (a, k) = amount(whole, 0), k < whole.count, a.unit.flatMap({ Units.all[$0]?.kind }) != .time {
                guard let f = found.first, found.count >= 1 || loose else { return loose ? unknown(whole, a, k) : [] }
                return [Found(name: name(whole, k), key: f.key, amount: a)]
            }
            if let f = found.first, f.amount != nil, whole.count <= 12 { return found.filter { $0.amount != nil || loose } }
            if loose, let f = found.first, whole.count <= 9 {
                if found.count > 1 { return found.map { Found(name: $0.name, key: $0.key, amount: nil) } }
                return [Found(name: name(whole, 0), key: f.key, amount: nil)]
            }
            return []
        }
        return found.filter { $0.amount != nil || loose }
    }
    private static func loosely(_ t: [Tok]) -> Bool { // "2 onions, garlic, salt"
        guard let c = t.firstIndex(where: { $0.l == "," }), c + 1 < t.count else { return false }
        return Foods.match(t, c + 1) != nil && !(t[c + 1].isAny(Foods.describing))
    }
    private static func unknown(_ t: [Tok], _ a: Amount, _ k: Int) -> [Found] {
        let n = name(t, k); return n.isEmpty || n.split(separator: " ").count > 6 ? [] : [Found(name: n, key: singular(n), amount: a)]
    }
    private static func name(_ t: [Tok], _ k: Int) -> String {
        var n = text(t[k...]).trimming(".,;:-")
        if n == n.uppercased() { n = n.lowercased() }
        return n.prefix(1).lowercased() + n.dropFirst()
    }

    /// Long method lines become one step per sentence, so each fits a screen.
    static func split(_ s: String) -> [String] {
        let words = s.split(separator: " ").count
        let t = Numbers.heat(Numbers.prettify(s))
        if words <= 9 { return [sentenceCase(t.trimming(" ")).trimming(".,;")] }
        var out: [String] = []
        for piece in t.replacingOccurrences(of: "(?<=[a-z)°C])[.!]\\s+", with: "\u{1}", options: .regularExpression).split(separator: "\u{1}") {
            let p = String(piece).trimming(".,;!")
            if p.split(separator: " ").count < 4, let last = out.last { out[out.count - 1] = last + ". " + sentenceCase(p) } else if !p.isEmpty { out.append(sentenceCase(p)) }
        }
        return out
    }
}

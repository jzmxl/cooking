import Foundation

/// A word, a number or a punctuation mark.
struct Tok: Equatable {
    enum Kind { case word, number, mark }
    var s: String
    var kind: Kind
    var gap: Bool
    var l: String
    init(_ s: String, _ kind: Kind, gap: Bool = true) {
        self.s = s; self.kind = kind; self.gap = gap; self.l = s.lowercased()
    }
    var isWord: Bool { kind == .word }
    var isNumber: Bool { kind == .number }
    func isAny(_ set: Set<String>) -> Bool { set.contains(l) }
}

func tokens(_ text: String) -> [Tok] {
    var out: [Tok] = []
    let c = Array(text)
    var i = 0, gap = false
    while i < c.count {
        let ch = c[i]
        if ch.isWhitespace { gap = true; i += 1; continue }
        var j = i
        if ch.isASCII && ch.isNumber {
            while j < c.count, (c[j].isASCII && c[j].isNumber)
                    || (".,/".contains(c[j]) && j + 1 < c.count && c[j + 1].isASCII && c[j + 1].isNumber && j > i) { j += 1 }
            out.append(Tok(String(c[i..<j]).replacingOccurrences(of: ",", with: ""), .number, gap: gap))
        } else if ch.isLetter {
            while j < c.count, c[j].isLetter
                    || (("'’-".contains(c[j])) && j + 1 < c.count && c[j + 1].isLetter) { j += 1 }
            let w = String(c[i..<j]).replacingOccurrences(of: "’", with: "'")
            // Speech readers write "twenty-five" but also "stir-fry": only number words are split.
            let parts = w.split(separator: "-").map(String.init)
            if parts.count == 2, Numbers.tens[parts[0].lowercased()] != nil {
                out.append(Tok(parts[0], .word, gap: gap)); out.append(Tok(parts[1], .word))
            } else { out.append(Tok(w, .word, gap: gap)) }
        } else {
            j = i + 1
            out.append(Tok(String(ch), .mark, gap: gap))
        }
        i = j; gap = false
    }
    return out
}

func text(_ t: some Collection<Tok>) -> String {
    var s = ""
    for (n, x) in t.enumerated() { s += (n > 0 && x.gap ? " " : "") + x.s }
    return s
}

func singular(_ w: String) -> String {
    if let x = irregular[w] { return x }
    if w.count < 4 || w.hasSuffix("ss") || w.hasSuffix("us") || w.hasSuffix("is") { return w }
    if w.hasSuffix("ies") { return String(w.dropLast(3)) + "y" }
    for e in ["ches", "shes", "sses", "xes", "toes"] where w.hasSuffix(e) { return String(w.dropLast(2)) }
    return w.hasSuffix("s") ? String(w.dropLast()) : w
}
private let irregular = ["leaves": "leaf", "loaves": "loaf", "halves": "half", "knives": "knife", "cookies": "cookie",
    "brownies": "brownie", "chillies": "chilli", "chilies": "chilli", "chili": "chilli", "chile": "chilli", "hummus": "hummus",
    "molasses": "molasses", "asparagus": "asparagus", "couscous": "couscous", "swiss": "swiss", "smoothies": "smoothie",
    "veggies": "veg", "vegetables": "vegetable", "anchovies": "anchovy", "radishes": "radish", "peas": "pea", "oats": "oat",
    "eggs": "egg", "figs": "fig", "yogurt": "yoghurt", "yoghurts": "yoghurt", "yolks": "yolk", "cous": "couscous"]

func sentenceCase(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    func trimming(_ marks: String) -> String { trimmingCharacters(in: CharacterSet(charactersIn: marks + " \n\t")) }
}

/// How alike two bits of text are, 0 to 1, by the words they share.
func overlap(_ a: Set<String>, _ b: Set<String>) -> Double {
    a.isEmpty ? 0 : Double(a.intersection(b).count) / Double(a.count)
}

/// Letter-by-letter closeness, for the same on-screen words read slightly differently.
func closeness(_ a: String, _ b: String) -> Double {
    let x = Array(a.lowercased()), y = Array(b.lowercased())
    if x == y { return 1 }
    let big = max(x.count, y.count)
    if big == 0 || abs(x.count - y.count) * 3 > big { return 0 }
    var row = Array(0...y.count)
    for i in 0..<x.count {
        var diag = row[0]; row[0] = i + 1
        for j in 0..<y.count {
            let v = min(row[j + 1] + 1, row[j] + 1, diag + (x[i] == y[j] ? 0 : 1))
            diag = row[j + 1]; row[j + 1] = v
        }
    }
    return 1 - Double(row[y.count]) / Double(big)
}

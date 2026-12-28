import Foundation

struct Unit { let name: String; let kind: Kind; let size: Double
    enum Kind { case mass, volume, time, length, piece, vague } }

enum Units {
    static let all: [String: Unit] = {
        var d: [String: Unit] = [:]
        func add(_ words: String, _ name: String, _ kind: Unit.Kind, _ size: Double = 1) {
            for w in words.split(separator: " ") { d[String(w)] = Unit(name: name, kind: kind, size: size) }
        }
        add("g gr gram grams gramme grammes gm gms", "g", .mass)
        add("kg kgs kilo kilos kilogram kilograms", "kg", .mass, 1000)
        add("oz ounce ounces", "oz", .mass, 28.35)
        add("lb lbs pound pounds", "lb", .mass, 453.6)
        add("ml mls mil mils millilitre millilitres milliliter milliliters", "ml", .volume)
        add("cl", "cl", .volume, 10)
        add("l litre litres liter liters ltr", "litre", .volume, 1000)
        add("tsp tsps teaspoon teaspoons", "tsp", .volume, 5)
        add("tbsp tbsps tbs tablespoon tablespoons tblsp", "tbsp", .volume, 15)
        add("cup cups", "cup", .volume, 240)
        add("pint pints", "pint", .volume, 568)
        add("min mins minute minutes", "minute", .time, 60)
        add("sec secs second seconds", "second", .time, 1)
        add("hr hrs hour hours", "hour", .time, 3600)
        add("inch inches", "inch", .length); add("cm", "cm", .length); add("thumb thumbs", "thumb", .length)
        for w in ["clove", "slice", "tin", "can", "jar", "pack", "packet", "bunch", "sprig", "stick", "stalk", "piece", "fillet",
                  "rasher", "head", "bulb", "sheet", "scoop", "ball", "block", "bag", "bottle", "carton", "tub", "cube", "leaf",
                  "ear", "glass", "spoon", "spoonful", "sachet", "loaf", "strip", "wedge", "layer", "ladle", "square", "punnet", "drop",
                  "handful", "pinch", "knob", "splash", "drizzle", "glug", "dash", "squeeze", "dollop", "sprinkle", "sprinkling", "grind", "crack"] {
            let vague = ["handful", "pinch", "knob", "splash", "drizzle", "glug", "dash", "squeeze", "dollop", "sprinkle", "sprinkling", "grind", "crack"].contains(w)
            let many = w == "leaf" ? "leaves" : w == "loaf" ? "loaves" : w.hasSuffix("ch") || w.hasSuffix("sh") || w.hasSuffix("ss") ? w + "es" : w + "s"
            add(w + " " + many, w, vague ? .vague : .piece)
        }
        return d
    }()
    static func many(_ name: String, _ v: Double) -> String {
        if ["g", "kg", "ml", "cl", "tsp", "tbsp", "oz", "lb", "cm"].contains(name) || v <= 1 { return name }
        return name == "leaf" ? "leaves" : name == "loaf" ? "loaves"
            : name.hasSuffix("ch") || name.hasSuffix("sh") || name.hasSuffix("ss") ? name + "es" : name + "s"
    }
    static let sizes: Set<String> = ["heaped", "heaping", "level", "good", "big", "large", "small", "medium", "medium-sized", "generous", "little",
                                     "tiny", "scant", "whole", "huge", "decent", "nice", "rounded", "full", "more", "further"]
}

enum Numbers {
    static let ones: [String: Double] = ["zero": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
        "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17,
        "eighteen": 18, "nineteen": 19]
    static let tens: [String: Double] = ["twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90]

    static func value(_ s: String) -> Double? {
        let p = s.split(separator: "/")
        if p.count == 2, let a = Double(p[0]), let b = Double(p[1]), b > 0 { return a / b }
        return Double(s)
    }

    /// Reads "two hundred and fifty", "twenty five", "a hundred".
    private static func words(_ t: [Tok], _ i: Int) -> (Double, Int)? {
        var k = i, total = 0.0, found = false
        func w(_ n: Int) -> String { n < t.count ? t[n].l : "" }
        if w(k) == "a", w(k + 1) == "hundred" { total = 100; k += 2; found = true }
        else {
            if let v = tens[w(k)] { total = v; k += 1; found = true; if let o = ones[w(k)], o > 0, o < 10 { total += o; k += 1 } }
            else if let v = ones[w(k)] { total = v; k += 1; found = true }
            if found, w(k) == "hundred" { total *= 100; k += 1 }
        }
        guard found else { return nil }
        if total >= 100, total.truncatingRemainder(dividingBy: 100) == 0 {
            let m = w(k) == "and" ? k + 1 : k
            if let v = tens[w(m)] { total += v; k = m + 1; if let o = ones[w(k)], o > 0, o < 10 { total += o; k += 1 } }
            else if let v = ones[w(m)], v > 0 { total += v; k = m + 1 }
        }
        return (total, k)
    }

    private static let fractions: [(String, Double)] = [("½", 1/2), ("¼", 1/4), ("¾", 3/4), ("⅓", 1/3), ("⅔", 2/3), ("⅛", 1/8), ("⅕", 1/5), ("⅜", 3/8), ("⅝", 5/8), ("⅞", 7/8)]
    private static let fractionText: [String: String] = ["½": "1/2", "¼": "1/4", "¾": "3/4", "⅓": "1/3", "⅔": "2/3", "⅛": "1/8", "⅕": "1/5", "⅜": "3/8", "⅝": "5/8", "⅞": "7/8"]

    static func plain(_ v: Double) -> String {
        if v == v.rounded() { return String(Int(v)) }
        for (s, f) in fractions where abs(v - v.rounded(.down) - f) < 0.02 {
            let whole = Int(v.rounded(.down)); return (whole > 0 ? "\(whole) " : "") + fractionText[s]!
        }
        return String(format: "%g", (v * 100).rounded() / 100)
    }
    static func pretty(_ v: Double, decimal: Bool = false) -> String {
        if v == v.rounded() { return String(Int(v)) }
        if !decimal { for (s, f) in fractions where abs(v - v.rounded(.down) - f) < 0.02 {
            let whole = Int(v.rounded(.down)); return (whole > 0 ? "\(whole)" : "") + s } }
        return String(format: "%g", (v * 100).rounded() / 100)
    }
    /// "1 1/2 tsp" to "1½ tsp" for showing.
    static func prettify(_ s: String) -> String {
        var s = s
        for (a, b) in fractionText { s = s.replacingOccurrences(of: "(?<![0-9/])([0-9]+) " + b + "(?![0-9])", with: "$1" + a, options: .regularExpression)
            s = s.replacingOccurrences(of: "(?<![0-9/])" + b + "(?![0-9/])", with: a, options: .regularExpression) }
        return s
    }

    /// Writes oven heat one way: "350F" to "350°F (175°C)".
    static func heat(_ s: String) -> String {
        var s = s.replacingOccurrences(of: "\\b([12]\\d{2}) ?(?:°|º|degrees)? ?C\\b", with: "$1°C", options: .regularExpression)
        if let r = s.range(of: "\\b[2-5]\\d{2} ?(°|º|degrees)? ?F\\b", options: .regularExpression), !s.contains("°C"), let v = Double(s[r].prefix(3)) {
            let c: Double = (v - 32) * 5 / 9
            let near = Int((c / 5).rounded()) * 5
            s.replaceSubrange(r, with: "\(Int(v))°F (\(near)°C)")
        }
        return s
    }

    /// Turns spoken amounts into figures: "two hundred grams" to "200 g", "half an hour" to "30 minutes".
    static func normalise(_ raw: String) -> String {
        var s = raw
        for (a, b) in fractionText { s = s.replacingOccurrences(of: a, with: " " + b) }
        s = s.replacingOccurrences(of: "⁄", with: "/").replacingOccurrences(of: "×", with: "x").replacingOccurrences(of: "º", with: "°")
        s = s.replacingOccurrences(of: "([0-9])\\s*[–—]\\s*([0-9])", with: "$1-$2", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\s+[–—-]\\s+", with: ", ", options: .regularExpression)
        let t = tokens(s)
        var o: [Tok] = []
        var i = 0
        func l(_ n: Int) -> String { n >= 0 && n < t.count ? t[n].l : "" }
        func unit(_ n: Int) -> Unit? { n < t.count && t[n].isWord ? Units.all[t[n].l] : nil }
        /// The word an amount is about, skipping "large" and the like.
        func about(_ n: Int) -> Int { var n = n; while n < t.count, t[n].isAny(Units.sizes) || Foods.describing.contains(l(n)) { n += 1 }; return n }
        func countable(_ n: Int) -> Bool {
            let m = about(n)
            return unit(m) != nil || Foods.match(t, m) != nil || ["degrees", "degree", "of"].contains(l(m)) && l(m) != "of"
                || (["to", "or"].contains(l(n)) && (words(t, n + 1) != nil || (n + 1 < t.count && t[n + 1].isNumber)))
        }
        func put(_ v: Double, _ gap: Bool) { for (n, p) in plain(v).split(separator: " ").enumerated() { o.append(Tok(String(p), .number, gap: n > 0 || gap)) } }
        while i < t.count {
            let x = t[i], gap = x.gap
            // "and a half" after an amount already written: "a cup and a half", "one and a half".
            if x.l == "and", l(i + 1) == "a", ["half", "quarter"].contains(l(i + 2)) {
                let add = l(i + 2) == "half" ? 0.5 : 0.25
                let at = o.indices.last { o[$0].isNumber }
                if let at, at >= o.count - 2, let v = value(o[at].s), at == o.count - 1 || Units.all[o[at + 1].l] != nil {
                    let tail = Array(o[(at + 1)...]); let g = o[at].gap
                    o.removeSubrange(at...); put(v + add, g); o += tail; i += 3; continue
                }
            }
            if x.isWord {
                // Halves and quarters.
                var frac: (Double, Int)?
                switch x.l {
                case "half": frac = (0.5, i + 1)
                case "quarter": frac = (0.25, i + 1)
                case "third": frac = l(i + 1) == "of" ? (1.0 / 3, i + 1) : nil
                case "a" where ["half", "quarter", "third"].contains(l(i + 1)): frac = (["half": 0.5, "quarter": 0.25, "third": 1.0 / 3][l(i + 1)]!, i + 2)
                case "three" where l(i + 1) == "quarters": frac = (0.75, i + 2)
                case "two" where l(i + 1) == "thirds": frac = (2.0 / 3, i + 2)
                default: break
                }
                if var (v, k) = frac {
                    if l(k) == "of" { k += 1 }
                    let article = l(k) == "a" || l(k) == "an"
                    if article { k += 1 }
                    if let u = unit(about(k)), article || u.kind != .piece {
                        if u.kind == .time, u.name == "hour" { v *= 60; put(v, gap); o.append(Tok("minutes", .word)); i = about(k) + 1; continue }
                        put(v, gap); i = k; continue
                    }
                    if Foods.match(t, about(k)) != nil, article || l(i - 1) != "the" { put(v, gap); i = k; continue }
                }
                if ["a", "an"].contains(x.l) {
                    var k = i + 1
                    if l(k) == "couple" { k += l(k + 1) == "of" ? 2 : 1
                        if countable(k) { put(2, gap); i = k; continue } }
                    if words(t, i) != nil, l(i + 1) == "hundred" { let (v, n) = words(t, i)!; put(v, gap); i = n; continue }
                    if let u = unit(about(i + 1)), u.kind != .vague, u.kind != .piece || l(about(i + 1) + 1) == "of", l(i - 1) != "for" || u.kind == .time || u.kind == .volume,
                       !(l(i + 1) == "little" || l(i + 1) == "good") {
                        put(1, gap); i += 1; continue
                    }
                }
                if x.l == "couple", l(i + 1) == "of", countable(i + 2) { put(2, gap); i += 2; continue }
                if let (v, k) = words(t, i), v >= 20 || countable(k) || l(k) == "" && v >= 10 {
                    put(v, gap); i = k; continue
                }
            }
            // Tidy the unit straight after a number.
            if let last = o.last, last.isNumber, x.isWord, let u = Units.all[x.l], !(x.l == "l" && false) {
                let v = value(last.s) ?? 1
                let whole = o.count > 1 && o[o.count - 2].isNumber ? 2 : v
                if u.kind == .time { o.append(Tok(Units.many(u.name, whole), .word)); i += 1; continue }
                if u.kind == .mass || u.kind == .volume { o.append(Tok(Units.many(u.name, whole), .word)); i += 1; continue }
            }
            // Oven heat.
            if let last = o.last, last.isNumber, let v = value(last.s), v >= 60 || x.l == "degrees" {
                var k = i, seen = false
                if ["degrees", "degree", "°", "deg"].contains(x.l) { k += 1; seen = true }
                var f = false, c = false
                if ["c", "celsius", "centigrade"].contains(l(k)) { c = true; k += 1 }
                else if ["f", "fahrenheit"].contains(l(k)) { f = true; k += 1 }
                if seen || c || f {
                    if !c && !f { f = v > 260 }
                    if f { let cc = Int((((v - 32) * 5 / 9) / 5).rounded() * 5); o.append(Tok("°F (\(cc)°C)", .mark, gap: false)) }
                    else { o.append(Tok("°C", .mark, gap: false)) }
                    i = k; continue
                }
            }
            o.append(x); i += 1
        }
        return text(o).replacingOccurrences(of: "([0-9]+ [0-9]/[0-9]+) (hour|cup|pint|litre|minute)\\b", with: "$1 $2s", options: .regularExpression)
    }
}

/// An amount such as "50 g", "2 x 400 g tins" or "a pinch".
struct Amount: Equatable {
    var text: String
    var low: Double?
    var high: Double?
    var unit: String?
    /// In grams or millilitres when it can be, so two ways of saying the same amount match.
    var size: Double? { guard let low else { return nil }
        guard let unit, let u = Units.all[unit], u.kind == .mass || u.kind == .volume else { return low }
        return low * u.size }
    func agrees(_ o: Amount) -> Bool {
        guard let a = size, let b = o.size else { return true }
        let ku = unit.flatMap { Units.all[$0]?.kind }, kv = o.unit.flatMap { Units.all[$0]?.kind }
        if ku != kv { return true }
        return abs(a - b) <= 0.06 * max(a, b) || (high ?? low!) >= (o.low ?? 0) && (o.high ?? o.low!) >= low! && unit == o.unit
    }
}

/// Reads an amount starting at `i`. Expects text that has been through `Numbers.normalise`.
func amount(_ t: [Tok], _ i: Int) -> (Amount, Int)? {
    func l(_ n: Int) -> String { n >= 0 && n < t.count ? t[n].l : "" }
    func num(_ n: Int) -> (Double, Int)? {
        guard n < t.count, t[n].isNumber, let v = Numbers.value(t[n].s) else { return nil }
        if n + 1 < t.count, t[n + 1].isNumber, t[n + 1].s.contains("/"), !t[n].s.contains("/"), let f = Numbers.value(t[n + 1].s) { return (v + f, n + 2) }
        return (v, n + 1)
    }
    func end(_ n: Int) -> Int { l(n) == "of" ? n + 1 : n }
    if ["a", "an", "some", "couple", "few"].contains(l(i)) || Units.all[l(i)]?.kind == .vague && (l(i + 1) == "of" || i == 0 && Foods.find(t, i + 1) != nil) {
        var k = i
        while ["a", "an", "some", "good", "big", "small", "little", "generous", "tiny", "nice", "few", "couple", "of", "large", "huge", "wee", "very"].contains(l(k)) { k += 1 }
        if let u = Units.all[l(k)], u.kind == .vague {
            let words = t[i...k].filter { !["some", "nice"].contains($0.l) }.map(\.l).joined(separator: " ")
            return (Amount(text: words.hasPrefix("a") || words.hasPrefix("few") ? words : "a " + words, unit: u.name), end(k + 1))
        }
        if l(k) == "bit", l(k + 1) == "of" || l(k + 1) == "more" { return (Amount(text: "a little", unit: nil), end(k + 1)) }
        if l(i) == "a", l(i + 1) == "little", l(i + 2) != "bit" { return (Amount(text: "a little", unit: nil), i + 2) }
        if l(i) == "a", l(i + 1) == "few" { return (Amount(text: "a few", unit: nil), i + 2) }
        return nil
    }
    guard var (low, k) = num(i) else { return nil }
    var high: Double?
    if ["-", "to", "or"].contains(l(k)), let (v, n) = num(k + 1), v > low { high = v; k = n }
    // "2 x 400 g tins", "1 400 g tin"
    let x = l(k) == "x" ? k + 1 : k
    if let (v, n) = num(x), let u = Units.all[l(n)], u.kind == .mass || u.kind == .volume {
        var m = n + 1
        var body = "\(Numbers.pretty(low)) x \(Numbers.pretty(v, decimal: true)) \(u.name)"
        if let p = Units.all[l(m)], p.kind == .piece { body += " " + Units.many(p.name, low); m += 1 }
        return (Amount(text: low == 1 ? String(body.dropFirst(4)) : body, low: low * v, unit: u.name), end(m))
    }
    if l(k) == "x", t.indices.contains(k + 1) { k += 1 }
    var size = ""
    var m = k
    while t.indices.contains(m), t[m].isAny(Units.sizes) { m += 1 }
    var name: String?
    if m < t.count, let u = Units.all[l(m)], !(u.name == "clove" && Foods.match(t, end(m + 1)) == nil && l(m + 1) != "garlic" && low < 1) {
        if m > k { size = t[k..<m].map(\.l).joined(separator: " ") + " " }
        if u.kind == .length, let p = Units.all[l(m + 1)], p.kind == .piece {
            let v = low; return (Amount(text: "\(Numbers.pretty(v)) \(u.name) \(p.name)", low: v, unit: u.name), end(m + 2))
        }
        name = u.name; k = m + 1
        if u.kind == .length, Foods.find(t, end(k)) == nil { return nil }
    }
    // "400 g tin of tomatoes", "50 g (2 oz)"
    var tail = ""
    if let name, let u = Units.all[name], u.kind == .mass || u.kind == .volume, let p = Units.all[l(k)], p.kind == .piece, p.name != "leaf" {
        tail = " " + p.name; k += 1
    }
    let metric = name.flatMap { Units.all[$0]?.kind } == .mass
    var s = Numbers.pretty(low, decimal: metric)
    if let high { s += " to " + Numbers.pretty(high, decimal: metric) }
    if let name { s += " " + size + Units.many(name, high ?? low) + tail }
    return (Amount(text: s, low: low, high: high, unit: name), end(k))
}

/// Cooking times in a line, lower end of any range, in seconds.
func times(_ t: [Tok]) -> [Int] {
    var out: [Int] = [], i = 0
    while i < t.count {
        if t[i].isNumber, let (a, k) = amount(t, i), let u = a.unit.flatMap({ Units.all[$0] }), u.kind == .time, let low = a.low {
            var s = low * u.size, end = k
            // "1 hour 20 minutes"
            let m = k < t.count && t[k].l == "and" ? k + 1 : k
            if u.name != "second", m < t.count, t[m].isNumber, let (b, n) = amount(t, m), let v = b.unit.flatMap({ Units.all[$0] }), v.kind == .time, v.size < u.size, let q = b.low {
                s += q * v.size; end = n
            }
            if s >= 5 { out.append(Int(s)) }
            i = end
        } else { i += 1 }
    }
    return out
}

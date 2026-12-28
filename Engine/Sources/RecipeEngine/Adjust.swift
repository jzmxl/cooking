import Foundation

public struct ServingChoice: Sendable, Equatable, Hashable { public var label: String; public var factor: Double }

/// Changing the servings, and cups into grams. The saved recipe is never altered: these make an adjusted copy.
extension RecipeEngine {
    /// "2, 4, 6, 8" when the video says who it feeds; otherwise "½×, 1×, 2×, 3×".
    public static func servingChoices(_ r: Recipe) -> (title: String, choices: [ServingChoice]) {
        let first = r.serves.flatMap { s in s.split(whereSeparator: { !$0.isNumber }).first.flatMap { Int($0) } } ?? 0
        guard first > 0 else { return ("Amounts", [("½×", 0.5), ("1×", 1), ("2×", 2), ("3×", 3)].map { ServingChoice(label: $0.0, factor: $0.1) }) }
        let makes = r.serves!.lowercased().hasPrefix("makes")
        var all = makes || first > 8 ? [first / 2, first, first * 2, first * 3] : Array(Set([2, 4, 6, first])).sorted()
        all = Array(Set(all.filter { $0 > 0 })).sorted()
        return (makes ? "Makes" : "Serves", all.map { ServingChoice(label: String($0), factor: Double($0) / Double(first)) })
    }

    public static func hasCups(_ r: Recipe) -> Bool {
        r.ingredients.contains { i in tokens(i.amount.lowercased()).contains { ["cup", "cups", "oz", "lb", "stick", "sticks", "ounces", "pounds", "pound"].contains($0.l) } && Adjust.amount(i.amount, 1, true, key(i.name)) != i.amount }
    }

    public static func adjusted(_ r: Recipe, by factor: Double, metric: Bool) -> Recipe {
        guard factor != 1 || metric, factor > 0 else { return r }
        var r = r
        r.ingredients = r.ingredients.map { i in
            var i = i
            let was = i.amount
            i.amount = Adjust.amount(was, factor, metric, key(i.name))
            i.name = Adjust.plural(i.name, was, i.amount)
            return i
        }
        r.steps = r.steps.map { s in
            var s = s
            s.text = Adjust.sentence(s.text, factor, metric); s.needs = s.needs.map { Adjust.sentence($0, factor, metric) }
            return s
        }
        if factor != 1, let c = servingChoices(r).choices.first(where: { abs($0.factor - factor) < 0.001 }), let s = r.serves { r.serves = (s.lowercased().hasPrefix("makes") ? "Makes " : "Serves ") + c.label }
        return r
    }
}

enum Adjust {
    /// Grams in an American cup. Liquids are left to millilitres. Kitchen averages, so results say "about".
    private static let cup: [(String, Double)] = [
        ("icing sugar", 120), ("powdered sugar", 120), ("brown sugar", 210), ("sugar", 200), ("almond flour", 100), ("coconut flour", 110), ("cornflour", 125), ("cornstarch", 125), ("flour", 125), ("cocoa powder", 90), ("cocoa", 90),
        ("peanut butter", 255), ("butter", 227), ("cooked rice", 180), ("rice", 190), ("oat", 90), ("couscous", 175), ("quinoa", 175), ("orzo", 200), ("macaroni", 115), ("penne", 95), ("pasta", 100), ("lentil", 195), ("chickpea", 165), ("bean", 175),
        ("panko", 55), ("panko breadcrumb", 55), ("breadcrumb", 105), ("cream cheese", 230), ("cottage cheese", 225), ("ricotta", 245), ("mascarpone", 230), ("parmesan", 90), ("feta", 145), ("mozzarella", 113), ("cheddar", 113), ("cheese", 113),
        ("greek yoghurt", 245), ("yoghurt", 245), ("sour cream", 240), ("honey", 340), ("maple syrup", 320), ("syrup", 330), ("mayonnaise", 225), ("mayo", 225), ("chocolate chip", 170), ("chocolate", 170), ("raisin", 150), ("sultana", 150),
        ("desiccated coconut", 85), ("almond", 140), ("cashew", 140), ("walnut", 115), ("pecan", 110), ("peanut", 145), ("pistachio", 125), ("spinach", 30), ("pea", 145), ("sweetcorn", 165), ("corn", 165), ("onion", 150), ("mushroom", 90),
        ("tomato", 180), ("carrot", 120), ("broccoli", 90), ("blueberry", 150), ("strawberry", 150), ("raspberry", 125), ("semolina", 165), ("cornmeal", 150), ("potato", 150), ("pepper", 150)]
    private static let wet = ["milk", "cream", "water", "stock", "broth", "oil", "juice", "vinegar", "sauce", "wine", "passata", "coffee", "buttermilk", "lemonade", "ketchup", "puree"]

    private static func grams(perCup key: String) -> Double? { cup.first { key == $0.0 }?.1 ?? cup.first { key.hasSuffix(" " + $0.0) }?.1 }
    private static func isWet(_ key: String) -> Bool { !key.hasSuffix("cream cheese") && !key.hasPrefix("ice ") && wet.contains { key == $0 || key.hasSuffix(" " + $0) } }

    private static let number = "(?:\\d+(?:\\.\\d+)?[½¼¾⅓⅔⅛⅕⅜⅝⅞]?|\\d+ \\d+/\\d+|\\d+/\\d+|[½¼¾⅓⅔⅛⅕⅜⅝⅞])"
    private static func value(_ s: String) -> Double? {
        let p = Numbers.normalise(s).split(separator: " ").compactMap { Numbers.value(String($0)) }
        return p.isEmpty ? nil : p.reduce(0, +)
    }
    private static func groups(_ pattern: String, _ s: String) -> [String?]? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive), let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: s).map { String(s[$0]) } }
    }

    /// Scales one amount, such as "50 g", "2 x 400 g tins", "3 to 4" or "a handful".
    static func amount(_ a: String, _ f: Double, _ metric: Bool, _ key: String) -> String {
        if a.contains(" + ") { return a.components(separatedBy: " + ").map { amount($0, f, metric, key) }.joined(separator: " + ") }
        if f != 1 {
            // "2 x 400 g tins" and "400 g tin": change how many tins, not the size of the tin.
            if let g = groups("^(?:(\(number)) x )?(\(number) ?(?:g|kg|ml|litres?|oz)) ([a-z]+)$", a), let box = Units.all[(g[2] ?? "").lowercased()], box.kind == .piece {
                let n = count((g[0].flatMap(value) ?? 1) * f)
                return n == 1 ? "\(g[1]!) \(box.name)" : "\(Numbers.pretty(n)) x \(g[1]!) \(Units.many(box.name, n))"
            }
            // "a handful", "a good pinch"
            if let g = groups("^(?:an? )((?:[a-z]+ )*?)([a-z]+)$", a), let u = Units.all[(g[1] ?? "").lowercased()], u.kind == .vague {
                let n = count(f)
                return n < 1 ? "a small " + u.name : n == 1 ? a : Numbers.pretty(n) + " " + (g[0] ?? "") + Units.many(u.name, n)
            }
        }
        guard let g = groups("^(about )?(\(number))(?: ?(?:to|-|–) ?(\(number)))?(?: (.*))?$", a), let low = value(g[1]!) else { return a }
        let high = g[2].flatMap(value), rest = g[3] ?? ""
        let words = rest.split(separator: " ").map(String.init)
        let at = words.firstIndex { Units.all[$0.lowercased()] != nil }
        guard let at, let u = Units.all[words[at].lowercased()] else {
            if f == 1 { return a }
            let l = count(low * f), h = high.map { count($0 * f) }
            return join(l, h, rest)
        }
        if u.kind == .time || u.kind == .length { return a }
        if metric, let (per, name) = metricSize(u.name, key) { return "about " + size(low * f * per, high.map { $0 * f * per }, name) }
        if f == 1 { return a }
        var unit = u.name, l = low * f, h = high.map { $0 * f }
        if ["g", "ml", "kg", "litre"].contains(unit) {
            if unit == "kg" || unit == "litre" { l *= 1000; h = h.map { $0 * 1000 }; unit = unit == "kg" ? "g" : "ml" }
            return size(l, h, unit)
        }
        if unit == "tsp", h == nil, l >= 3, l.truncatingRemainder(dividingBy: 3) < 0.01 { unit = "tbsp"; l /= 3 }
        l = count(l); h = h.map(count)
        let before = words[..<at].joined(separator: " "), after = words[(at + 1)...].joined(separator: " ")
        return join(l, h, [before, Units.many(unit, h ?? l), after].filter { !$0.isEmpty }.joined(separator: " "))
    }
    private static func join(_ l: Double, _ h: Double?, _ rest: String) -> String {
        Numbers.pretty(l) + (h.map { " to " + Numbers.pretty($0) } ?? "") + (rest.isEmpty ? "" : " " + rest)
    }
    private static func metricSize(_ unit: String, _ key: String) -> (Double, String)? {
        switch unit {
        case "oz": return (28.35, "g")
        case "lb": return (453.6, "g")
        case "stick": return key.hasSuffix("butter") && !key.hasPrefix("peanut") ? (113, "g") : nil
        case "cup": if let g = grams(perCup: key) { return (g, "g") }; return isWet(key) ? (240, "ml") : nil
        default: return nil
        }
    }
    /// Weights to what a kitchen scale can show.
    private static func size(_ l: Double, _ h: Double?, _ unit: String) -> String {
        func near(_ v: Double) -> Double { v >= 100 ? (v / 5).rounded() * 5 : v >= 10 ? v.rounded() : max(0.5, (v * 2).rounded() / 2) }
        if near(h ?? l) >= 1000 {
            let a = Numbers.pretty((l / 10).rounded() / 100, decimal: true), b = h.map { Numbers.pretty(($0 / 10).rounded() / 100, decimal: true) }
            return a + (b.map { " to " + $0 } ?? "") + (unit == "g" ? " kg" : (h ?? l) >= 1005 ? " litres" : " litre")
        }
        return Numbers.pretty(near(l), decimal: true) + (h.map { " to " + Numbers.pretty(near($0), decimal: true) } ?? "") + " " + unit
    }
    /// Spoons and whole things to the nearest quarter or third.
    private static func count(_ v: Double) -> Double {
        let whole = v.rounded(.down), part = v - whole
        let near = [0, 0.25, 1.0 / 3, 0.5, 2.0 / 3, 0.75, 1].min { abs($0 - part) < abs($1 - part) }!
        return whole + near == 0 ? 0.125 : whole + near
    }

    /// Scales the amounts inside a step, leaving times, oven heat and "12 pieces" alone.
    static func sentence(_ s: String, _ f: Double, _ metric: Bool) -> String {
        let plain = s.replacingOccurrences(of: "°F \\(\\d+°C\\)", with: "°F", options: .regularExpression)
        let t = tokens(Numbers.normalise(plain))
        var o: [Tok] = [], i = 0
        while i < t.count {
            if let (a, k) = spot(t, i), k < t.count, t[k].s.first != "°" {
                let kind = a.unit.flatMap { Units.all[$0]?.kind }
                var m = k
                while m < t.count, ["the", "your", "my", "of"].contains(t[m].l) { m += 1 }
                let food = Foods.find(t, m)
                if kind != .time, kind != .length, food != nil || kind == .mass || kind == .volume {
                    let of = t[k - 1].l == "of"
                    let was = Numbers.prettify(text(t[i..<(of ? k - 1 : k)]))
                    let now = amount(was, f, metric, food?.key ?? "")
                    for (n, w) in now.split(separator: " ").enumerated() { o.append(Tok(String(w), .word, gap: n > 0 || t[i].gap)) }
                    if of { o.append(t[k - 1]) }
                    if let food, a.unit == nil, m == k { var name = tokens(plural(text(t[k..<food.next]), was, now)); if !name.isEmpty { name[0].gap = true }; o += name; i = food.next } else { i = k }
                    continue
                }
                // Skip the whole amount, so "10 to 12 minutes" isn't read again from the 12.
                o += t[i..<max(k, i + 1)]; i = max(k, i + 1); continue
            }
            o.append(t[i]); i += 1
        }
        return Numbers.prettify(RecipeEngineText.clean(text(o)))
    }
    private static func spot(_ t: [Tok], _ i: Int) -> (Amount, Int)? { t[i].isNumber || t[i].isAny(["a", "an", "some"]) ? RecipeEngine.parse(t, i) : nil }

    /// "1 onion" to "2 onions", and back.
    static func plural(_ name: String, _ was: String, _ now: String) -> String {
        guard was != now, let a = value(was), let b = value(now), Double(was) != nil || was.range(of: "^\(number)$", options: .regularExpression) != nil else { return name }
        let cut = name.firstIndex(of: ",") ?? name.endIndex
        var words = name[..<cut].split(separator: " ").map(String.init)
        guard let last = words.last, last.count > 2 else { return name }
        if a <= 1, b > 1, singular(last.lowercased()) == last.lowercased() {
            words[words.count - 1] = last.hasSuffix("leaf") ? last.dropLast() + "ves" : last.hasSuffix("tomato") || last.hasSuffix("potato") || last.hasSuffix("ch") || last.hasSuffix("sh") ? last + "es"
                : last.hasSuffix("chilli") ? last + "es" : last.hasSuffix("rry") ? last.dropLast() + "ies" : last + "s"
        } else if a > 1, b <= 1 { words[words.count - 1] = singular(last) }
        return words.joined(separator: " ") + name[cut...]
    }
}

extension RecipeEngine { static func parse(_ t: [Tok], _ i: Int) -> (Amount, Int)? { amount(t, i) } }

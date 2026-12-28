import Foundation

/// Cooking words, and turning "so now I'm just gonna add my butter" into "Add the butter".
enum Cooking {
    static let strong: Set<String> = Set("""
    add bake baste beat blanch blend blitz boil braise brown brush caramelise caramelize char chill chop coat combine cook cover crack crisp crumble crush cube cut deglaze dice dip dissolve drain dredge drizzle \
    dust fill flip fold freeze fry garnish glaze grate grease grill grind heat knead layer line marinate marinade mash melt microwave mince mix parboil pat peel pipe poach pour preheat prick reduce refrigerate rinse roast \
    roll rub saute sauté sautee scoop score scramble sear season serve shape shred sieve sift simmer skewer slice smash smoke soak spoon spread sprinkle squeeze steam steep stew stir strain stuff sweat tear temper thicken \
    toast top toss transfer trim warm wash whip whisk wilt wrap zest assemble arrange pound stir-fry deep-fry air-fry shallow-fry chuck defrost submerge plate pop
    """.split(separator: " ").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
    /// Everyday verbs that are only cooking when there is food, a pan or a time beside them.
    static let weak: Set<String> = ["put", "place", "take", "remove", "bring", "break", "turn", "make", "start", "finish", "give", "use", "leave", "let", "set", "keep", "check", "rest", "press", "cool", "dry", "shake",
        "throw", "bung", "tip", "slide", "lay", "repeat", "divide", "lower", "continue", "return", "allow", "grab", "stick", "separate", "open", "drop", "push", "move", "ensure", "taste", "adjust", "go", "wait", "load", "lift", "dollop", "splash", "bash", "scrape", "flatten", "get", "submerge", "reserve", "save", "create", "work", "form"]
    static let kit: Set<String> = Set("""
    pan pans pot oven bowl tray tin wok grill hob heat lid fridge freezer fryer airfryer dish plate board foil paper blender processor microwave skillet casserole saucepan colander sieve rack baking barbecue bbq stove skewers jug whisk \
    sauce dough batter mixture marinade filling meat dressing topping crust base glaze paste side sides everything roux steam slow-cooker cooker boil simmer skin skins tongs fat bones stalks stems excess foam mix patties balls wraps layers spices seasonings ingredients juices seasoning
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    /// Every form of every verb, to its plain form. The flag marks past forms, which need "I" or "we" in front.
    static let forms: [String: (base: String, past: Bool)] = {
        var d: [String: (String, Bool)] = [:]
        let doubling: Set<String> = ["chop", "whip", "stir", "strain", "flip", "dip", "rub", "pat", "top", "mix", "trim", "wrap", "drop", "put", "cut", "let", "set", "get", "pop", "bung", "tip", "skim", "scrub", "char", "slip"]
        let vowels = Set("aeiou")
        for v in strong.union(weak) {
            d[v] = (v, false)
            var ing: String, ed: String
            if v.hasSuffix("e"), !v.hasSuffix("ee") { ing = v.dropLast() + "ing"; ed = v + "d" }
            else if doubling.contains(v), !["mix", "strain", "bung"].contains(v) { ing = v + String(v.last!) + "ing"; ed = v + String(v.last!) + "ed" }
            else { ing = v + "ing"; ed = v.hasSuffix("y") && !vowels.contains(v.dropLast().last!) ? v.dropLast() + "ied" : v + "ed" }
            if d[ing] == nil { d[ing] = (v, false) }
            if d[ed] == nil { d[ed] = (v, true) }
        }
        for (p, v) in ["took": "take", "taken": "take", "brought": "bring", "left": "leave", "gave": "give", "given": "give", "threw": "throw", "thrown": "throw", "broke": "break", "tore": "tear", "made": "make", "kept": "keep", "laid": "lay"] { d[p] = (v, true) }
        d["marinading"] = ("marinate", false); d["marinade"] = nil; d["seasoning"] = nil; d["topping"] = nil; d["filling"] = nil; d["dressing"] = nil; d["ground"] = nil; d["stuffing"] = nil
        d["season"] = ("season", false); d["frying"] = ("fry", false); d["baking"] = ("bake", false); d["going"] = nil; d["go"] = nil; d["opened"] = nil
        return d
    }()

    static let fillers: Set<String> = ["so", "now", "okay", "ok", "right", "alright", "and", "then", "next", "first", "firstly", "second", "secondly", "basically", "just", "also", "guys", "well", "like", "um", "uh", "erm", "literally", "actually",
        "honestly", "simply", "finally", "lastly", "but", "oh", "yeah", "yes", "again", "obviously", "of", "course", "please", "anyway", "meanwhile", "afterwards", "perfect", "great", "lovely", "amazing", "beautiful", "hey", "hi", "everyone", "plus"]
    static let people: Set<String> = ["i", "we", "you", "i'm", "im", "we're", "you're", "i've", "we've", "you've", "i'll", "we'll", "you'll", "let's", "lets", "i'd", "you'd", "they", "youre", "were"]
    static let aux: Set<String> = ["gonna", "going", "want", "wanna", "need", "have", "gotta", "like", "can", "should", "just", "then", "now", "also", "to", "are", "am", "will", "be", "by", "off", "ahead", "and", "simply", "first", "basically",
        "literally", "actually", "really", "must", "do", "is", "go", "start", "starting", "begin", "beginning", "quickly", "all", "only", "either", "could", "would", "not", "forget", "don't", "sure", "next"]
    static let how: Set<String> = ["gently", "finely", "roughly", "quickly", "lightly", "slowly", "carefully", "thinly", "thoroughly", "generously", "evenly", "briefly", "gradually", "immediately", "continuously", "constantly", "occasionally", "deep", "shallow", "air", "pan", "dry", "stir"]
    static let opening: Set<String> = ["once", "when", "while", "whilst", "after", "in", "into", "for", "to", "with", "on", "using", "as", "until", "before", "if", "over", "at", "from", "onto", "over"]

    /// Finds the verb at the start of some words, skipping "I'm just going to". Returns where it is and its plain form.
    static func lead(_ t: [Tok], _ i: Int) -> (at: Int, verb: String)? {
        var k = i, person = false, skipped = false
        while k < t.count, t[k].isAny(fillers) || t[k].l == "," { k += 1 }
        if k < t.count, t[k].isAny(people) { person = true; k += 1 }
        while k < t.count, t[k].isAny(aux), person || k > i || ["go", "start", "starting", "begin", "don't", "to", "just", "gonna", "going", "need", "want"].contains(t[k].l) {
            // "start by adding" is skipped over; "start with the onions" is the step itself.
            if t[k].l == "start", k + 1 < t.count, t[k + 1].l == "with" { return (k, "start") }
            if ["starting", "going"].contains(t[k].l), k + 1 < t.count, t[k + 1].l == "with" { return (k, "start") }
            if t[k].l == "going" || t[k].l == "not" { if k + 1 < t.count, ["for", "well", "great", "on"].contains(t[k + 1].l) { return nil } }
            skipped = true; k += 1
        }
        guard k < t.count, t[k].isWord else { return nil }
        if t[k].isAny(how), k + 1 < t.count, let f = forms[t[k + 1].l], !f.past || person, !(["pan", "dry"].contains(t[k].l) && f.base != "fry" && f.base != "roast" && f.base != "toast") { return (k, "") }
        guard let f = forms[t[k].l] else { return nil }
        if f.past, !person || skipped && t[max(0, k - 1)].l == "be" { return nil }
        // "toast is ready", "top tip", "season two": a noun, not an instruction.
        if !person, !skipped, k + 1 < t.count, ["is", "was", "are", "tip", "tips", "looks", "has", "will", "recipe", "recipes", "time"].contains(t[k + 1].l) { return nil }
        return (k, f.base)
    }

    static func hasSubstance(_ t: [Tok]) -> Bool {
        for i in t.indices {
            if t[i].isAny(kit) || t[i].l.contains("°") || t[i].l == "overnight" { return true }
            if Foods.match(t, i) != nil { return true }
        }
        return !times(t).isEmpty
    }
}

struct Spoken { var steps: [Said] = []; var items: [Found] = []; var title: String?; var serves: String?; var minutes: Int? }
/// `uses` holds foods listed just before, for "Mix that all up".
struct Said { var text: String; var start: Double; var verb: String; var uses: [String] = [] }
/// An ingredient seen somewhere, before duplicates are merged.
struct Found { var name: String; var key: String; var amount: Amount?; var group: String? = nil; var used = false }

/// Finds foods, with their amounts, in a run of words.
func ingredients(in t: [Tok], used: Bool = false) -> [Found] {
    var out: [Found] = [], i = 0
    while i < t.count {
        if let (a, k) = amount(t, i), a.low != 0, a.unit.flatMap({ Units.all[$0]?.kind }) != .time, k < t.count, t[k].s.first != "°" {
            if t[k].l == "each", k + 1 < t.count { i = k; continue }
            var m = k
            while m < t.count, ["the", "my", "your", "our", "some", "of", "really", "these", "those", "about"].contains(t[m].l) { m += 1 }
            if let f = Foods.find(t, m) {
                // "The juice of 1 lemon".
                let part = i > 1 && t[i - 1].l == "of" ? ["juice": ", juiced", "zest": ", zested"][t[i - 2].l] ?? "" : ""
                out.append(Found(name: f.name + part, key: f.key, amount: a, used: used)); i = f.next; continue
            }
            // A measured thing that isn't in the food list still counts: "200 g of freekeh".
            if let u = a.unit.flatMap({ Units.all[$0] }), u.kind == .mass || u.kind == .volume, m < t.count, t[m].isWord, !stopWords.contains(t[m].l) {
                var e = m; while e < t.count, e - m < 3, t[e].isWord, !stopWords.contains(t[e].l) { e += 1 }
                let n = text(t[m..<e]).lowercased()
                if n.filter(\.isLetter).count < 3 { i = e; continue }
                out.append(Found(name: n, key: singular(n), amount: a, used: used)); i = e; continue
            }
            i = max(k, i + 1); continue
        }
        if ["each", "both"].contains(t[i].l), let last = lastSpoon(t, i) {
            // "a teaspoon each of cumin, paprika and turmeric"
            var k = i + 1; if k < t.count, t[k].l == "of" { k += 1 }
            while let f = Foods.find(t, k) { out.append(Found(name: f.name, key: f.key, amount: last, used: used)); k = f.next
                while k < t.count, [",", "and"].contains(t[k].l) { k += 1 } }
            i = max(k, i + 1); continue
        }
        if t[i].isWord, let f = Foods.find(t, i) {
            if f.next < t.count, ["towel", "towels", "spoon", "cup", "tray"].contains(t[f.next].l) { i = f.next + 1; continue }
            // "Cut into chips", "a quick garlic mayo": what it turns into, not what goes in.
            if i > 0, ["into", "quick", "simple", "homemade", "easy"].contains(t[i - 1].l) || i > 1 && t[i - 2].l == "into" && ["a", "small", "thin", "thick"].contains(t[i - 1].l) { i = f.next; continue }
            // "butter, about 50 g" or "soy sauce, 2 tbsp"
            var k = f.next
            while k < t.count, [",", "about", "around", "roughly", "-", ":", "(", "maybe"].contains(t[k].l) { k += 1 }
            if k > f.next || k < t.count && t[k].isNumber, let (a, n) = amount(t, k), a.low != nil, let u = a.unit.flatMap({ Units.all[$0] }), u.kind != .time, u.kind != .length, n >= t.count || Foods.find(t, n) == nil {
                out.append(Found(name: f.name, key: f.key, amount: a, used: used)); i = n; continue
            }
            out.append(Found(name: f.name, key: f.key, amount: nil, used: used)); i = f.next; continue
        }
        i += 1
    }
    return out
}
private func lastSpoon(_ t: [Tok], _ i: Int) -> Amount? {
    for s in stride(from: i - 1, through: max(0, i - 4), by: -1) { if let (a, k) = amount(t, s), k == i || k == i - 0, a.low != nil { return a } }
    return nil
}
let stopWords: Set<String> = ["and", "or", "then", "in", "into", "to", "with", "on", "until", "for", "the", "a", "an", "it", "is", "that", "this", "which", "so", "if", "you", "i", "we", "per", "each", "at", "of", "from", "like", "worth",
    "total", "left", "more", "extra", "mark", "or", "them", "there", "here", "calories", "protein", "carbs", "fat", "kcal", "bags", "portion", "portions", "serving", "servings", "about", "according", "at", "bad", "boy", "boys"]

enum SpeechReader {
    /// Words the phone commonly mishears in kitchens, put right only where the words around them say so.
    static func fixHearing(_ s: String) -> String {
        var s = s
        for (a, b) in [
            ("(?i)\\b(so )?(what|all) (you|we|i)('re|'ll| are| will)? ?(want|need|have|going|wanna|gonna|like)?( to)?( do| start)?( first| now| next| then)?( here)? (is|by)( to)?( just)?\\b", ""),
            ("(?i)\\b(the )?(first|next|last|final) (thing|step|job)( (that )?(you|we|i)('re|'ll| are| will)? ?(want|need|have|going|wanna|gonna)?( to)?( do)?)? is( to)?\\b", ""),
            ("(?i),?\\s*\\band (that'?s it|that is it|you'?re done|enjoy|there you (go|have it)|that'?s that|you'?re good to go)\\b[^.!?]*", ""),
            ("(?i)\\bbook (?=(\\S+ ){0,5}(g|grams|pasta|rice|noodles|minutes|chicken|onions?|it for)\\b)", "cook "), ("(?i)\\b(g|grams) of (pen|penny|pennies)\\b", "$1 of penne"), ("(?i)\\b(cook|boil|drain) (your |the |some )?(pen|penny)\\b", "$1 $2penne"),
            // "Fry these for 6 minutes" is often heard as "fire these" or "fried these".
            ("(?i)\\b(fire|fried|friday|fly|free) (these|them|this|those|it) (?=(for|until|on|in)\\b)", "fry $2 "),
            ("(?i)(?<!\\b(the|your|some|with|and|of) )\\bseasoning (?=(your|the|my|our|it|them|both|up)\\b)", "season "), ("(?i)\\bgolden,? (and )?brown(?! (the|your|it|them|some|off)\\b)", "golden brown"),
            ("(?i)\\bpoured into\\b", ", pour into"), ("(?i)\\bper(r)?(y|i)[ -]per(r)?(y|i)\\b", "peri peri"), ("(?i)\\bneed it (for|until|well|on)\\b", "knead it $1"), ("(?i)\\bbread, flour\\b", "bread flour"), ("(?i)\\bcastor sugar\\b", "caster sugar"), ("(?i)\\bgarlic masala\\b", "garam masala"),
            ("(?i)\\bjulian(ne|ned|a)? (?=\\w)", "julienned "), ("(?i)\\bwith toms\\b", "with tongs"), ("(?i)\\ba line (baking|tin|tray)", "a lined $1"), ("(?i)\\b(minutes until it'?s) frosty\\b", "$1 frothy"), ("(?i)\\bwhile there'?s still\\b", "while they're still"),
            ("(?i)\\b(and|an) in (?=(a|one|two|three|four|half|\\d+) (a )?(tablespoon|teaspoon|cup|tbsp|tsp))", ", add in "), ("(?i)\\b(if you (can|like|want|prefer)) (?=(get|heat|take|add|then|put|preheat|pour|cook|fry|mix|now)\\b)", "$1, then "),
            ("(?i),?\\s*\\b(and )?that'?s (dinner|lunch|breakfast|dessert|it|your)\\b[^.!?]*", ""), ("(?i),?\\s+\\bmakes? (about |around )?\\d+ \\w+[.\\s]*$", ""),
            ("(?i)\\bfor like (?=\\w+ (min|sec|hour))", "for "), ("(?i),?\\s*\\band (breakfast|dinner|lunch|dessert|that|it)('s| is) (sorted|done|served|ready)\\b[^.!?]*", ""),
            ("(?i)\\b(plain|corn|self[- ]raising|bread|of|all[- ]purpose|gram) flower\\b", "$1 flour"), ("(?i)\\bcorn flour\\b", "cornflour"),
            ("(?i)\\b(tsp|tbsp|teaspoons? of|tablespoons? of|ground|and) (coming|common|cummin|human)\\b(?! (together|up|out|to))", "$1 cumin"),
            ("(?i)\\b(fresh|dried|sprigs? of|rosemary and|oregano and) time\\b", "$1 thyme"), ("(?i)\\b(chopped|sliced|the|two|a|some) leak(s?)\\b", "$1 leek$2"),
            ("(?i)\\b(sirloin|rump|ribeye|flank|rib eye) stakes?\\b", "$1 steak"), ("(?i)\\brib eye\\b", "ribeye"), ("(?i)\\bparmesean|parmezan\\b", "parmesan"),
            ("(?i)\\bgaram (marsala|masalas|massala)\\b", "garam masala"), ("(?i)\\bgrand masala\\b", "garam masala"), ("(?i)\\b(gee|ghi)\\b(?= (in|into|and|to)\\b)", "ghee"), ("(?i)\\bof (gee|ghi)\\b", "of ghee"),
            ("(?i)\\bto(u)?meric|tumeric\\b", "turmeric"), ("(?i)\\bpaneer|panir\\b", "paneer"), ("(?i)\\bcream fresh|creme fresh\\b", "crème fraîche"), ("(?i)\\bsoya sauce\\b", "soy sauce"),
            ("(?i)\\bwo(r)?st(er|erch)(e)?shire?( sauce)?\\b", "worcestershire sauce"), ("(?i)\\bsun dried\\b", "sun-dried"), ("(?i)\\bpepper rica\\b", "paprika"), ("(?i)\\bsiracha\\b", "sriracha"), ("(?i)\\bgo chew jang|gochu jang\\b", "gochujang"),
            ("(?i)\\bair ?fryer\\b", "air fryer"), ("(?i)\\bchili\\b", "chilli"), ("(?i)\\bbread crumbs\\b", "breadcrumbs"), ("(?i)\\bspring onions\\b", "spring onions"), ("(?i)\\bdegrees see\\b", "degrees C"),
            ("(?i)\\bsalt and pepper\\b", "salt and black pepper"), ("(?i)\\bgas mark (one|two|three|four|five|six|seven|eight|nine)\\b", "gas mark $1"),
        ] { s = s.replacingOccurrences(of: a, with: b, options: .regularExpression) }
        return s
    }

    /// Joins the recogniser's bits into whole sentences, remembering when each began.
    static func sentences(_ speech: [TimedText]) -> [(text: String, times: [Double])] {
        var words: [(String, Double)] = []
        for s in speech.sorted(by: { $0.start < $1.start }) {
            let w = s.text.split(whereSeparator: \.isWhitespace).map(String.init)
            for (n, x) in w.enumerated() { words.append((x, s.start + (s.end - s.start) * Double(n) / Double(max(1, w.count)))) }
        }
        var out: [(String, [Double])] = [], cur: [String] = [], at: [Double] = []
        for (n, (w, time)) in words.enumerated() {
            cur.append(w); at.append(time)
            let paused = n + 1 < words.count && words[n + 1].1 - time > 2.5
            if let e = w.last, "!?;".contains(e) || e == "." && !["approx.", "tbsp.", "tsp.", "min.", "mins.", "g.", "oz."].contains(w.lowercased()) || paused && cur.count > 2 {
                out.append((cur.joined(separator: " "), at)); cur = []; at = []
            }
        }
        if !cur.isEmpty { out.append((cur.joined(separator: " "), at)) }
        return out
    }

    /// Is this word the start of a new instruction, going by the words either side of it?
    private static func startsAction(_ t: [Tok], _ i: Int, _ cur: [Tok]) -> Bool {
        guard cur.count >= 3, i + 1 < t.count, let f = Cooking.forms[t[i].l], !f.past, f.base == t[i].l, Foods.match(t, i) == nil, let p = cur.last?.l else { return false }
        guard Cooking.strong.contains(f.base) || ["finish", "place", "put", "turn", "leave", "take", "remove", "get", "let", "bring", "tip", "lay"].contains(f.base) else { return false }
        let n = t[i + 1]
        guard n.isNumber || n.isAny(["it", "the", "them", "everything", "in", "into", "your", "some", "my", "a", "that", "this", "these", "those", "with", "on", "over", "off", "at", "up", "out", "down", "and", "well", "gently", "together"])
            || Cooking.forms[n.l].map { !$0.past && Cooking.strong.contains($0.base) } ?? false else { return false }
        if ["the", "a", "an", "to", "of", "my", "your", "our", "and", "or", "it", "i", "you", "we", "they", "is", "are", "was", "that", "this", "them", "these", "those", "golden", "light", "dark", "let", "not", "can", "will", "just", "until", "you'll", "gonna", "gently", "finely", "then", "some", "deep", "air", "pan", "stir", "slowly", "with", "in", "on", "for", "into", "really", "good", "quick", "easy", "if", ",", "don't", "slow"].contains(p) {
            // "...it well bake it" and "...pan it" aside, "it" ends a thought only when a verb came just before: "mix it add the".
            return p == "it" && cur.count >= 4 && Cooking.forms[cur[cur.count - 2].l] != nil && !cur.contains { ["let", "until", "make", "to", "before", "if", "keep"].contains($0.l) }
                || p == "pan" && cur.count >= 5 && ["the", "a", "your", "same", "hot", "large"].contains(cur[cur.count - 2].l) || p == "golden" && cur.count >= 5 || p == "in" && cur.count >= 5 && ["it", "them", "back"].contains(cur[cur.count - 2].l)
        }
        return Foods.known.contains(singular(p)) || endsFood(cur) || Cooking.kit.contains(p) || cur.count >= 7
            || ["minutes", "minute", "hour", "hours", "brown", "together", "boil", "half", "cover", "tightly", "up", "aside", "out", "smooth", "side", "down", "off", "°c"].contains(p) || p.hasPrefix("°")
    }
    static func endsFood(_ b: [Tok]) -> Bool { (1...4).contains { n in b.count >= n && Foods.match(b, b.count - n)?.next == b.count } }

    /// Cuts a sentence where a new action starts.
    static func clauses(_ t: [Tok]) -> [[Tok]] {
        var out: [[Tok]] = [], cur: [Tok] = [], i = 0
        func verbsIn(_ c: [Tok]) -> Bool { let person = c.contains { $0.isAny(["i've", "we've", "i", "we"]) }; return c.indices.contains { n in Cooking.forms[c[n].l].map { !$0.past || person } ?? false } }
        while i < t.count {
            let w = t[i].l
            var cut = false
            if !cur.isEmpty {
                let j = ["and", ","].contains(w) ? (i + 1 < t.count && t[i + 1].l == "and" ? i + 2 : i + 1) : i
                let nxt = j < t.count ? t[j].l : ""
                // "...chicken bites start by seasoning the chicken"
                if ["start", "starting", "begin"].contains(nxt), j + 1 < t.count, ["by", "off"].contains(t[j + 1].l), !t[j - 1].isAny(Cooking.people), !["to", "gonna", "can", "just", "and"].contains(cur.last?.l ?? "") { cut = true }
                else if ["then", "next", "afterwards"].contains(nxt), verbsIn(cur) || cur.count > 5 { cut = true }
                else if ["now", "so", "once", "when", "after"].contains(nxt), verbsIn(cur), cur.count > 3, Cooking.lead(t, j + 1) != nil || nxt == "now" && j + 1 < t.count && t[j + 1].isAny(["in", "for", "into", "with", "on", "to", "while", "once", "when", "get", "you", "we", "i"]) || ["once", "when", "after"].contains(nxt) && (w == "," || w == "and" || cur.count > 6) { cut = true }
                else if j < t.count, t[j].isAny(Cooking.people), verbsIn(cur), let l = Cooking.lead(t, j), l.at > j { cut = !["until", "so", "if", "when", "once", "that", "as", "what", "how", "because", "before"].contains(cur.last?.l ?? "") }
                else if j > i, cur.count >= 9, verbsIn(cur), let l = Cooking.lead(t, j), l.at == j, !t[j].l.hasSuffix("ing"), Cooking.strong.contains(l.verb) || Cooking.weak.contains(l.verb) { cut = true }
                else if j == i, cur.count >= 12, verbsIn(cur), let f = Cooking.forms[w], !f.past, f.base == w, Cooking.strong.contains(f.base), !["the", "a", "to", "of", "my", "and", "it", "until", "or", "your", "some", "is", "are", "that", "this", "them", "golden", "light", "dark", "let", "everything", "not"].contains(cur.last?.l ?? ""), Foods.match(t, i) == nil { cut = true }
                // No punctuation at all: "drain off the fat toss in half an onion".
                else if j == i, startsAction(t, i, cur), verbsIn(cur) || cur.contains(where: \.isNumber) { cut = true }
                // "In a separate bowl", "for the icing" and "while that's cooking" open the next action.
                else if j == i, cur.count >= 4, verbsIn(cur), w == "in" && ["separate", "another", "same", "different"].contains(where: { $0 == (i + 2 < t.count ? t[i + 2].l : "") || $0 == (i + 1 < t.count ? t[i + 1].l : "") })
                            || w == "for" && i + 2 < t.count && t[i + 1].l == "the" && t[i + 2].isAny(["icing", "sauce", "dressing", "topping", "filling", "marinade", "glaze", "frosting", "dough", "batter"])
                            || w == "while" && i + 1 < t.count && t[i + 1].isAny(["they're", "that's", "it's", "the", "those", "that", "this", "it", "we", "you're"]) && !["for", "a", "little"].contains(cur.last?.l ?? "") { cut = true }
            }
            if cut { out.append(cur); cur = []; while i < t.count, ["and", ","].contains(t[i].l) { i += 1 }; if i < t.count { cur.append(t[i]); i += 1 }; continue }
            cur.append(t[i]); i += 1
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }

    /// Rewrites one clause as an instruction, or returns nil if it isn't one.
    static func instruction(_ raw: [Tok], depth: Int = 0) -> (text: [Tok], verb: String)? {
        var t = raw
        while let f = t.first, f.isAny(Cooking.fillers) || f.kind == .mark && f.l != "(" { t.removeFirst() }
        while let f = t.last, f.kind == .mark && f.l != ")" && !f.l.hasPrefix("°") || f.isAny(["guys", "okay", "yeah", "right", "and", "so", "then", "but", "now", "meanwhile", "next"]) { t.removeLast() }
        if t.count == 1, raw.count <= 3, ["mix", "stir", "whisk", "blend", "combine", "serve"].contains(t[0].l) { return (t, t[0].l) }
        guard t.count > 1, depth < 4 else { return nil }
        if depth == 0, raw.prefix(3).contains(where: { $0.l == "meanwhile" }), let r = instruction(t, depth: 1) {
            var v = r.text; v[0] = Tok(v[0].s.lowercased(), .word); return ([Tok("meanwhile", .word), Tok(",", .mark, gap: false)] + v, r.verb)
        }
        func l(_ n: Int) -> String { n >= 0 && n < t.count ? t[n].l : "" }

        // "In goes the garlic", "the chicken goes in for 6 minutes", "it goes in the oven".
        if l(0) == "in", ["goes", "go"].contains(l(1)) { return finish([Tok("add", .word)] + t[2...], "add") }
        if let g = t.firstIndex(where: { ["goes", "go"].contains($0.l) }), g > 0, g < 5, l(g + 1) == "back", l(g + 2) == "in", !t[..<g].contains(where: { $0.isAny(Cooking.people) }) {
            let the = ["the", "it", "that", "your", "my", "all"].contains(l(0)) ? [] : [Tok("the", .word)]
            return finish([Tok("add", .word)] + the + lowered(Array(t[..<g])) + Array(t[(g + 1)...]), "add")
        }
        if let g = t.indices.first(where: { ["goes", "go"].contains(t[$0].l) && ["in", "into", "on", "onto"].contains(l($0 + 1)) }), g > 0, g < 7, !t[..<g].contains(where: { $0.isAny(Cooking.people) }) {
            let into = ["the", "a", "my", "your", "our"].contains(l(g + 2)) || l(g + 1) != "in"
            return finish([Tok(into ? "put" : "add", .word)] + t[..<g] + (into ? t[(g + 1)...] : t[(g + 2)...]), into ? "put" : "add")
        }
        if ["it", "that", "this", "they", "these"].contains(l(0)) || l(0) == "that's", let n = t.firstIndex(where: { ["needs", "takes", "need", "take", "wants", "gets"].contains($0.l) }), n < 6, !times(Array(t[n...])).isEmpty {
            return finish([Tok("cook", .word), Tok("for", .word)] + t[(n + 1)...].drop(while: { ["to", "for", "around"].contains($0.l) || Cooking.forms[$0.l] != nil }), "cook")
        }

        if let d = Cooking.lead(t, 0) {
            var body = Array(t[d.at...])
            var verb = d.verb
            if verb.isEmpty { verb = Cooking.forms[l(d.at + 1)]!.base; body[1].s = verb; body[1].l = verb } else { body[0].s = verb; body[0].l = verb }
            return finish(body, verb)
        }
        // "Once the butter has melted, add the garlic."
        if t[0].isAny(Cooking.opening) {
            for k in t.indices.dropFirst(2) {
                if t[k].l == "," {
                    guard let r = instruction(Array(t[(k + 1)...]), depth: depth + 1) else { continue }
                    let before = tidy(Array(t[..<k]))
                    if before.count > 14 { return r }
                    return (before + [Tok(",", .mark, gap: false)] + lowered(r.text), r.verb)
                }
                let lone = Cooking.forms[l(k)].map { !$0.past && l(k) == $0.base } ?? false
                if t[k].isAny(Cooking.people) || lone && !["the", "a", "to", "of", "my", "your", "and", "or", "for", "some", "medium", "high", "low", "will", "is"].contains(l(k - 1)) && Foods.match(t, k) == nil {
                    if let d = Cooking.lead(t, k), !(t[k].isAny(Cooking.people) && d.at == k), k < 16, let r = instruction((d.verb.isEmpty ? [t[d.at]] : [Tok(d.verb, .word)]) + Array(t[(d.at + 1)...]), depth: depth + 1) {
                        return (tidy(Array(t[..<k])) + [Tok(",", .mark, gap: false)] + lowered(r.text), r.verb)
                    }
                }
            }
            return nil
        }
        // The action comes later: "this is the best bit, we're going to add the cheese".
        for k in t.indices.dropFirst(1) where t[k].l == "," || t[k].isAny(Cooking.people) && !["if", "when", "once", "that", "what", "how", "until", "because", "as"].contains(l(k - 1)) {
            let s = t[k].l == "," ? k + 1 : k
            if s < t.count, let d = Cooking.lead(t, s), d.at < t.count, t[k].l != "," || !["and", "or"].contains(l(s)) || d.at > s { if let r = instruction(Array(t[s...]), depth: depth + 1) { return r } }
        }
        // Chat running straight into an action: "it smells unreal pour in the cream".
        for k in t.indices.dropFirst(2) {
            guard k + 2 < t.count, let f = Cooking.forms[l(k)], !f.past, f.base == l(k), Cooking.strong.contains(f.base), Foods.match(t, k) == nil,
                  t[k + 1].isNumber || ["in", "the", "it", "them", "your", "my", "some", "a", "over", "on"].contains(l(k + 1)),
                  !["the", "a", "an", "to", "of", "my", "your", "and", "or", "i", "you", "we", "they", "that", "this", "can", "could", "will", "would", "just", "is", "was", "for", "in", "it", "good", "not", "don't", "never"].contains(l(k - 1)),
                  Cooking.hasSubstance(Array(t[(k + 1)...])) else { continue }
            if let r = instruction(Array(t[k...]), depth: depth + 1) { return r }
        }
        return nil
    }

    private static func lowered(_ t: [Tok]) -> [Tok] {
        var v = t; if let f = v.first { v[0] = Tok(f.s.lowercased(), .word) }; return v
    }

    private static func finish(_ t: [Tok], _ verb: String) -> (text: [Tok], verb: String)? {
        var b = tidy(t)
        // Drop the reasons: "because it gives it so much flavour".
        if let c = b.indices.dropFirst(3).first(where: { ["because", "cause", "cos", "cuz", "which", "trust", "honestly", "otherwise", "obviously"].contains(b[$0].l) }) { b = Array(b[..<c]) }
        // And the chat at the end: ", it smells unreal".
        while let c = b.lastIndex(where: { $0.l == "," }), c > 1, c + 1 < b.count, b[c + 1].isAny(["it", "it's", "this", "that", "that's", "these", "they", "they're", "i", "you", "we", "look", "oh", "absolutely", "honestly", "so", "delicious", "beautiful", "trust", "okay", "yum", "unreal"]),
              !Cooking.hasSubstance(Array(b[(c + 1)...])) { b = Array(b[..<c]) }
        // Commas the recogniser left out: "turmeric 1 tsp of cumin".
        for n in stride(from: b.count - 1, to: 1, by: -1) where b[n].isNumber && b[n - 1].isWord && endsFood(Array(b[..<n])) {
            if let (_, k) = amount(b, n), Foods.find(b, k) != nil { b.insert(Tok(",", .mark, gap: false), at: n) }
        }
        while let f = b.last, f.kind == .mark && f.l != ")" && !f.l.hasPrefix("°") || f.isAny(["and", "so", "but", "then", "guys", "okay", "yeah", "now", "just", "or", "the", "a", "i", "we", "you", "nice", "um", "uh"]) { b.removeLast() }
        guard b.count > 1 else { return nil }
        if verb == "cover", let f = Cooking.forms[b[1].l], !f.past, b[1].l == f.base { b.insert(Tok(",", .mark, gap: false), at: 1) }
        let rest = Array(b.dropFirst())
        if ["save", "make", "check", "follow", "try", "use", "give", "keep", "start", "finish", "set", "leave", "let"].contains(verb), rest.contains(where: { $0.isAny(["video", "recipe", "recipes", "comments", "comment", "follow", "page", "link", "bio", "part", "channel", "book", "ebook"]) }) { return nil }
        if Cooking.weak.contains(verb) && !Cooking.strong.contains(verb) {
            let heat = ["turn", "lower"].contains(verb) && rest.contains { $0.isAny(["down", "off", "up", "over"]) }
            guard heat || Cooking.hasSubstance(rest) || ["repeat", "rest", "cool", "taste"].contains(verb) || ["dry", "press", "shake", "separate"].contains(verb) && rest.contains { $0.isAny(["it", "them", "these", "well"]) } || ["let", "leave", "keep", "continue", "allow"].contains(verb) && rest.contains(where: { Cooking.forms[$0.l].map { Cooking.strong.contains($0.base) || ["rest", "cool", "dry"].contains($0.base) } ?? false }) else { return nil }
        }
        if ["serve", "top", "cover", "line", "score", "shape", "smoke", "fill", "roll", "brown", "season", "pop", "plate"].contains(verb), rest.count < 2, !Cooking.hasSubstance(rest), !rest.contains(where: { $0.isAny(["it", "them", "up", "well"]) }) { return nil }
        return (b, verb)
    }

    /// Takes out filler and changes "my butter" to "the butter", and "and I'm adding" to "and add".
    static func tidy(_ t: [Tok]) -> [Tok] {
        var o: [Tok] = [], i = 0
        func l(_ n: Int) -> String { n < t.count ? t[n].l : "" }
        while i < t.count {
            let w = t[i].l
            if ["um", "uh", "erm", "basically", "literally", "actually", "guys", "obviously", "honestly", "gonna"].contains(w) || w == "just" && l(i + 1) != "before" && l(i + 1) != "until" && l(i + 1) != "under" { i += 1; continue }
            if ["you", "kind", "sort"].contains(w), l(i + 1) == (w == "you" ? "know" : "of"), w != "you" || l(i + 2) == "," || (o.last?.l ?? ",") == "," { i += 2; continue }
            if i > 0, t[i].isAny(Cooking.people), ["and", ",", "then"].contains(o.last?.l ?? ""), let d = Cooking.lead(t, i), d.at > i, !d.verb.isEmpty {
                o.append(Tok(d.verb, .word)); i = d.at + 1; continue
            }
            if ["my", "our"].contains(w) { o.append(Tok("the", .word, gap: t[i].gap)); i += 1; continue }
            // "and adding", "and then adding" after the first verb.
            if i > 1, ["and", "then"].contains(o.last?.l ?? ""), let f = Cooking.forms[w], !f.past, w.hasSuffix("ing"), w != f.base { o.append(Tok(f.base, .word)); i += 1; continue }
            // "slice the chicken and seasoned it": a mishearing of "season".
            if i > 1, o.last?.l == "and", let f = Cooking.forms[w], f.past, Cooking.strong.contains(f.base), ["it", "them", "the", "with"].contains(l(i + 1)), let v = o.first, Cooking.forms[v.l]?.past == false { o.append(Tok(f.base, .word)); i += 1; continue }
            if w == ",", o.last?.l == "," || o.isEmpty { i += 1; continue }
            o.append(t[i]); i += 1
        }
        return o
    }

    /// Talk about the video rather than the food: "cooking 30 recipes for 30 days", "you can cook this in just 20 minutes".
    static func isChat(_ c: [Tok]) -> Bool {
        let s = text(c).lowercased()
        return ["\\brecipes\\b", "\\b\\d+ days of\\b", "\\bday \\d+ of\\b",
                "\\b(cook|make|whip|create|get|have|do) (up )?(all )?(this|these|it|them|that)( up| all| whole| entire)?( recipe| dish| meal| thing)? (in|under) (just |only |under |less than |about |around |as little as )*\\d+ ?(min|hour)"]
            .contains { s.range(of: $0, options: .regularExpression) != nil }
    }
    /// "Make hot honey chicken bites" only says what the video is.
    static func namesDish(_ b: [Tok], _ verb: String, _ title: String?) -> Bool {
        guard verb == "make" || verb == "cook", let title else { return false }
        let named = Set(tokens(title.lowercased()).map(\.l)), rest = b.dropFirst().filter { $0.isWord && !["the", "a", "some", "this", "these", "really", "easy", "quick"].contains($0.l) }
        return !rest.isEmpty && named.count > 1 && rest.count >= 2 && !b.contains(where: \.isNumber) && rest.allSatisfy { named.contains($0.l) }
    }

    static let adding: Set<String> = ["add", "pour", "throw", "sprinkle", "drizzle", "tip", "chuck", "put", "pop", "squeeze", "spoon", "crack"]

    static func read(_ speech: [TimedText]) -> Spoken {
        var out = Spoken()
        var waiting: [String] = [], group: String?
        var fresh = 0 // sentences since the last step, so "two tablespoons of honey" can join the "Add" before it
        for (n, (raw, spoken)) in sentences(speech).enumerated() {
            let plain = Numbers.normalise(fixHearing(raw))
            let all = tokens(plain)
            let low = plain.lowercased()
            if out.title == nil { out.title = Titles.fromSpeech(low) }
            if n == 0, out.title == nil, all.count <= 7, !all.contains(where: \.isNumber), Titles.looksLikeDish(low), instruction(all) == nil { out.title = Titles.tidy(plain); continue }
            if out.serves == nil { out.serves = Titles.serves(Numbers.normalise(raw).lowercased()) }
            if out.minutes == nil { out.minutes = Titles.ready(low) }
            let listing = low.range(of: "\\b(you'?ll need|you will need|you need(?! to)|you'?ll want(?! to)|you want(?! to| the| it| your)|ingredients|i'?ve got|we'?ve got|i have|we have|start(ing)? with|here'?s what)\\b", options: .regularExpression) != nil
            fresh += 1
            let part = low.range(of: "\\b(for|make|start with|on to) (the|my|your|our) ([a-z]+ )?(marinade|sauce|dressing|filling|topping|icing|frosting|batter|dough|glaze|base|dip|rub|paste|coating|salad|slaw|salsa|crumb|curry|rice)\\b", options: .regularExpression)
                .map { "For the " + low[$0].split(separator: " ").drop { !["the", "my", "your", "our"].contains($0) }.dropFirst().joined(separator: " ") }
            if let part { group = part }
            var passed = 0
            for c in clauses(all) {
                // One long sentence can hold the whole recipe, so time each action by how far through it comes.
                let start = spoken[min(spoken.count - 1, passed * spoken.count / max(1, all.count))]
                passed += c.count
                if isChat(c) { continue }
                // "...until they're golden" / "brown and crispy": how it should look, not a new step.
                var words = c.filter(\.isWord).map(\.l)
                while let w = words.last, Cooking.fillers.contains(w) { words.removeLast() }
                if words.first == "brown", words.count > 1, words.dropFirst().allSatisfy({ ["and", "nice", "crispy", "crisp", "crunchy", "golden", "delicious", "tender", "juicy"].contains($0) }) {
                    if let last = out.steps.last, last.text.hasSuffix("golden") { out.steps[out.steps.count - 1].text += " " + words.joined(separator: " ") }
                    continue
                }
                if let (b, verb) = instruction(c), !namesDish(b, verb, out.title), !(verb == "make" && out.steps.isEmpty && b.contains { $0.isAny(Titles.dishes) } && !b.contains { $0.isNumber }), !(listing && verb == "start" && ingredients(in: b).allSatisfy { $0.amount != nil } && !ingredients(in: b).isEmpty) {
                    let s = sentenceCase(Numbers.prettify(RecipeEngineText.clean(text(b)))).trimming(",.;:")
                    let inStep = ingredients(in: b, used: true)
                    out.items += inStep
                    // Anything measured in the words that were trimmed still goes on the list.
                    out.items += ingredients(in: c).filter { f in f.amount?.low != nil && !inStep.contains { $0.key == f.key } }
                    var step = Said(text: s, start: start, verb: verb)
                    if !waiting.isEmpty, ["mix", "whisk", "combine", "blend", "blitz", "stir", "coat", "give", "marinate", "rub", "toss", "add", "shake", "cook", "fry", "brown", "season", "heat", "boil", "sear"].contains(verb), verb != "add" || inStep.isEmpty { step.uses = waiting; waiting = [] }
                    out.steps.append(step); fresh = 0
                    if part == nil { group = nil }
                    continue
                }
                let found = ingredients(in: c)
                let measured = found.filter { $0.amount != nil }.map { f in var f = f; f.group = group; return f }
                let bare = c.count <= 5 * max(1, found.count) + 3 && found.count == measured.count
                if !measured.isEmpty, !listing, fresh <= 2, let last = out.steps.last, adding.contains(last.verb), last.text.count < 110,
                   last.text.range(of: "\\b(until|for \\d|minutes)\\b", options: .regularExpression) == nil {
                    out.steps[out.steps.count - 1].text += ", " + measured.map { RecipeEngineText.phrase($0.amount?.text ?? "", $0.name) }.joined(separator: ", ")
                    out.items += measured; fresh = 0
                } else if !measured.isEmpty, !listing, bare, group == nil, fresh <= 2, !out.steps.isEmpty {
                    // "400 grams of passata." on its own, part way through cooking.
                    out.steps.append(Said(text: "Add " + measured.map { RecipeEngineText.phrase($0.amount?.text ?? "", $0.name) }.joined(separator: ", "), start: start, verb: "add"))
                    out.items += measured; fresh = 0
                } else if listing { waiting += measured.map(\.key); out.items += found.map { f in var f = f; f.group = group; return f }.filter { $0.amount != nil || low.contains("need") || low.contains("ingredient") } }
                else { out.items += measured; waiting += measured.map(\.key) }
                // "That's about 20 minutes" belongs to the step before it.
                if found.isEmpty, fresh <= 1, let secs = times(c).first, secs >= 30, !out.steps.isEmpty, times(tokens(Numbers.normalise(out.steps.last!.text))).isEmpty,
                   low.range(of: "\\b(ready in|recipe|under|less than|only)\\b", options: .regularExpression) == nil, let n = c.firstIndex(where: { $0.isNumber }) {
                    var tail = Array(c[n...]); if let e = tail.firstIndex(where: { ["minutes", "minute", "hours", "hour", "seconds"].contains($0.l) }) { tail = Array(tail[...e]) }
                    out.steps[out.steps.count - 1].text += " for " + Numbers.prettify(text(tail))
                }
            }
        }
        out.steps = joined(out.steps)
        return out
    }

    /// Puts tiny neighbouring steps together so each screen says something worth a screen.
    static func joined(_ s: [Said]) -> [Said] {
        var o: [Said] = []
        for x in s {
            if let last = o.last {
                let a = last.text.split(separator: " ").count, b = x.text.split(separator: " ").count
                if closeness(last.text, x.text) > 0.85 { continue }
                let timed = last.text.range(of: "\\b(minutes?|hours?|until)\\b", options: .regularExpression) != nil
                if !timed, a + b <= 13, a <= 3 || b <= 3 || adding.contains(last.verb) && adding.contains(x.verb), x.start - last.start < 25 {
                    let join = last.text.contains(" and ") || last.text.contains(", then") ? ", then " : " and "
                    o[o.count - 1].text += join + x.text.prefix(1).lowercased() + x.text.dropFirst()
                    o[o.count - 1].verb = x.verb; o[o.count - 1].uses += x.uses; continue
                }
            }
            o.append(x)
        }
        return o
    }
}

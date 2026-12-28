import Foundation

enum Titles {
    static let dishes: Set<String> = Set("""
    pasta curry soup salad pie cake cakes cookies cookie brownies brownie bread stew chilli burger burgers tacos taco wrap wraps sandwich sandwiches toastie pizza rice bowl bowls noodles ramen stir-fry fry traybake bake casserole lasagne lasagna \
    risotto biryani karahi korma masala tikka kebab kebabs kofta koftas wings fries nuggets tenders skewers roast steak meatballs omelette pancakes pancake waffles crepes muffins muffin cheesecake tart crumble pudding tiramisu mousse fudge \
    smoothie shake dip sauce marinade dressing samosas samosa pakora pakoras bhaji bhajis dal daal haleem nihari pilau pulao quesadilla quesadillas burrito burritos enchiladas fajitas nachos gnocchi carbonara bolognese alfredo sliders slider \
    dumplings rolls roll buns bun loaf naan flatbreads flatbread shawarma gyros falafel hummus paella tagine ragu orzo chowder broth hotpot pot sub subs donuts doughnuts scones shortbread flapjacks oats porridge granola mac linguine spaghetti lunch dinner breakfast dessert bar bars bites cups slice pie pies parcels
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    static func looksLikeDish(_ s: String) -> Bool {
        let t = tokens(s)
        return t.contains { $0.isAny(dishes) } || t.indices.contains { Foods.match(t, $0) != nil }
    }

    static func tidy(_ raw: String) -> String {
        var s = raw.replacingOccurrences(of: "(?i)^\\s*(this is |these are |here'?s |my |our |the |how to make |how i make |let'?s make |making |recipe:?|recipe for |easy recipe for )+", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?i)\\s*\\b(recipe|recipes|tutorial|at home|for you|you need to try|part \\d+)\\b.*$", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?i)^(a|an|some|the|my|this|these|your|our) ", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?i)^(the )?((best|viral|ultimate|famous) )+(ever )?", with: "", options: .regularExpression)
        s = s.trimming(".,:;!-|•*\"'()")
        if s == s.uppercased() { s = s.lowercased() }
        return sentenceCase(s)
    }

    static func fromSpeech(_ low: String) -> String? {
        for (n, p) in ["(?:need to try|have to try|got to try|gotta try|should try) (?:this|these|my) ([a-z', -]{4,60})",
                  "(?:this is|these are) (?:the|my|a|some of the) ([a-z' -]{4,50}?)(?: ever\\b| you|[.,!]|$)", "(?:how to make|how i make|show you how to make|we'?re making|i'?m making|we are making|i am making|going to be making|gonna be making|let'?s make|going to make|gonna make|recipe for|welcome to my)\\s+([a-z' -]{4,60})",
                  "(?:^|\\bthis |\\bthese |\\bthe best |\\beasy )([a-z' -]{4,45}?) (?:recipe|is so|are so|is going to|are going to|is the|are the|is ready in|are|is)\\b"].enumerated() {
            guard let r = low.range(of: p, options: .regularExpression), let re = try? NSRegularExpression(pattern: p),
                  let m = re.firstMatch(in: low, range: NSRange(r, in: low)), let g = Range(m.range(at: 1), in: low) else { continue }
            var s = String(low[g])
            if let cut = s.range(of: "\\b(that|which|in under|in just|in about|for dinner|for lunch|for the|and it|and they|because|so|today|ever|using|if|when|in (?:a|an|the|your|my)|start|preheat|with only|with just|you|i|we|and then|on a|it|is|are|as|to|at)\\b", options: .regularExpression), cut.lowerBound > s.startIndex { s = String(s[..<cut.lowerBound]) }
            // "garlic butter, chicken pasta": a stray comma, but stop once there is a dish.
            var kept: [String] = []
            for bit in s.split(separator: ",") { kept.append(String(bit).trimmed); if tokens(String(bit)).contains(where: { $0.isAny(dishes) }) { break } }
            s = kept.joined(separator: " ")
            s = s.trimmed.replacingOccurrences(of: "(?i)^(a|an|some|the|my|this|these|your|our|really|super|very|quick|proper) +", with: "", options: .regularExpression)
            s = s.replacingOccurrences(of: "\\s(and|with|or|of|in)$", with: "", options: .regularExpression)
            if n == 1 || n == 3 { guard tokens(s).contains(where: { $0.isAny(dishes) }) else { continue } }
            if ["sauce", "marinade", "dressing", "dip", "filling", "rice", "roll", "bread", "base"].contains(s) { continue }
            if looksLikeDish(s), s.split(separator: " ").count <= 8, tokens(s).first.map({ Cooking.forms[$0.l] == nil || Foods.match(tokens(s), 0) != nil }) ?? false { return tidy(s) }
        }
        return nil
    }

    static func serves(_ low: String) -> String? {
        let t = low.replacingOccurrences(of: "–", with: "-")
        for (p, word) in [("\\b(?:serves|feeds|servings?:?|serving size:?|enough for|portions:?)\\s*:?\\s*(?:about |around |roughly )?(\\d+(?:\\s*(?:-|to)\\s*\\d+)?)", "Serves"), ("\\b(\\d+(?:\\s*(?:-|to)\\s*\\d+)?) (?:servings|portions|people)\\b", "Serves"), ("\\bmakes? (?:about |around |roughly )?(\\d+(?:\\s*(?:-|to)\\s*\\d+)?)\\b(?! (?:it|this|the|minutes))", "Makes")] {
            if let re = try? NSRegularExpression(pattern: p), let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)), let g = Range(m.range(at: 1), in: t) {
                return word + " " + t[g].replacingOccurrences(of: "-", with: " to ").replacingOccurrences(of: "  ", with: " ")
            }
        }
        return nil
    }

    static func ready(_ low: String) -> Int? {
        for p in ["\\b(?:ready in|done in|takes(?: only| just| about| under)*|under|total time:?|in under|in just|less than|time:)\\s*(?:about |around |just |under )?(\\d+)\\s*-?\\s*(min|minute|hour)", "\\b(\\d+)[- ](min)(?:ute)? (?:meal|dinner|recipe|lunch|pasta|curry|noodles)"] {
            if let re = try? NSRegularExpression(pattern: p), let m = re.firstMatch(in: low, range: NSRange(low.startIndex..., in: low)),
               let a = Range(m.range(at: 1), in: low), let b = Range(m.range(at: 2), in: low), let v = Int(low[a]) {
                let n = low[b].hasPrefix("h") ? v * 60 : v
                return n >= 5 && n <= 1440 ? n : nil
            }
        }
        return nil
    }
}

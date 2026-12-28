import Foundation

/// Turns what was heard, seen and written in a cooking video into a recipe. Plain rules: nothing is looked up or made up.
public enum RecipeEngine {
    public static func read(_ notes: VideoNotes) -> Recipe {
        let caption = CaptionReader.read(notes.caption)
        let screen = ScreenReader.read(notes.screen, speech: notes.speech)
        let speech = SpeechReader.read(notes.speech)

        var list = Merger()
        list.add(caption.items, from: .caption)
        list.add(screen.items, from: .screen)
        list.add(speech.items, from: .speech)

        var said: [String]
        var uses: [[String]] = []
        var starts: [Double?] = []
        let timed = (speech.steps + screen.steps).sorted { $0.start < $1.start }
        var why: [String] = []
        if caption.steps.count >= 2 { said = caption.steps; starts = Moments.match(caption.steps, to: timed) }
        else if speech.steps.count >= 2 && speech.steps.count * 2 >= screen.steps.count { said = speech.steps.map(\.text); uses = speech.steps.map(\.uses); starts = speech.steps.map(\.start) }
        else if !screen.steps.isEmpty {
            said = screen.steps.map(\.text); starts = screen.steps.map(\.start)
            if screen.steps.filter({ $0.verb != "add" }).count < 2 { why.append("The steps follow the order things appeared on screen, because the video didn't spell out a method.") }
        } else { said = speech.steps.map(\.text) + caption.steps; starts = speech.steps.map(\.start) }

        var items = list.finished()
        let title = caption.title ?? screen.title ?? speech.title ?? fallback(list.rows)
        if caption.items.filter({ $0.amount != nil }).count >= 3, items.contains(where: { $0.check != nil }) { why.append("Amounts come from the caption first, then the video.") }
        var steps = steps(said, list.rows, uses)
        if !timed.isEmpty { for n in steps.indices where n < starts.count { steps[n].start = starts[n] } }
        if items.isEmpty && !steps.isEmpty { why.append("No ingredients were named clearly. You can add them yourself.") }
        if !items.isEmpty && steps.isEmpty { why.append("The video didn't explain a method, so there are only ingredients here.") }
        // Only junk was found: one stray food word is not a recipe.
        if steps.isEmpty, items.count < 2 { items = []; why = [] }
        return Recipe(title: title, serves: caption.serves ?? screen.serves ?? speech.serves, minutes: caption.minutes ?? screen.minutes ?? speech.minutes,
                      ingredients: items, steps: steps, notes: why)
    }

    /// Works out the timers and "You need" line for each step. Also used after a recipe is edited.
    public static func steps(_ texts: [String], ingredients: [Ingredient]) -> [Step] {
        steps(texts, ingredients.map { i in
            let t = tokens(i.name.lowercased())
            let k = t.indices.lazy.compactMap { Foods.find(t, $0)?.key }.first ?? i.name.lowercased()
            return Merger.Row(name: i.name, key: k, shown: i.amount, group: i.group)
        })
    }

    static func steps(_ texts: [String], _ rows: [Merger.Row], _ uses: [[String]] = []) -> [Step] {
        var used = Set<Int>()
        return texts.enumerated().map { step($1, rows, $0 < uses.count ? uses[$0] : [], &used) }
    }

    /// Amounts are shown the first time something is used, not every time it is mentioned.
    static func step(_ s: String, _ rows: [Merger.Row], _ uses: [String], _ used: inout Set<Int>) -> Step {
        let t = tokens(Numbers.normalise(s))
        let low = s.lowercased()
        var needs: [String] = []
        // "Mix the sauce ingredients" means everything listed under "For the sauce".
        if low.contains("ingredients") || low.contains("everything for") {
            for (n, r) in rows.enumerated() { if let g = r.group?.lowercased().split(separator: " ").last, low.contains(g), used.insert(n).inserted { needs.append(RecipeEngineText.phrase(r.shown, r.name)) } }
        }
        for k in uses { if let n = rows.firstIndex(where: { $0.key == k }), !rows[n].shown.isEmpty, used.insert(n).inserted { needs.append(RecipeEngineText.phrase(rows[n].shown, rows[n].name)) } }
        let vegPepper = low.range(of: "(salt|black|and) (and )?pepper\\b", options: .regularExpression) == nil
        for f in ingredients(in: t) {
            if ["spice", "seasoning"].contains(f.key) {
                for (n, r) in rows.enumerated() where Foods.spices.contains(r.key) && !r.shown.isEmpty { if used.insert(n).inserted { needs.append(RecipeEngineText.phrase(r.shown, r.name)) } }
                continue
            }
            let veg = f.key == "pepper" && vegPepper ? rows.firstIndex { $0.key.range(of: "(red|green|yellow|orange|bell|sweet) pepper$", options: .regularExpression) != nil } : nil
            guard let n = veg ?? rows.firstIndex(where: { $0.key == f.key }) ?? rows.firstIndex(where: { Foods.same($0.key, f.key) }), used.insert(n).inserted else { continue }
            // The step already says how much.
            if f.amount != nil { continue }
            let r = rows[n]
            if !r.shown.isEmpty { needs.append(RecipeEngineText.phrase(r.shown, r.name)) }
        }
        return Step(text: s, needs: needs, timers: times(t).prefix(3).map { StepTimer(seconds: $0) })
    }

    private static func fallback(_ rows: [Merger.Row]) -> String {
        let main = ["chicken", "beef", "lamb", "steak", "salmon", "prawn", "cod", "tuna", "turkey", "mince", "paneer", "chickpea", "lentil", "egg", "tofu", "halloumi", "pasta", "rice", "noodle", "potato", "chocolate", "banana"]
        for m in main { if let r = rows.first(where: { $0.key.contains(m) }) { return sentenceCase(r.key) + " recipe" } }
        return "New recipe"
    }
}

/// Puts the same food from the caption, the screen and the speech into one line.
struct Merger {
    enum Source: Int { case caption, screen, speech }
    struct Row {
        var name: String, key: String, shown: String
        var amount: Amount? = nil, group: String? = nil, source: Source = .caption, check: String? = nil, extra: [Amount] = []
    }
    var rows: [Row] = []

    mutating func add(_ found: [Found], from source: Source) {
        for f in found {
            let exact = rows.firstIndex { $0.key == f.key && (f.group == nil || $0.group == f.group) }
            let near = rows.firstIndex { Foods.same($0.key, f.key) && ($0.source != source || f.amount == nil || $0.amount == nil || source == .speech && $0.amount == f.amount) }
            guard let n = exact ?? near else {
                rows.append(Row(name: f.name, key: f.key, shown: f.amount?.text ?? "", amount: f.amount, group: f.group, source: source)); continue
            }
            // "cream" first, then "double cream": keep the fuller name.
            if rows[n].source == source, f.key.count > rows[n].key.count, f.key.hasSuffix(rows[n].key) || f.key.hasPrefix(rows[n].key) { rows[n].key = f.key; rows[n].name = f.name }
            guard let new = f.amount else { continue }
            guard let old = rows[n].amount else { rows[n].amount = new; if source == .speech || rows[n].name.count <= f.name.count { rows[n].name = f.name }; continue }
            if old.low == nil, new.low != nil, rows[n].source == source { rows[n].amount = new; rows[n].name = f.name; continue }
            if new.low == nil || old.agrees(new) { continue }
            if rows[n].source == source, source != .caption {
                // Butter in the dough and butter in the icing: show both.
                if !rows[n].extra.contains(new) { rows[n].extra.append(new); if rows[n].name != f.name { rows[n].name = f.key } }
            }
            else if rows[n].check == nil { rows[n].check = source == .speech ? "The video says \(new.text)" : "The screen says \(new.text)" }
        }
        for n in rows.indices { rows[n].shown = ([rows[n].amount].compactMap { $0 } + rows[n].extra).map(\.text).joined(separator: " + ") }
    }

    func finished() -> [Ingredient] {
        // "Your spices" says nothing once the spices themselves are listed.
        rows.filter { !($0.amount == nil && ["spice", "seasoning", "herb", "stir fry vegetable"].contains($0.key) && rows.count > 4) }.map { r in
            var check = r.check
            if check == nil, r.amount == nil, !Foods.unmeasured.contains(r.key), !(r.source == .caption && r.name.contains("to taste")) { check = "No amount given" }
            return Ingredient(name: r.name, amount: r.shown, group: r.group, check: check)
        }
    }
}

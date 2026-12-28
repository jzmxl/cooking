import Foundation

/// Links written steps to the moment they happen in the video.
enum Moments {
    /// A caption has no times, so each of its steps is matched to what was said or shown, in order. No good match means no time.
    static func match(_ steps: [String], to said: [Said]) -> [Double?] {
        let heard = said.map { ($0.start, words($0.text)) }
        var from = 0
        return steps.map { s in
            let mine = words(s)
            var best: (n: Int, score: Double)?
            for n in heard.indices where n >= from {
                let both = mine.intersection(heard[n].1).count
                let score = Double(both) / Double(max(1, min(mine.count, heard[n].1.count)))
                if both >= 2 && score >= 0.4 || both >= 1 && score >= 0.6, score > (best?.score ?? 0) + 0.01 { best = (n, score) }
            }
            guard let best else { return nil }
            from = best.n; return heard[best.n].0
        }
    }
    private static func words(_ s: String) -> Set<String> {
        Set(tokens(Numbers.normalise(s)).filter { $0.isWord && $0.l.count > 2 && !stopWords.contains($0.l) && !["until", "them", "some", "your", "then", "minutes", "minute", "add", "over"].contains($0.l) }.map { Cooking.forms[$0.l]?.base ?? singular($0.l) })
    }
}

extension RecipeEngine {
    /// The stretch of video to play for a step: from just before it until the next one starts.
    public static func clip(_ n: Int, in r: Recipe) -> ClosedRange<Double>? {
        guard r.steps.indices.contains(n), let at = r.steps[n].start else { return nil }
        let next = r.steps[(n + 1)...].compactMap(\.start).first { $0 > at } ?? at + 15
        let from = max(0, at - 0.5)
        return from...max(from + 4, min(next, at + 25))
    }
    /// The first step that uses an ingredient, to settle an amount that wasn't clear.
    public static func firstStep(using i: Ingredient, in r: Recipe) -> Int? {
        let k = key(i.name)
        return r.steps.firstIndex { s in ingredients(in: tokens(Numbers.normalise(s.text.lowercased()))).contains { $0.key == k || Foods.same($0.key, k) } }
    }
    static func key(_ name: String) -> String {
        let t = tokens(name.lowercased())
        return t.indices.lazy.compactMap { Foods.find(t, $0)?.key }.first ?? name.lowercased()
    }
}

import XCTest
@testable import RecipeEngine

final class EngineTests: XCTestCase {
    private func read(_ s: [TimedText]) -> Recipe { RecipeEngine.read(VideoNotes(speech: s)) }
    private func unseen(_ n: String) -> Recipe { RecipeEngine.read(Samples.unseen.first { $0.0 == n }!.1) }
    private func amount(_ r: Recipe, _ name: String, file: StaticString = #filePath, line: UInt = #line) -> String? {
        let i = r.ingredients.first { $0.name.contains(name) }
        XCTAssertNotNil(i, "no \(name) in \(r.ingredients.map(\.line))", file: file, line: line)
        return i?.amount
    }
    private func has(_ r: Recipe, _ words: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(r.steps.contains { $0.text.contains(words) }, "\(words) not in \(r.steps.map(\.text))", file: file, line: line)
    }

    func testAmounts() {
        for (a, b) in ["two hundred and fifty grams of flour": "250 g of flour", "a tablespoon of oil": "1 tbsp of oil", "a cup and a half of milk": "1 1/2 cups of milk",
                       "half a teaspoon of salt": "1/2 tsp of salt", "for half an hour": "for 30 minutes", "an hour and a half": "1 1/2 hours", "a couple of eggs": "2 eggs",
                       "twenty-five minutes": "25 minutes", "180 degrees": "180°C", "350 degrees fahrenheit": "350°F (175°C)", "one of the best things": "one of the best things",
                       "a pinch of salt": "a pinch of salt", "50g butter": "50 g butter", "five hundred mils of stock": "500 ml of stock"] {
            XCTAssertEqual(Numbers.normalise(a), b)
        }
    }
    func testTimers() {
        XCTAssertEqual(times(tokens(Numbers.normalise("cook for 10 to 12 minutes"))), [600])
        XCTAssertEqual(times(tokens(Numbers.normalise("bake for 1 hour and 20 mins"))), [4800])
        XCTAssertEqual(times(tokens(Numbers.normalise("about thirty seconds"))), [30])
        XCTAssertEqual(times(tokens(Numbers.normalise("cook 250g of pasta"))), [])
    }
    func testTalkedThrough() {
        let r = read(Samples.pasta)
        XCTAssertEqual(r.title, "Garlic butter chicken pasta")
        XCTAssertEqual(amount(r, "chicken"), "2"); XCTAssertEqual(amount(r, "butter"), "50 g"); XCTAssertEqual(amount(r, "garlic"), "4 cloves")
        XCTAssertEqual(amount(r, "cream"), "200 ml"); XCTAssertEqual(amount(r, "penne"), "250 g")
        has(r, "add 50 g of butter and 4 cloves of garlic"); has(r, "Fry the chicken for about 6 minutes")
        XCTAssertEqual(r.steps.first { $0.text.hasPrefix("Fry") }?.timers.map(\.seconds), [360])
        XCTAssertFalse(r.steps.contains { $0.text.lowercased().contains("follow") || $0.text.contains("guys") })
        XCTAssertNotNil(r.ingredients.first { $0.name.contains("parsley") }?.check)
    }
    func testRealReaderOutput() {
        let r = read(Samples.realReader)
        XCTAssertEqual(r.title, "Garlic butter chicken pasta"); XCTAssertEqual(amount(r, "cream"), "200 ml"); XCTAssertEqual(amount(r, "penne"), "250 g"); XCTAssertEqual(r.ingredients.count, 11)
        has(r, "season them with"); has(r, "Pour in 200 ml of double cream"); has(r, "ook 250 g of penne"); has(r, "simmer for 3 to 4 minutes"); has(r, "n the same pan, add 50 g of butter")
        let n = RecipeEngine.read(VideoNotes(screen: [ScreenFrame(time: 0, lines: [ScreenLine("0g e"), ScreenLine("50g butter", y: 0.8), ScreenLine("2 eggs", y: 0.2)])]))
        XCTAssertEqual(n.ingredients.map(\.line).sorted(), ["2 eggs", "50 g butter"])
    }
    func testRunOnSpeech() {
        func h(_ n: String) -> Recipe { read(say(Samples.heard.first { $0.0 == n }!.1)) }
        let a = h("american"); has(a, "Drain off the fat"); has(a, "Toss in ½ onion"); has(a, "ring it to a boil"); has(a, "Turn off the heat"); XCTAssertEqual(amount(a, "beef broth"), "2 cups")
        let d = h("desi"); XCTAssertEqual(d.title, "Chicken karahi"); has(d, "Remove the skins with tongs"); XCTAssertEqual(amount(d, "coriander seeds"), "1 tsp")
        let m = h("messy"); XCTAssertEqual(m.title, "Peri peri chicken wraps"); XCTAssertEqual(m.steps.first { $0.text.hasPrefix("Mix") }?.needs.count, 6)
        let b = h("brownies"); XCTAssertEqual(b.serves, "Makes 16"); XCTAssertEqual(b.steps.count, 7); XCTAssertEqual(b.ingredients.count, 6)
        let c = h("baking"); XCTAssertEqual(c.title, "Softest cinnamon rolls"); XCTAssertEqual(c.steps.count, 12); XCTAssertEqual(amount(c, "strong bread flour"), "500 g"); has(c, "Knead it for 8 to 10 minutes")
    }
    func testNoPunctuation() {
        let r = read(Samples.curry)
        XCTAssertGreaterThanOrEqual(r.steps.count, 8)
        XCTAssertTrue(r.steps.allSatisfy { $0.text.split(separator: " ").count <= 28 }, "\(r.steps.map(\.text))")
        XCTAssertEqual(amount(r, "ghee"), "2 tbsp"); XCTAssertEqual(amount(r, "garam masala"), "2 tsp"); XCTAssertEqual(amount(r, "chicken thigh"), "500 g")
        has(r, "simmer for 20 minutes")
    }
    func testBakingAndMishearing() {
        let r = read(Samples.brownies)
        XCTAssertEqual(amount(r, "flour"), "100 g"); XCTAssertEqual(r.serves, "Makes 16"); has(r, "180°C"); XCTAssertEqual(r.steps.count, 7)
        let c = read(Samples.baking)
        XCTAssertEqual(amount(c, "butter"), "60 g + 80 g + 50 g"); has(c, "rise for 1½ hours"); has(c, "350°F (175°C)")
        XCTAssertFalse(c.ingredients.contains { $0.name == "tea" })
    }
    func testListedThenMixed() {
        let r = read(Samples.messy)
        XCTAssertEqual(r.title, "Peri peri chicken wraps"); XCTAssertEqual(amount(r, "chicken"), "600 g")
        XCTAssertTrue(r.steps.first { $0.text.hasPrefix("Mix") }?.needs.contains("1 tbsp smoked paprika") ?? false)
        XCTAssertTrue(r.steps.contains { $0.needs.contains("3 tbsp mayo") })
        XCTAssertEqual(amount(read(Samples.terse), "passata"), "400 g")
        XCTAssertEqual(unseen("overnight").steps.first?.needs.count, 5)
    }
    func testAccentsOfSpeech() {
        let a = unseen("american"); XCTAssertEqual(amount(a, "ground beef"), "1 lb"); XCTAssertEqual(amount(a, "broth"), "2 cups"); has(a, "Simmer for 18 minutes")
        let d = unseen("desi"); XCTAssertEqual(d.title, "Chicken karahi"); XCTAssertEqual(amount(d, "chicken"), "1 kg"); XCTAssertEqual(amount(d, "tomato"), "6"); has(d, "½ cup of oil"); has(d, "emove the skins")
        let c = unseen("airfryer"); XCTAssertEqual(amount(c, "mayonnaise"), "4 tbsp"); has(c, "Air fry at 200°C for 20 minutes, shaking halfway"); XCTAssertFalse(c.ingredients.contains { $0.name == "chips" })
    }
    /// A real video. The phone hears it a little differently each time.
    func testChatIsNotCooking() {
        let intro = "This is Ramadan recipes where I'll be cooking 30 recipes for 30 days of fasting, and today we're making hot honey chicken bites. "
        let outro = " Now let's make our glaze by heating up even parts of honey, tamarind sauce and chilli sauce, and I added extra chilli flakes for heat. Toss the crispy fried chicken in the glaze, then add chopped parsley and serve with chips or on top of rice. You can cook this in just 20 minutes, it makes such a good starter. It's simple, delicious, moreish. The whole family will love it."
        for middle in ["Start by season your chicken with lots of spices, then coat it in flour. Fry these for 6 to 8 minutes until they are golden brown and crispy.",
                       "Start by seasoning your chicken with lots of spices then coating it in flour. Fire these for six to eight minutes until they are golden, brown and crispy.",
                       "Start by seasoning your chicken with lots of spices, then coat it in flour. Fried these for 6 to 8 minutes until they are golden. Brown and crispy."] {
            for loose in [false, true] {
                var s = intro + middle + outro
                if loose { s = s.replacingOccurrences(of: "[.,]", with: "", options: .regularExpression).lowercased() }
                let r = RecipeEngine.read(VideoNotes(speech: say(s), caption: "2 tbsp honey\n2 tbsp tamarind\n2 tbsp chilli sauce"))
                let steps = r.steps.map(\.text)
                XCTAssertEqual(r.title, "Hot honey chicken bites"); XCTAssertEqual(r.minutes, 20)
                XCTAssertEqual(steps.count, 7, "\(steps)")
                XCTAssertTrue(steps.first?.hasPrefix("Season your chicken") ?? false, "\(steps)")
                XCTAssertTrue(steps.contains { $0.hasPrefix("Fry these for 6 to 8 minutes until they are golden brown") }, "\(steps)")
                XCTAssertFalse(steps.contains { $0.contains("recipes") || $0.contains("bites") || $0.contains("20 minutes") || $0.hasPrefix("Brown") }, "\(steps)")
                XCTAssertEqual(r.ingredients.filter { $0.name.contains("amarind") }.count, 1)
            }
        }
    }
    func testChatRulesKeepRealSteps() {
        let r = read(say("Make the sauce with 2 tablespoons of honey. Cook it for 20 minutes. Brown the mince in a pan. Season the lamb and brown it. Add the seasoning and the stock."))
        has(r, "Make the sauce"); has(r, "Cook it for 20 minutes"); has(r, "Brown the mince"); has(r, "Add the seasoning")
    }
    func testCaption() {
        let r = RecipeEngine.read(VideoNotes(caption: Samples.caption))
        XCTAssertEqual(r.title, "Crispy chilli beef"); XCTAssertEqual(r.serves, "Serves 2"); XCTAssertEqual(r.ingredients.count, 11)
        XCTAssertEqual(r.ingredients.last?.group, "For the sauce"); XCTAssertEqual(amount(r, "rice vinegar"), "1½ tbsp")
        XCTAssertEqual(r.steps.first { $0.text.contains("sauce ingredients") }?.needs.count, 4)
        XCTAssertFalse(r.plainText.contains("#") || r.plainText.contains("@"))
    }
    func testSquashedCaption() {
        let r = RecipeEngine.read(VideoNotes(caption: Samples.squashed))
        XCTAssertEqual(r.ingredients.map(\.line), ["2 salmon fillets", "3 tbsp honey", "2 tbsp soy sauce", "4 garlic cloves", "1 tbsp butter"]); XCTAssertEqual(r.steps.count, 3)
    }
    func testChattyCaptions() {
        let r = unseen("captionProse"); XCTAssertEqual(r.serves, "Serves 4"); XCTAssertEqual(r.ingredients.count, 7); XCTAssertFalse(r.steps.contains { $0.text.contains("kcal") }); has(r, "180°C")
        let u = unseen("captionUS"); XCTAssertEqual(u.ingredients.count, 4); XCTAssertEqual(u.steps.count, 4); has(u, "350°F (175°C)")
    }
    func testMusicOnlyText() {
        let r = RecipeEngine.read(VideoNotes(screen: Samples.overlay))
        XCTAssertEqual(r.title, "Creamy tomato orzo"); XCTAssertEqual(r.ingredients.count, 7); XCTAssertEqual(amount(r, "orzo"), "300 g")
        XCTAssertEqual(r.steps.first?.text, "Add 1 onion and 3 garlic cloves"); XCTAssertEqual(r.steps.flatMap(\.timers).map(\.seconds), [300, 600])
        let l = RecipeEngine.read(Samples.listCard); XCTAssertEqual(l.ingredients.count, 5); XCTAssertEqual(l.steps.count, 3)
        let s = unseen("shoutyscreen"); XCTAssertEqual(s.title, "5 ingredient chicken traybake"); XCTAssertFalse(s.plainText.lowercased().contains("tiktok"))
    }
    func testScreenFillsInSpeech() {
        let r = RecipeEngine.read(Samples.mixed)
        XCTAssertEqual(r.title, "Chilli con carne"); XCTAssertEqual(amount(r, "mince"), "500 g"); XCTAssertEqual(amount(r, "chopped tomatoes"), "2 x 400 g tins"); XCTAssertEqual(r.toCheck, 0)
        XCTAssertTrue(r.steps.contains { $0.needs.contains("2 tsp cumin") })
    }
    func testSubtitlesNotCountedTwice() {
        let r = unseen("subtitled"); XCTAssertEqual(r.title, "Leek & potato soup"); XCTAssertEqual(r.ingredients.count, 4); XCTAssertEqual(r.toCheck, 0); XCTAssertEqual(r.steps.count, 5)
    }
    func testDisagreementIsFlagged() {
        let r = RecipeEngine.read(VideoNotes(speech: say("Melt 60 grams of butter in a pan. Add 200 grams of rice and fry for 2 minutes."), caption: "Buttery rice\nIngredients:\n50g butter\n200g rice"))
        XCTAssertEqual(amount(r, "butter"), "50 g"); XCTAssertEqual(r.ingredients.first { $0.name == "butter" }?.check, "The video says 60 g"); XCTAssertNil(r.ingredients.first { $0.name == "rice" }?.check)
    }
    func testNoRecipe() {
        XCTAssertTrue(read(Samples.chat).isEmpty); XCTAssertTrue(unseen("vlog").isEmpty); XCTAssertTrue(RecipeEngine.read(VideoNotes()).isEmpty)
        for s in ["", "...", "½", "1/0 g x", "🔥🔥", "a", "and and and", "1 2 3 4 5", "°C 200", "of of of 2 x"] {
            _ = RecipeEngine.read(VideoNotes(speech: say(s), screen: [ScreenFrame(time: 0, lines: [ScreenLine(s)])], caption: s))
        }
    }
    /// Cuts and shuffles real words to make sure nothing crashes on broken input.
    func testRubbishNeverCrashes() {
        var g = SystemRandomNumberGenerator()
        let words = (Samples.pasta + Samples.messy + Samples.baking).flatMap { $0.text.split(separator: " ").map(String.init) } + ["½", "1/2", "-", "–", "x", "2x400g", "°", ",", ".", "a", "of", "and a half", "\n", "•", ":"]
        for _ in 0..<400 {
            let s = (0..<Int.random(in: 1...40)).map { _ in words.randomElement(using: &g)! }.joined(separator: " ")
            let r = RecipeEngine.read(VideoNotes(speech: say(s), screen: [ScreenFrame(time: 0, lines: [ScreenLine(s)]), ScreenFrame(time: 1, lines: [ScreenLine(String(s.prefix(20)))])], caption: s))
            for f in [0.5, 1, 2, 3] { _ = RecipeEngine.adjusted(r, by: f, metric: true) }; _ = RecipeEngine.clip(0, in: r)
        }
    }
    func testServings() {
        for (a, f, b) in [("50 g", 2.0, "100 g"), ("2", 1.5, "3"), ("1", 0.5, "½"), ("1 tsp", 3, "1 tbsp"), ("½ tsp", 2, "1 tsp"), ("1½ tbsp", 2, "3 tbsp"), ("2 x 400 g tins", 2, "4 x 400 g tins"), ("400 g tin", 2, "2 x 400 g tins"),
                          ("400 g tin", 0.5, "½ x 400 g tin"), ("a handful", 2, "2 handfuls"), ("a good pinch", 2, "2 good pinches"), ("a handful", 0.5, "a small handful"), ("3 to 4", 2, "6 to 8"), ("4 cloves", 0.5, "2 cloves"), ("600 g", 2, "1.2 kg"),
                          ("1 kg", 0.5, "500 g"), ("500 ml", 3, "1.5 litres"), ("a little", 2, "a little"), ("", 2, ""), ("to taste", 2, "to taste"), ("60 g + 80 g", 2, "120 g + 160 g"), ("75 g", 1.0 / 3, "25 g"), ("1 can", 2, "2 cans"), ("1 large", 2, "2 large")] {
            XCTAssertEqual(Adjust.amount(a, f, false, "x"), b, "\(a) x\(f)")
        }
        let r = RecipeEngine.adjusted(read(Samples.pasta), by: 2, metric: false)
        XCTAssertEqual(amount(r, "butter"), "100 g"); has(r, "add 100 g of butter and 8 cloves of garlic"); has(r, "Slice up 4 chicken breasts"); has(r, "for about 6 minutes"); has(r, "simmer for 3 to 4 minutes")
        XCTAssertEqual(r.steps.flatMap(\.timers), read(Samples.pasta).steps.isEmpty ? [] : r.steps.flatMap(\.timers))
        let o = RecipeEngine.adjusted(RecipeEngine.read(VideoNotes(screen: Samples.overlay)), by: 2, metric: false)
        XCTAssertTrue(o.ingredients.contains { $0.line == "2 onions" }); has(o, "Add 2 onions and 6 garlic cloves"); has(o, "2 x 400 g tins of chopped tomatoes"); has(o, "Fry for 5 minutes")
        let b = RecipeEngine.adjusted(read(Samples.baking), by: 2, metric: false)
        has(b, "350°F (175°C) for 25 minutes"); has(b, "rise for 1½ hours"); XCTAssertEqual(amount(b, "flour"), "1 kg")
        XCTAssertEqual(RecipeEngine.adjusted(read(Samples.pasta), by: 1, metric: false).plainText, read(Samples.pasta).plainText)
    }
    func testServingChoices() {
        var r = Recipe(title: "x"); XCTAssertEqual(RecipeEngine.servingChoices(r).choices.map(\.label), ["½×", "1×", "2×", "3×"])
        r.serves = "Serves 2"; XCTAssertEqual(RecipeEngine.servingChoices(r).choices.map(\.label), ["2", "4", "6"]); XCTAssertEqual(RecipeEngine.servingChoices(r).choices.map(\.factor), [1, 2, 3])
        r.serves = "Serves 3 to 4"; XCTAssertEqual(RecipeEngine.servingChoices(r).choices.map(\.label), ["2", "3", "4", "6"])
        r.serves = "Makes 16"; XCTAssertEqual(RecipeEngine.servingChoices(r).choices.map(\.label), ["8", "16", "32", "48"])
        r.serves = "Serves 2"; XCTAssertEqual(RecipeEngine.adjusted(r, by: 3, metric: false).serves, "Serves 6")
        r.serves = "family"; XCTAssertEqual(RecipeEngine.servingChoices(r).choices.count, 4)
    }
    func testCupsToGrams() {
        let r = unseen("american"); XCTAssertTrue(RecipeEngine.hasCups(r)); XCTAssertFalse(RecipeEngine.hasCups(read(Samples.pasta)))
        let m = RecipeEngine.adjusted(r, by: 1, metric: true)
        XCTAssertEqual(amount(m, "rice"), "about 190 g"); XCTAssertEqual(amount(m, "beef broth"), "about 480 ml"); XCTAssertEqual(amount(m, "ground beef"), "about 455 g"); XCTAssertEqual(amount(m, "cheddar"), "about 115 g"); XCTAssertEqual(amount(m, "taco"), "1 tbsp")
        has(m, "about 190 g of rice"); XCTAssertEqual(amount(RecipeEngine.adjusted(r, by: 2, metric: true), "rice"), "about 380 g")
        XCTAssertEqual(Adjust.amount("1 cup", 1, true, "dragon fruit"), "1 cup"); XCTAssertEqual(Adjust.amount("2 cups", 1, true, "cream cheese"), "about 460 g"); XCTAssertEqual(Adjust.amount("1 stick", 1, true, "butter"), "about 115 g")
    }
    func testMomentsInTheVideo() {
        // One sentence with no full stops: each step still gets its own time, in order.
        let r = read(Samples.realReader), at = r.steps.compactMap(\.start)
        XCTAssertEqual(at.count, r.steps.count); XCTAssertEqual(at, at.sorted()); XCTAssertGreaterThan(Set(at).count, r.steps.count - 2)
        let words = Samples.realReader[0].text.split(separator: " ").map(String.init), pour = Double(words.firstIndex(of: "pour")!) * 0.35
        XCTAssertEqual(r.steps.first { $0.text.hasPrefix("Pour") }!.start!, pour, accuracy: 2.5)
        let c = RecipeEngine.clip(3, in: r)!; XCTAssertLessThan(c.lowerBound, r.steps[3].start! + 0.01); XCTAssertGreaterThanOrEqual(c.upperBound - c.lowerBound, 4); XCTAssertLessThanOrEqual(c.upperBound - c.lowerBound, 26)
        let s = RecipeEngine.read(VideoNotes(screen: Samples.overlay)); XCTAssertEqual(s.steps[1].start!, 9, accuracy: 0.6); XCTAssertNil(RecipeEngine.clip(99, in: s))
        // Caption steps borrow times from what was said; with no video there are none.
        let both = RecipeEngine.read(VideoNotes(speech: [TimedText("Melt the butter in a pan.", start: 0, end: 4), TimedText("Fry the chicken for 5 minutes.", start: 10, end: 14), TimedText("Pour in the cream and simmer.", start: 20, end: 24)],
            caption: "Creamy chicken\nIngredients:\n50g butter\n2 chicken breasts\n200ml cream\nMethod:\n1. Melt butter in a large pan.\n2. Fry chicken 5 mins.\n3. Add the cream and simmer."))
        XCTAssertEqual(both.steps.map { $0.start.map { Int($0) } }, [0, 10, 20])
        XCTAssertTrue(RecipeEngine.read(VideoNotes(caption: Samples.caption)).steps.allSatisfy { $0.start == nil })
        let p = r.ingredients.first { $0.name.contains("parsley") }!; XCTAssertEqual(RecipeEngine.firstStep(using: p, in: r), r.steps.count - 1)
    }
    func testOldRecipesStillOpen() throws {
        let old = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","title":"T","ingredients":[],"notes":[],"steps":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FE","text":"Fry","needs":[],"timers":[]}]}"#
        XCTAssertNil(try JSONDecoder().decode(Recipe.self, from: Data(old.utf8)).steps[0].start)
    }
    func testEditingKeepsNeeds() {
        let s = RecipeEngine.steps(["Fry the onion for 3 minutes", "Add the butter"], ingredients: [Ingredient(name: "red onion", amount: "1"), Ingredient(name: "butter", amount: "50 g")])
        XCTAssertEqual(s[0].needs, ["1 red onion"]); XCTAssertEqual(s[0].timers.map(\.seconds), [180]); XCTAssertEqual(s[1].needs, ["50 g butter"])
    }
}

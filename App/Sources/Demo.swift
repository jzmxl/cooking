import RecipeEngine
import SwiftUI

/// Made-up recipes for the test pictures. Only used when the app is launched with "-demo".
@MainActor enum Demo {
    static let speech = """
    You need to try this garlic butter chicken pasta. So first of all I'm gonna slice up two chicken breasts and season them with salt, pepper and a teaspoon of paprika. \
    Then heat a tablespoon of olive oil in a pan and fry the chicken for about six minutes until it's golden. Take the chicken out and set it aside. \
    Now in the same pan we're going to add fifty grams of butter and four cloves of garlic, just let that cook for a minute. \
    Next pour in two hundred mils of double cream and a handful of parmesan. Give it a stir and let it simmer for three to four minutes. \
    Meanwhile cook two hundred and fifty grams of penne according to the packet. Then add the pasta and the chicken back into the sauce, mix it all together and serve with some fresh parsley.
    """
    static let caption = "Crispy chilli beef\nIngredients (serves 2):\n400g sirloin steak, thinly sliced\n4 tbsp cornflour\n1 red pepper, sliced\n3 garlic cloves, minced\nFor the sauce:\n3 tbsp soy sauce\n2 tbsp honey\n1½ tbsp rice vinegar\nMethod:\n1. Toss the steak in the cornflour.\n2. Fry in hot oil for 3-4 minutes until crispy, then set aside.\n3. Fry the pepper and garlic for 2 minutes.\n4. Mix the sauce ingredients, pour into the pan and simmer until sticky.\n5. Add the beef back in and toss well."
    static func store(empty: Bool) -> Store {
        let s = Store(folder: FileManager.default.temporaryDirectory.appendingPathComponent("demo-" + UUID().uuidString))
        if !empty {
            s.add(Saved(recipe: RecipeEngine.read(VideoNotes(caption: caption)), caption: caption), picture: nil)
            s.add(Saved(recipe: RecipeEngine.read(VideoNotes(speech: [TimedText(speech, start: 0, end: 60)])), heard: speech), picture: nil)
        }
        return s
    }
}

struct DemoScreen: View {
    @Environment(Store.self) private var store
    @Environment(Kitchen.self) private var kitchen
    var name: String
    var body: some View {
        switch name {
        case "recipe": NavigationStack { RecipeView(id: store.all[0].id) }
        case "recipe2": NavigationStack { RecipeView(id: store.all[1].id) }
        case "ready": CookView(recipe: store.all[0].recipe)
        case "cook": CookView(recipe: store.all[0].recipe, page: 4)
        case "needs": CookView(recipe: store.all[1].recipe, page: 4)
        case "timer": CookView(recipe: store.all[0].recipe, page: 4).onAppear { start(3); start(5) }
        case "add": AddView(start: nil) { _ in }
        case "edit": EditView(recipe: store.all[0].recipe)
        case "fix": FixView(saved: store.all[0], item: store.all[0].recipe.ingredients.last!)
        case "reading": NavigationStack { ReadingView(progress: .init(stage: .looking, part: 0.45)).frame(maxHeight: .infinity).background(Look.night.ignoresSafeArea()) }
        case "serves": NavigationStack { RecipeView(id: store.all[0].id) }.onAppear { store.set(store.all[0].id, factor: 2) }
        case "showme": if let u = file { CookView(recipe: store.all[0].recipe, page: 4, video: u) }
        case "clip": if let u = file { ClipView(clip: Clip(url: u, title: "Step 2", text: "Fry for 5 minutes", range: 8...11)) }
        case "import": ImportCheck()
        case "link": AddView(link: ProcessInfo.processInfo.arguments.last.flatMap { TikTok.link(in: $0) }) { _ in }
        case "backup": Text(Self.checkBackup(store)).font(.title3).padding()
        default: HomeView()
        }
    }
    /// Backs up, restores into an empty app, restores twice, and tries a bad file.
    private static func checkBackup(_ a: Store) -> String {
        do {
            let data = try a.backup(), b = Demo.store(empty: true)
            let first = try b.restore(data), again = try b.restore(data)
            let same = b.all.map(\.recipe) == a.all.map(\.recipe)
            let bad = (try? b.restore(Data("{}".utf8))) == nil && (try? b.restore(Data("junk".utf8))) == nil
            let ok = first == (2, 0) && again == (0, 2) && same && bad && b.all.count == 2
            return "BACKUP \(ok ? "OK" : "FAILED") first \(first) again \(again) same \(same) bad refused \(bad)"
        } catch { return "BACKUP FAILED \(error)" }
    }
    private var file: URL? { let a = ProcessInfo.processInfo.arguments; return a.last.map { URL(fileURLWithPath: $0) } }
    private func start(_ n: Int) {
        kitchen.quiet = true
        let r = store.all[0].recipe
        if let t = r.steps[n].timers.first { kitchen.start(t.id, seconds: t.seconds, label: r.steps[n].text, step: n, recipe: r.id) }
    }
}

/// Reads a real video file end to end in the simulator, then shows the recipe.
struct ImportCheck: View {
    @Environment(Store.self) private var store
    @State private var done: UUID?
    @State private var said = "Reading"
    var body: some View {
        if let done { NavigationStack { RecipeView(id: done) } }
        else {
            Text(said).task {
                let a = ProcessInfo.processInfo.arguments
                do {
                    let r = try await VideoReader.read(URL(fileURLWithPath: a[a.firstIndex(of: "import")! + 1]), caption: "") { p in Task { @MainActor in said = "\(p.stage) \(Int(p.part * 100))%" } }
                    let s = Saved(recipe: RecipeEngine.read(r.notes)); store.add(s, picture: r.picture); done = s.id
                } catch { said = error.localizedDescription }
            }
        }
    }
}

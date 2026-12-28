import RecipeEngine
import SwiftUI

struct RecipeView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var id: UUID
    @State private var cooking = false
    @State private var editing = false
    @State private var source = false
    @State private var deleting = false
    @State private var fixing: Ingredient?
    @State private var ticked = Set<UUID>()

    var body: some View {
        if let s = store.find(id) { page(s) } else { Color.clear.background(Look.night.ignoresSafeArea()) }
    }

    private func page(_ s: Saved) -> some View {
        let r = s.shown
        return ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(r.title).font(.largeTitle.weight(.bold)).foregroundStyle(Look.text)
                    let facts = [r.serves, r.minutes.map { "About \($0) minutes" }].compactMap { $0 }
                    if !facts.isEmpty { Text(facts.joined(separator: ", ")).foregroundStyle(Look.soft) }
                    ForEach(r.notes, id: \.self) { Text($0).font(.subheadline).foregroundStyle(Look.soft) }
                }
                if !r.ingredients.isEmpty { servings(s); ingredients(r) }
                if !r.steps.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Method").font(.title2.weight(.semibold)).foregroundStyle(Look.text)
                        ForEach(Array(r.steps.enumerated()), id: \.element.id) { n, step in
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Text("\(n + 1)").font(.headline.monospacedDigit()).foregroundStyle(Look.amber).frame(minWidth: 22, alignment: .leading)
                                Text(step.text).foregroundStyle(Look.text)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
        .background(Look.night.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { ShareLink(item: r.plainText) }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit", systemImage: "pencil") { editing = true }
                    Button("What the video said", systemImage: "text.quote") { source = true }
                    if let size = store.videoSize(id) { Button("Remove the video (\(size))", systemImage: "film") { store.removeVideo(id) } }
                    Button("Delete", systemImage: "trash", role: .destructive) { deleting = true }
                } label: { Label("More", systemImage: "ellipsis") }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !r.steps.isEmpty {
                Button("Start cooking") { cooking = true }.buttonStyle(AmberButton()).padding(.horizontal, 20).padding(.vertical, 10).background(Look.night)
            }
        }
        .fullScreenCover(isPresented: $cooking) { CookView(recipe: r, video: store.video(id)) }
        .sheet(isPresented: $editing) { EditView(recipe: s.recipe) }
        .sheet(isPresented: $source) { SourceView(saved: s) }
        .sheet(item: $fixing) { FixView(saved: s, item: $0).presentationDetents([.medium, .large]) }
        .confirmationDialog("Delete this recipe?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete recipe", role: .destructive) { store.remove(id); dismiss() }
        }
    }

    /// Tap 2, 4 or 6 and every amount follows, in the steps too.
    private func servings(_ s: Saved) -> some View {
        let (title, choices) = RecipeEngine.servingChoices(s.recipe), now = s.factor ?? 1
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundStyle(Look.soft)
            HStack(spacing: 4) {
                ForEach(choices, id: \.self) { c in
                    let on = abs(c.factor - now) < 0.001
                    Button { store.set(id, factor: c.factor) } label: {
                        Text(c.label).font(.headline).foregroundStyle(on ? Look.onAmber : Look.text).frame(maxWidth: .infinity, minHeight: 46)
                            .background(on ? Look.amber : .clear, in: .rect(cornerRadius: 11)).contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(4).background(Look.raised, in: .rect(cornerRadius: 14))
            if RecipeEngine.hasCups(s.recipe) {
                Toggle("Grams instead of cups", isOn: Binding(get: { s.metric ?? false }, set: { store.set(id, metric: $0) })).foregroundStyle(Look.text).frame(minHeight: 44)
            }
            if now != 1 { Text("Cooking times are the video's, so check as you go. A bigger batch can take longer.").font(.subheadline).foregroundStyle(Look.soft) }
        }
    }

    private func ingredients(_ r: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ingredients").font(.title2.weight(.semibold)).foregroundStyle(Look.text).padding(.bottom, 6)
            ForEach(grouped(r.ingredients), id: \.0) { group, items in
                if !group.isEmpty { Text(group).font(.headline).foregroundStyle(Look.soft).padding(.top, 12) }
                ForEach(items) { row($0) }
            }
        }
    }

    private func row(_ i: Ingredient) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button { if !ticked.insert(i.id).inserted { ticked.remove(i.id) } } label: {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: ticked.contains(i.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(ticked.contains(i.id) ? Look.amber : Look.soft)
                    Text(capital(i.name)).foregroundStyle(ticked.contains(i.id) ? Look.soft : Look.text).multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    if i.check == nil || !i.amount.isEmpty { Text(i.amount).foregroundStyle(Look.text).fontWeight(.medium).multilineTextAlignment(.trailing) }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityAddTraits(ticked.contains(i.id) ? .isSelected : [])
            if let check = i.check {
                Button { fixing = i } label: { Text(check).font(.subheadline).foregroundStyle(Look.amber).multilineTextAlignment(.trailing).frame(maxWidth: 140, minHeight: 44, alignment: .trailing).contentShape(.rect) }
                    .buttonStyle(.plain).accessibilityHint("Opens the amount so you can set it")
            }
        }
        .frame(minHeight: 44)
        .overlay(alignment: .bottom) { Look.line.frame(height: 0.5) }
    }
}

/// Ungrouped things first, then "For the sauce" and the rest, in the order they came.
func grouped(_ all: [Ingredient]) -> [(String, [Ingredient])] {
    var out: [(String, [Ingredient])] = []
    for i in all.sorted(by: { ($0.group == nil ? 0 : 1) < ($1.group == nil ? 0 : 1) }) {
        if let n = out.firstIndex(where: { $0.0 == i.group ?? "" }) { out[n].1.append(i) } else { out.append((i.group ?? "", [i])) }
    }
    return out
}

/// Set one amount the video left out.
struct FixView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var saved: Saved, item: Ingredient
    private var recipe: Recipe { saved.recipe }
    private var scaled: Bool { (saved.factor ?? 1) != 1 || saved.metric == true }
    @State private var amount = ""
    @State private var clip: Clip?
    @FocusState private var typing: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(capital(item.name)).font(.title2.weight(.semibold)).foregroundStyle(Look.text)
            Text(item.check ?? "").foregroundStyle(Look.soft)
            if let u = store.video(saved.id), let n = RecipeEngine.firstStep(using: item, in: recipe), let at = recipe.steps[n].start, let range = RecipeEngine.clip(n, in: recipe) {
                ShowMe(at: at) { typing = false; clip = Clip(url: u, title: capital(item.name), text: recipe.steps[n].text, range: range) }
            }
            if scaled { Text("Enter the amount for the video's own serving size.").font(.subheadline).foregroundStyle(Look.soft) }
            TextField("Amount, such as 200 g", text: $amount).font(.title3).focused($typing).submitLabel(.done).onSubmit(save)
                .padding(14).background(Look.raised, in: .rect(cornerRadius: 14))
            Button(amount.trimmingCharacters(in: .whitespaces).isEmpty ? "Fine without an amount" : "Save", action: save).buttonStyle(AmberButton())
            Spacer()
        }
        .padding(20).padding(.top, 12).frame(maxWidth: .infinity, alignment: .leading).background(Look.night.ignoresSafeArea())
        .sheet(item: $clip) { ClipView(clip: $0) }
        .onAppear { amount = recipe.ingredients.first { $0.id == item.id }?.amount ?? item.amount; typing = true }
    }
    private func save() {
        var r = recipe
        if let n = r.ingredients.firstIndex(where: { $0.id == item.id }) { r.ingredients[n].amount = amount.trimmingCharacters(in: .whitespaces); r.ingredients[n].check = nil }
        r.refreshNeeds(); store.update(r); dismiss()
    }
}

extension Recipe {
    /// Rebuilds timers and "You need" after an edit. Step ids stay, so a running timer isn't lost.
    mutating func refreshNeeds() {
        let new = RecipeEngine.steps(steps.map(\.text), ingredients: ingredients)
        for n in steps.indices {
            // Things listed for "mix that all up" aren't named in the step, so keep them with their new amounts.
            let kept = steps[n].needs.count > new[n].needs.count ? steps[n].needs.compactMap { line in ingredients.first { line.hasSuffix($0.name) && !$0.amount.isEmpty }?.line } : new[n].needs
            steps[n].needs = kept
            if steps[n].timers.map(\.seconds) != new[n].timers.map(\.seconds) { steps[n].timers = new[n].timers }
        }
    }
}

struct SourceView: View {
    @Environment(\.dismiss) private var dismiss
    var saved: Saved
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if !saved.caption.isEmpty { part("Caption", saved.caption) }
                    if !saved.heard.isEmpty { part("Heard", saved.heard) }
                    if !saved.seen.isEmpty { part("Seen on screen", saved.seen.joined(separator: "\n")) }
                    if saved.caption.isEmpty && saved.heard.isEmpty && saved.seen.isEmpty { Text("Nothing was kept from this video.").foregroundStyle(Look.soft) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(20)
            }
            .background(Look.night.ignoresSafeArea()).navigationTitle("What the video said").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
    private func part(_ t: String, _ s: String) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(t).font(.headline).foregroundStyle(Look.amber); Text(s).foregroundStyle(Look.text).textSelection(.enabled) }
    }
}

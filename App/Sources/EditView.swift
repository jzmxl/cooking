import RecipeEngine
import SwiftUI

struct EditView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var recipe: Recipe
    @State private var serves = ""
    @State private var mode = EditMode.inactive

    init(recipe: Recipe) { _recipe = State(initialValue: recipe); _serves = State(initialValue: recipe.serves ?? "") }

    var body: some View {
        NavigationStack {
            List {
                Section("Recipe") {
                    TextField("Name", text: $recipe.title, axis: .vertical).font(.headline)
                    TextField("Serves", text: $serves)
                }
                .listRowBackground(Look.raised)
                Section("Ingredients") {
                    ForEach($recipe.ingredients) { $i in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            TextField("Amount", text: $i.amount).frame(width: 100).foregroundStyle(Look.amber)
                            TextField("Ingredient", text: $i.name, axis: .vertical)
                        }
                        .onChange(of: i.amount) { i.check = nil }
                    }
                    .onDelete { recipe.ingredients.remove(atOffsets: $0) }
                    .onMove { recipe.ingredients.move(fromOffsets: $0, toOffset: $1) }
                    Button("Add an ingredient", systemImage: "plus") { recipe.ingredients.append(Ingredient(name: "")) }
                }
                .listRowBackground(Look.raised)
                Section("Method") {
                    ForEach($recipe.steps) { $s in TextField("Step", text: $s.text, axis: .vertical) }
                        .onDelete { recipe.steps.remove(atOffsets: $0) }
                        .onMove { recipe.steps.move(fromOffsets: $0, toOffset: $1) }
                    Button("Add a step", systemImage: "plus") { recipe.steps.append(Step(text: "")) }
                }
                .listRowBackground(Look.raised)
            }
            .scrollContentBackground(.hidden).background(Look.night.ignoresSafeArea())
            .environment(\.editMode, $mode).navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { Button(mode.isEditing ? "Done" : "Reorder") { withAnimation { mode = mode.isEditing ? .inactive : .active } } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
        .interactiveDismissDisabled()
    }

    private func save() {
        func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
        var r = recipe
        r.title = tidy(r.title).isEmpty ? "New recipe" : tidy(r.title)
        r.serves = tidy(serves).isEmpty ? nil : tidy(serves)
        r.ingredients = r.ingredients.map { var i = $0; i.name = tidy(i.name); i.amount = tidy(i.amount); return i }.filter { !$0.name.isEmpty }
        r.steps = r.steps.map { var s = $0; s.text = tidy(s.text); return s }.filter { !$0.text.isEmpty }
        r.refreshNeeds(); store.update(r); dismiss()
    }
}

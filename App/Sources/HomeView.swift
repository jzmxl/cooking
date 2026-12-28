import RecipeEngine
import SwiftUI

struct Incoming: Identifiable { let id = UUID(); var url: URL?; var link: URL? }

struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var path: [UUID] = []
    @State private var adding: Incoming?
    @State private var search = ""
    @State private var fileTrouble = false
    @State private var backup: BackupFile?
    @State private var saving = false
    @State private var restoring = false
    @State private var said: String?

    private var shown: [Saved] {
        let q = search.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? store.all : store.all.filter { s in s.recipe.title.localizedCaseInsensitiveContains(q) || s.recipe.ingredients.contains { $0.name.localizedCaseInsensitiveContains(q) } }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group { if store.all.isEmpty { welcome } else { list } }
                .background(Look.night.ignoresSafeArea())
                .navigationTitle("Cookalong")
                .navigationDestination(for: UUID.self) { RecipeView(id: $0) }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            if !store.all.isEmpty { Button("Back up recipes", systemImage: "square.and.arrow.up", action: startBackup) }
                            Button("Restore a backup", systemImage: "square.and.arrow.down") { restoring = true }
                        } label: { Label("More", systemImage: "ellipsis") }
                    }
                }
                .fileImporter(isPresented: $restoring, allowedContentTypes: [.json]) { restore($0) }
                .safeAreaInset(edge: .bottom) {
                    Button { adding = Incoming() } label: { Label("Add a video", systemImage: "plus") }
                        .buttonStyle(AmberButton()).padding(.horizontal, 20).padding(.vertical, 10).background(Look.night)
                }
        }
        .sheet(item: $adding) { i in AddView(start: i.url, link: i.link) { id in adding = nil; path = [id] } }
        .onOpenURL { url in
            if url.scheme == "cookalong" {
                let said = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "link" }?.value
                if let link = said.flatMap({ TikTok.link(in: $0) }) { adding = Incoming(link: link) }
                return
            }
            guard url.isFileURL else { return }
            if let copy = try? AddView.keep(url) { adding = Incoming(url: copy) } else { fileTrouble = true }
        }
        .fileExporter(isPresented: $saving, document: backup, contentType: .json, defaultFilename: "Cookalong backup \(Date().formatted(.iso8601.year().month().day()))") { r in
            switch r {
            case .success: said = "Backed up \(store.all.count) \(store.all.count == 1 ? "recipe" : "recipes"). Videos aren't included."
            case .failure: said = "The backup couldn't be saved. Your recipes haven't changed."
            }
            backup = nil
        }
        .alert(said ?? "", isPresented: Binding(get: { said != nil }, set: { if !$0 { said = nil } })) { Button("OK") {} }
        .alert("That video couldn't be opened", isPresented: $fileTrouble) { Button("OK") {} } message: { Text("Save it to Photos, then add it from there.") }
    }

    private func startBackup() {
        do { backup = BackupFile(data: try store.backup()); saving = true } catch { said = "The backup couldn't be made. Your recipes haven't changed." }
    }
    private func restore(_ r: Result<URL, Error>) {
        do {
            let url = try r.get(), open = url.startAccessingSecurityScopedResource()
            defer { if open { url.stopAccessingSecurityScopedResource() } }
            let (added, already) = try store.restore(Data(contentsOf: url))
            said = (added == 0 ? "Nothing new to add." : "Added \(added) \(added == 1 ? "recipe" : "recipes").") + (already > 0 ? " \(already) already here, left as \(already == 1 ? "it is" : "they are")." : "")
        } catch { said = "That isn't a Cookalong backup, or it's damaged. Your recipes haven't changed." }
    }

    private var list: some View {
        List {
            if let p = store.problem { Text(p).foregroundStyle(Look.amber).listRowBackground(Look.night) }
            ForEach(shown) { s in
                NavigationLink(value: s.id) { row(s) }
                    .listRowBackground(Look.night).listRowSeparatorTint(Look.line).listRowSeparator(s.id == shown.first?.id ? .hidden : .automatic, edges: .top)
            }
            if shown.isEmpty { Text("No recipes match “\(search)”.").foregroundStyle(Look.soft).listRowBackground(Look.night) }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
        .searchable(text: $search, prompt: "Search recipes or ingredients")
    }

    private func row(_ s: Saved) -> some View {
        HStack(spacing: 14) {
            Thumb(id: s.id, width: 62, height: 82)
            VStack(alignment: .leading, spacing: 5) {
                Text(s.recipe.title).font(.title3.weight(.semibold)).foregroundStyle(Look.text).lineLimit(2)
                Text("\(s.recipe.ingredients.count) ingredients, \(s.recipe.steps.count) steps").font(.subheadline).foregroundStyle(Look.soft)
                if s.recipe.toCheck > 0 { Text("\(s.recipe.toCheck) to check").font(.subheadline).foregroundStyle(Look.amber) }
            }
        }
        .padding(.vertical, 6)
    }

    private var welcome: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("Turn a cooking video into a recipe you can follow.").font(.title.weight(.semibold)).foregroundStyle(Look.text)
                VStack(alignment: .leading, spacing: 18) {
                    how("square.and.arrow.up", "Share it from TikTok", "Tap Share, then More, then Cookalong. It gets the video and the caption.")
                    how("text.viewfinder", "Make the recipe", "Your iPhone listens, reads the text on screen and writes the steps.")
                    how("square.and.arrow.down", "If a link doesn't work", "Save the video from TikTok, then add it here from Photos.")
                }
                Text("Videos are read on your iPhone and never uploaded.").font(.subheadline).foregroundStyle(Look.soft)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
    }
    private func how(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon).font(.title2).foregroundStyle(Look.amber).frame(width: 32).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) { Text(title).font(.headline).foregroundStyle(Look.text); Text(text).foregroundStyle(Look.soft) }
        }
    }
}

struct Thumb: View {
    @Environment(Store.self) private var store
    var id: UUID, width: CGFloat, height: CGFloat
    @State private var image: UIImage?
    var body: some View {
        ZStack {
            Look.raised
            if let image { Image(uiImage: image).resizable().scaledToFill() } else { Image(systemName: "fork.knife").foregroundStyle(Look.soft) }
        }
        .frame(width: width, height: height).clipShape(.rect(cornerRadius: 10)).accessibilityHidden(true)
        .task(id: id) { image = store.picture(id) }
    }
}

import AVFoundation
import PhotosUI
import RecipeEngine
import SwiftUI
import UniformTypeIdentifiers

/// A video chosen from Photos, copied somewhere the app can read it.
struct Movie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { Movie(url: try AddView.keep($0.file)) }
    }
}

struct AddView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var start: URL?
    /// A TikTok link to fetch straight away.
    var link: URL?
    var finished: (UUID) -> Void

    @State private var video: URL?
    @State private var picture: UIImage?
    @State private var picked: PhotosPickerItem?
    @State private var fetching = false
    @State private var files = false
    @State private var getting: Task<Void, Never>?
    @State private var caption = ""
    @State private var progress: VideoReader.Progress?
    @State private var work: Task<Void, Never>?
    @State private var trouble: String?
    @State private var nothing: Saved?
    @FocusState private var typing: Bool

    private var written: String { caption.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Group {
                if let progress { ReadingView(progress: progress) } else { form }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Look.night.ignoresSafeArea())
            .navigationTitle(progress == nil ? "Add a video" : "").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { work?.cancel(); if progress != nil { progress = nil } else { dismiss() } } } }
        }
        .interactiveDismissDisabled(progress != nil)
        .fileImporter(isPresented: $files, allowedContentTypes: [.movie, .video, .mpeg4Movie, .quickTimeMovie]) { r in
            do { use(try Self.keep(r.get())) } catch { trouble = "That file couldn't be opened." }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            fetching = true; trouble = nil
            Task {
                do { if let m = try await item.loadTransferable(type: Movie.self) { use(m.url) } else { trouble = "That video couldn't be opened." } }
                catch { trouble = "That video couldn't be opened. If it's in iCloud, check you're online and try again." }
                fetching = false; picked = nil
            }
        }
        .onAppear { if let start, video == nil { use(start) } else if let link, video == nil, getting == nil { fetch(link) } }
        .onChange(of: caption) { _, t in if TikTok.isOnlyLink(t), let l = TikTok.link(in: t) { caption = ""; fetch(l) } }
        .onDisappear { getting?.cancel(); work?.cancel(); if let video { try? FileManager.default.removeItem(at: video) } }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let nothing { sorry(nothing) }
                if let trouble { Text(trouble).foregroundStyle(Look.amber) }
                if getting != nil {
                    HStack(spacing: 14) {
                        ProgressView().tint(Look.amber)
                        Text("Getting the video and caption from TikTok").foregroundStyle(Look.text)
                        Spacer()
                        Button("Stop") { getting?.cancel(); getting = nil }.frame(minHeight: 44)
                    }
                    .padding(16).background(Look.raised, in: .rect(cornerRadius: 14))
                } else if video != nil {
                    HStack(spacing: 14) {
                        ZStack { Look.raised; if let picture { Image(uiImage: picture).resizable().scaledToFill() } }
                            .frame(width: 78, height: 104).clipShape(.rect(cornerRadius: 12)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Video ready").font(.title3.weight(.semibold)).foregroundStyle(Look.text)
                            PhotosPicker("Choose a different one", selection: $picked, matching: .videos, preferredItemEncoding: .current).frame(minHeight: 44)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("TikTok link").font(.headline).foregroundStyle(Look.text)
                            Spacer()
                            PasteButton(payloadType: String.self) { s in
                                let l = s.lazy.compactMap { TikTok.link(in: $0) }.first
                                Task { @MainActor in if let l { fetch(l) } else { trouble = "That isn't a TikTok link. In TikTok, tap Share, then Copy link." } }
                            }
                            .labelStyle(.titleOnly).buttonBorderShape(.capsule)
                        }
                        Text("Gets the video and its caption for you.").font(.subheadline).foregroundStyle(Look.soft)
                    }
                    VStack(spacing: 12) {
                        PhotosPicker(selection: $picked, matching: .videos, preferredItemEncoding: .current) {
                            if fetching { ProgressView().tint(Look.onAmber) } else { Label("Choose from Photos", systemImage: "photo.on.rectangle") }
                        }
                        .buttonStyle(AmberButton()).disabled(fetching)
                        Button { files = true } label: { Label("Choose from Files", systemImage: "folder") }.buttonStyle(QuietButton())
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Caption").font(.headline).foregroundStyle(Look.text)
                        Spacer()
                        PasteButton(payloadType: String.self) { s in if let t = s.first { Task { @MainActor in caption = t } } }.labelStyle(.titleOnly).buttonBorderShape(.capsule)
                    }
                    TextField("Paste it here if the recipe is written there", text: $caption, axis: .vertical)
                        .lineLimit(5...12).focused($typing).foregroundStyle(Look.text)
                        .padding(14).background(Look.raised, in: .rect(cornerRadius: 14))
                    Text("Optional. In TikTok, press and hold the caption to copy it.").font(.subheadline).foregroundStyle(Look.soft)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            if getting == nil, video != nil || !written.isEmpty {
                Button(video == nil ? "Make the recipe from the caption" : "Make the recipe") { typing = false; make() }
                    .buttonStyle(AmberButton()).padding(.horizontal, 20).padding(.vertical, 10).background(Look.night)
            }
        }
    }

    private func sorry(_ s: Saved) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No recipe found in that video").font(.title3.weight(.semibold)).foregroundStyle(Look.text)
            Text(s.heard.isEmpty && s.seen.isEmpty ? "It has no speech or on-screen text to work from. If the recipe is in the caption, paste it below and try again."
                 : "There were words, but no ingredients or cooking steps among them. If the recipe is in the caption, paste it below and try again.").foregroundStyle(Look.soft)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Look.raised, in: .rect(cornerRadius: 14))
    }

    private func fetch(_ link: URL) {
        getting?.cancel()
        trouble = nil; nothing = nil; typing = false
        getting = Task {
            do {
                let r = try await TikTokFetch.get(link)
                if Task.isCancelled { if let v = r.video { try? FileManager.default.removeItem(at: v) }; return }
                if let v = r.video { use(v) }
                if !r.caption.isEmpty { caption = r.caption }
                trouble = r.trouble
            } catch {
                if Task.isCancelled || error is CancellationError { return }
                trouble = error.localizedDescription
            }
            getting = nil
        }
    }

    private func use(_ url: URL) {
        if let video, video != url { try? FileManager.default.removeItem(at: video) }
        video = url; nothing = nil; trouble = nil; picture = nil
        Task {
            let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            g.appliesPreferredTrackTransform = true; g.maximumSize = CGSize(width: 400, height: 400)
            if let shot = try? await g.image(at: CMTime(seconds: 1, preferredTimescale: 600)) { picture = UIImage(cgImage: shot.image) }
        }
    }

    private func make() {
        trouble = nil; nothing = nil
        progress = .init(stage: video == nil ? .writing : .listening, part: 0)
        UIApplication.shared.isIdleTimerDisabled = true
        let text = written, url = video
        work = Task {
            defer { UIApplication.shared.isIdleTimerDisabled = false }
            do {
                var result = VideoReader.Result(notes: VideoNotes(caption: text))
                if let url { result = try await VideoReader.read(url, caption: text) { p in Task { @MainActor in if progress != nil { progress = p } } } }
                let notes = result.notes
                var recipe = await Task.detached { RecipeEngine.read(notes) }.value
                try Task.checkCancellation()
                if let why = result.heardNothing { recipe.notes.insert("The talking couldn't be read, so this comes from the text only. \(why)", at: 0) }
                if let why = result.sawNothing { recipe.notes.insert("Some of the text on screen couldn't be read, so amounts may be missing. \(why)", at: 0) }
                let saved = Saved(recipe: recipe, heard: notes.speech.map { $0.text.trimmingCharacters(in: .whitespaces) }.joined(separator: " "), seen: Self.seen(notes), caption: text)
                progress = nil
                if recipe.isEmpty { nothing = saved; trouble = result.heardNothing ?? result.sawNothing } else { store.add(saved, picture: result.picture, video: url); video = nil; finished(saved.id) }
            } catch is CancellationError { progress = nil } catch { progress = nil; trouble = error.localizedDescription }
        }
    }

    /// Each on-screen line once, in order.
    private static func seen(_ n: VideoNotes) -> [String] {
        var out: [String] = [], had = Set<String>()
        for l in n.screen.flatMap(\.lines) where had.insert(l.text.lowercased()).inserted { out.append(l.text) }
        return Array(out.prefix(200))
    }

    nonisolated static func keep(_ url: URL) throws -> URL {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + (url.pathExtension.isEmpty ? "mp4" : url.pathExtension))
        try FileManager.default.copyItem(at: url, to: to)
        return to
    }
}

struct ReadingView: View {
    var progress: VideoReader.Progress
    private var words: (String, String) {
        switch progress.stage {
        case .fetching: ("Getting the speech pack", "Your iPhone downloads Apple's English speech pack the first time. After that it works offline.")
        case .listening: ("Listening", "Writing down what's said.")
        case .looking: ("Reading the screen", "Looking for ingredients and amounts in the picture.")
        case .writing: ("Writing the recipe", "Sorting it into ingredients and steps.")
        }
    }
    private var place: Int { switch progress.stage { case .fetching, .listening: 0; case .looking: 1; case .writing: 2 } }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { n in
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Look.line
                            Look.amber.frame(width: g.size.width * (n < place ? 1 : n == place && progress.stage != .fetching ? progress.part : 0))
                        }
                    }
                    .frame(height: 5).clipShape(.capsule)
                }
            }
            .accessibilityHidden(true)
            Text(words.0).font(.largeTitle.weight(.semibold)).foregroundStyle(Look.text)
            Text(words.1).font(.title3).foregroundStyle(Look.soft)
            if progress.stage == .fetching { ProgressView(value: min(1, max(0, progress.part))).tint(Look.amber) }
        }
        .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        .animation(.easeOut(duration: 0.3), value: progress)
    }
}

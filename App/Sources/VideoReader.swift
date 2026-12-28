import AVFoundation
import RecipeEngine
import Speech
import Vision

/// Gets the words out of a video with the phone's own speech and text readers.
enum VideoReader {
    enum Stage: Equatable { case fetching, listening, looking, writing }
    struct Progress: Equatable { var stage: Stage; var part: Double }
    struct Result { var notes: VideoNotes; var picture: CGImage?; var heardNothing: String?; var sawNothing: String? }
    typealias Report = @Sendable (Progress) -> Void

    static func read(_ url: URL, caption: String, report: @escaping Report) async throws -> Result {
        let asset = AVURLAsset(url: url)
        let length = try await asset.load(.duration).seconds
        guard length.isFinite, length > 0 else { throw Trouble.notAVideo }
        guard length <= 60 * 60 else { throw Trouble.tooLong }

        var speech: [TimedText] = [], why: String?
        report(Progress(stage: .listening, part: 0))
        if let track = try await asset.loadTracks(withMediaType: .audio).first {
            let wav = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
            defer { try? FileManager.default.removeItem(at: wav) }
            do {
                try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in eyes.async { c.resume(with: Swift.Result { try saveSound(asset, track, to: wav) }) } }
                speech = try await listen(wav, length: length, report: report)
            } catch is CancellationError { throw CancellationError() } catch { why = error.localizedDescription }
        }
        try Task.checkCancellation()

        var frames: [ScreenFrame] = [], picture: CGImage?, blind: String?
        if try await asset.loadTracks(withMediaType: .video).first != nil { (frames, picture, blind) = try await look(asset, length: length, report: report) }
        try Task.checkCancellation()
        report(Progress(stage: .writing, part: 1))
        return Result(notes: VideoNotes(speech: speech, screen: frames, caption: caption), picture: picture, heardNothing: why, sawNothing: blind)
    }

    enum Trouble: LocalizedError {
        case notAVideo, tooLong, noSound, noSpeechReader, notAllowed, stuck
        var errorDescription: String? {
            switch self {
            case .notAVideo: "That file couldn't be opened as a video."
            case .tooLong: "That video is over an hour long. Trim it to the recipe and try again."
            case .noSound: "The sound in that video couldn't be read."
            case .noSpeechReader: "This device doesn't have Apple's on-device speech reader."
            case .stuck: "The speech reader took too long to answer."
            case .notAllowed: "Speech recognition is switched off for Cookalong in Settings."
            }
        }
    }

    // MARK: Listening

    /// Writes the sound out as plain 16 kHz mono, which every recogniser accepts.
    private static func saveSound(_ asset: AVAsset, _ track: AVAssetTrack, to url: URL) throws {
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16_000, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16,
                                       AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false]
        let reader = try AVAssetReader(asset: asset)
        let out = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
        guard reader.canAdd(out) else { throw Trouble.noSound }
        reader.add(out)
        let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatInt16, interleaved: true)
        guard reader.startReading() else { throw reader.error ?? Trouble.noSound }
        while let sample = out.copyNextSampleBuffer() {
            let count = CMSampleBufferGetNumSamples(sample)
            guard count > 0, let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(count)) else { continue }
            buffer.frameLength = AVAudioFrameCount(count)
            guard CMSampleBufferCopyPCMDataIntoAudioBufferList(sample, at: 0, frameCount: Int32(count), into: buffer.mutableAudioBufferList) == noErr else { continue }
            try file.write(from: buffer)
        }
        if reader.status == .failed { throw reader.error ?? Trouble.noSound }
    }

    /// Tries Apple's best reader first, then the dictation one, then the oldest. All three run on the device.
    private static func listen(_ url: URL, length: Double, report: @escaping Report) async throws -> [TimedText] {
        let wanted = Locale.current.language.languageCode?.identifier == "en" ? Locale.current : Locale(identifier: "en_GB")
        let american = Locale(identifier: "en_US")
        let limit = max(120, length * 3)
        if SpeechTranscriber.isAvailable {
            var locale = await SpeechTranscriber.supportedLocale(equivalentTo: wanted)
            if locale == nil { locale = await SpeechTranscriber.supportedLocale(equivalentTo: american) }
            if let locale {
                note("newest reader, \(locale.identifier)")
                let reader = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
                try await fetch(reader, report)
                return try await giving(limit) {
                    try await run(url, reader) {
                        var all: [TimedText] = []
                        for try await r in reader.results { collect(r.text, r.range, &all); report(Progress(stage: .listening, part: min(1, r.range.end.seconds / length))) }
                        return all
                    }
                }
            }
        }
        var locale = await DictationTranscriber.supportedLocale(equivalentTo: wanted)
        if locale == nil { locale = await DictationTranscriber.supportedLocale(equivalentTo: american) }
        if let locale {
            note("dictation reader, \(locale.identifier)")
            let reader = DictationTranscriber(locale: locale, contentHints: [], transcriptionOptions: [.punctuation], reportingOptions: [], attributeOptions: [.audioTimeRange])
            try await fetch(reader, report)
            return try await giving(limit) {
                try await run(url, reader) {
                    var all: [TimedText] = []
                    for try await r in reader.results { collect(r.text, r.range, &all); report(Progress(stage: .listening, part: min(1, r.range.end.seconds / length))) }
                    return all
                }
            }
        }
        note("oldest reader")
        return try await giving(limit) { try await listenTheOldWay(url, locale: wanted) }
    }

    /// Apple's English speech pack is fetched by the system once, then stays on the phone.
    private static func fetch(_ reader: any SpeechModule, _ report: @escaping Report) async throws {
        guard let request = try await AssetInventory.assetInstallationRequest(supporting: [reader]) else { return }
        note("fetching speech pack")
        report(Progress(stage: .fetching, part: 0))
        let watch = Task { while !Task.isCancelled { try await Task.sleep(for: .seconds(0.5)); report(Progress(stage: .fetching, part: request.progress.fractionCompleted)) } }
        defer { watch.cancel() }
        try await giving(600) { try await request.downloadAndInstall() }
        note("speech pack ready")
        report(Progress(stage: .listening, part: 0))
    }

    private static func run(_ url: URL, _ reader: any SpeechModule, _ gather: @escaping () async throws -> [TimedText]) async throws -> [TimedText] {
        let words = Task { try await gather() }
        let analyzer = SpeechAnalyzer(modules: [reader])
        do {
            return try await withTaskCancellationHandler {
                if let last = try await analyzer.analyzeSequence(from: AVAudioFile(forReading: url)) { try await analyzer.finalizeAndFinish(through: last) }
                else { await analyzer.cancelAndFinishNow() }
                return try await words.value
            } onCancel: { words.cancel() }
        } catch { words.cancel(); await analyzer.cancelAndFinishNow(); throw error }
    }

    private static func collect(_ text: AttributedString, _ whole: CMTimeRange, _ all: inout [TimedText]) {
        var fresh = true
        for run in text.runs {
            let s = String(text[run.range].characters)
            let range = run.audioTimeRange ?? whole
            // "200" can arrive as "2" and "00", and full stops arrive alone: only a real space starts a new word.
            if !fresh, let last = all.last, !(last.text.last?.isWhitespace ?? false), !(s.first?.isWhitespace ?? false) { all[all.count - 1].text += s; all[all.count - 1].end = range.end.seconds }
            else if s.allSatisfy(\.isWhitespace) { if !all.isEmpty { all[all.count - 1].text += " " } }
            else { all.append(TimedText(s, start: range.start.seconds, end: range.end.seconds)) }
            fresh = false
        }
    }

    /// Stops waiting after a while, so the app can carry on with the text it can see.
    /// Counts seconds the app was actually running, so switching apps part way isn't mistaken for a stall. With `beat`, the count restarts whenever that number moves.
    private static func giving<T>(_ seconds: Double, beat: @escaping () -> Int = { 0 }, _ work: @escaping () async throws -> T) async throws -> T {
        let once = Once<T>()
        let task = Task { do { once.finish(.success(try await work())) } catch { once.finish(.failure(error)) } }
        let alarm = Task {
            var idle = 0.0, last = beat()
            while idle < seconds { try await Task.sleep(for: .seconds(1)); let now = beat(); idle = now == last ? idle + 1 : 0; last = now }
            once.finish(.failure(Trouble.stuck)); task.cancel() }
        defer { alarm.cancel() }
        return try await withTaskCancellationHandler { try await withCheckedThrowingContinuation { once.wait($0) } }
            onCancel: { task.cancel(); once.finish(.failure(CancellationError())) }
    }

    /// The first answer wins, whoever gives it.
    private final class Once<T>: @unchecked Sendable {
        private let lock = NSLock()
        private var waiting: CheckedContinuation<T, Error>?, answer: Swift.Result<T, Error>?
        func wait(_ c: CheckedContinuation<T, Error>) {
            lock.lock(); let a = answer; if a == nil { waiting = c }; lock.unlock()
            if let a { c.resume(with: a) }
        }
        func finish(_ r: Swift.Result<T, Error>) {
            lock.lock(); guard answer == nil else { lock.unlock(); return }
            answer = r; let c = waiting; waiting = nil; lock.unlock()
            c?.resume(with: r)
        }
    }

    private static func note(_ s: String) { if ProcessInfo.processInfo.environment["COOKALONG_LOG"] != nil { FileHandle.standardError.write(Data("[\(Date().formatted(date: .omitted, time: .standard))] \(s)\n".utf8)) } }

    /// For devices without the newer reader. Still on the device: nothing is sent to Apple.
    private static func listenTheOldWay(_ url: URL, locale: Locale) async throws -> [TimedText] {
        guard let recogniser = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(locale: Locale(identifier: "en_US")), recogniser.supportsOnDeviceRecognition else { throw Trouble.noSpeechReader }
        let allowed = await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) } }
        guard allowed else { throw Trouble.notAllowed }
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false
        request.addsPunctuation = true
        request.contextualStrings = ["tablespoon", "teaspoon", "garam masala", "cumin", "coriander", "thyme", "simmer", "passata", "soy sauce", "cornflour"]
        return try await withCheckedThrowingContinuation { c in
            var done = false
            recogniser.recognitionTask(with: request) { result, error in
                guard !done else { return }
                if let result, result.isFinal {
                    done = true
                    c.resume(returning: result.bestTranscription.segments.map { TimedText($0.substring, start: $0.timestamp, end: $0.timestamp + $0.duration) })
                } else if let error {
                    done = true
                    // "No speech" is an answer, not a fault: plenty of videos are only music.
                    if (error as NSError).code == 1110 { c.resume(returning: []) } else { c.resume(throwing: error) }
                }
            }
        }
    }

    // MARK: Looking

    private static func look(_ asset: AVAsset, length: Double, report: @escaping Report) async throws -> ([ScreenFrame], CGImage?, String?) {
        let gap = max(0.5, length / 500)
        let times = stride(from: 0.0, to: length, by: gap).map { CMTime(seconds: $0, preferredTimescale: 600) }
        let maker = AVAssetImageGenerator(asset: asset)
        maker.appliesPreferredTrackTransform = true
        maker.maximumSize = CGSize(width: 1280, height: 1280)
        maker.requestedTimeToleranceBefore = CMTime(seconds: gap / 2, preferredTimescale: 600)
        maker.requestedTimeToleranceAfter = CMTime(seconds: gap / 2, preferredTimescale: 600)

        report(Progress(stage: .looking, part: 0))
        let seen = Seen()
        do {
            try await giving(45, beat: { seen.count }) {
                try await withThrowingTaskGroup(of: Void.self) { group in
                    var waiting = 0
                    for await shot in maker.images(for: times) {
                        try Task.checkCancellation()
                        guard case .success(let asked, let image, _) = shot else { seen.skip(); continue }
                        let at = asked.seconds
                        // The finished dish is usually near the start.
                        seen.keep(image, if: at <= min(1.5, length / 3))
                        if waiting >= 2 { try await group.next(); waiting -= 1 }
                        group.addTask {
                            seen.add(ScreenFrame(time: at, lines: try await readWords(image)))
                            report(Progress(stage: .looking, part: min(1, Double(seen.count) / Double(times.count))))
                        }
                        waiting += 1
                    }
                    try await group.waitForAll()
                }
            }
        } catch is CancellationError { throw CancellationError() } catch { return (seen.sorted, seen.picture, error is Trouble ? "The text reader stopped answering." : error.localizedDescription) }
        return (seen.sorted, seen.picture, nil)
    }

    /// What has been read so far, so a stall part way keeps the rest.
    private final class Seen: @unchecked Sendable {
        private let lock = NSLock()
        private var frames: [ScreenFrame] = [], shot: CGImage?, done = 0
        private func locked<R>(_ f: () -> R) -> R { lock.lock(); defer { lock.unlock() }; return f() }
        func add(_ f: ScreenFrame) { locked { frames.append(f); done += 1 } }
        func skip() { locked { done += 1 } }
        func keep(_ i: CGImage, if early: Bool) { locked { if shot == nil || early { shot = i } } }
        var count: Int { locked { done } }
        var picture: CGImage? { locked { shot } }
        var sorted: [ScreenFrame] { locked { frames.sorted { $0.time < $1.time } } }
    }

    /// Reading text blocks its thread, so it gets threads of its own. On Swift's shared ones it can hold up everything, itself included.
    private static let eyes = DispatchQueue(label: "uk.co.jzmxl.cookalong.eyes", qos: .userInitiated, attributes: .concurrent)
    private static func readWords(_ image: CGImage) async throws -> [ScreenLine] {
        try await withCheckedThrowingContinuation { c in eyes.async { c.resume(with: Swift.Result { try autoreleasepool { try words(in: image) } }) } }
    }

    private static func words(in image: CGImage) throws -> [ScreenLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-GB", "en-US"]
        request.usesLanguageCorrection = true
        request.customWords = ["tbsp", "tsp", "ml", "passata", "paneer", "garam", "masala", "gochujang", "cornflour", "orzo"]
        request.minimumTextHeight = 0.012
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { seen in
            guard let best = seen.topCandidates(1).first, best.confidence >= 0.4 else { return nil }
            let b = seen.boundingBox
            return ScreenLine(best.string, x: b.minX, y: 1 - b.maxY, height: b.height)
        }
    }
}

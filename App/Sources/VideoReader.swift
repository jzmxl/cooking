import AVFoundation
import RecipeEngine
import Speech
import Vision

/// Gets the words out of a video with the phone's own speech and text readers.
enum VideoReader {
    enum Stage: Equatable { case fetching, listening, looking, writing }
    struct Progress: Equatable { var stage: Stage; var part: Double }
    struct Result { var notes: VideoNotes; var picture: CGImage?; var heardNothing: String? }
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
                try saveSound(asset, track, to: wav)
                speech = try await listen(wav, length: length, report: report)
            } catch is CancellationError { throw CancellationError() } catch { why = error.localizedDescription }
        }
        try Task.checkCancellation()

        var frames: [ScreenFrame] = [], picture: CGImage?
        if try await asset.loadTracks(withMediaType: .video).first != nil { (frames, picture) = try await look(asset, length: length, report: report) }
        try Task.checkCancellation()
        report(Progress(stage: .writing, part: 1))
        return Result(notes: VideoNotes(speech: speech, screen: frames, caption: caption), picture: picture, heardNothing: why)
    }

    enum Trouble: LocalizedError {
        case notAVideo, tooLong, noSound, noSpeechReader, notAllowed
        var errorDescription: String? {
            switch self {
            case .notAVideo: "That file couldn't be opened as a video."
            case .tooLong: "That video is over an hour long. Trim it to the recipe and try again."
            case .noSound: "The sound in that video couldn't be read."
            case .noSpeechReader: "This device doesn't have Apple's on-device speech reader."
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

    private static func listen(_ url: URL, length: Double, report: @escaping Report) async throws -> [TimedText] {
        let wanted = Locale.current.language.languageCode?.identifier == "en" ? Locale.current : Locale(identifier: "en_GB")
        if SpeechTranscriber.isAvailable {
            var found = await SpeechTranscriber.supportedLocale(equivalentTo: wanted)
            if found == nil { found = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_US")) }
            if let locale = found {
                let transcriber = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
                // Apple's English speech pack is fetched by the system once, then stays on the phone.
                if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                    report(Progress(stage: .fetching, part: 0))
                    try await request.downloadAndInstall()
                    report(Progress(stage: .listening, part: 0))
                }
                let words = Task { () throws -> [TimedText] in
                    var all: [TimedText] = []
                    for try await result in transcriber.results where result.isFinal {
                        for run in result.text.runs {
                            let s = String(result.text[run.range].characters)
                            let range = run.audioTimeRange ?? result.range
                            // Full stops and word endings come as their own bits: keep them on the word.
                            if let first = s.first, !first.isWhitespace, !all.isEmpty, !first.isLetter, !first.isNumber { all[all.count - 1].text += s } else { all.append(TimedText(s, start: range.start.seconds, end: range.end.seconds)) }
                        }
                        report(Progress(stage: .listening, part: min(1, result.range.end.seconds / length)))
                    }
                    return all
                }
                let analyzer = SpeechAnalyzer(modules: [transcriber])
                do {
                    try await withTaskCancellationHandler {
                        if let last = try await analyzer.analyzeSequence(from: AVAudioFile(forReading: url)) { try await analyzer.finalizeAndFinish(through: last) }
                        else { await analyzer.cancelAndFinishNow() }
                    } onCancel: { words.cancel() }
                } catch { words.cancel(); throw error }
                return try await words.value
            }
        }
        return try await listenTheOldWay(url, locale: wanted)
    }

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

    private static func look(_ asset: AVAsset, length: Double, report: @escaping Report) async throws -> ([ScreenFrame], CGImage?) {
        let gap = max(0.5, length / 500)
        let times = stride(from: 0.0, to: length, by: gap).map { CMTime(seconds: $0, preferredTimescale: 600) }
        let maker = AVAssetImageGenerator(asset: asset)
        maker.appliesPreferredTrackTransform = true
        maker.maximumSize = CGSize(width: 1280, height: 1280)
        maker.requestedTimeToleranceBefore = CMTime(seconds: gap / 2, preferredTimescale: 600)
        maker.requestedTimeToleranceAfter = CMTime(seconds: gap / 2, preferredTimescale: 600)

        report(Progress(stage: .looking, part: 0))
        var frames: [ScreenFrame] = [], picture: CGImage?, done = 0
        try await withThrowingTaskGroup(of: ScreenFrame.self) { group in
            var waiting = 0
            for await shot in maker.images(for: times) {
                try Task.checkCancellation()
                guard case .success(let asked, let image, _) = shot else { done += 1; continue }
                let at = asked.seconds
                // The finished dish is usually near the start.
                if picture == nil || at <= min(1.5, length / 3) { picture = image }
                if waiting >= 3, let f = try await group.next() { frames.append(f); waiting -= 1; done += 1; report(Progress(stage: .looking, part: Double(done) / Double(times.count))) }
                group.addTask { try autoreleasepool { ScreenFrame(time: at, lines: try words(in: image)) } }
                waiting += 1
            }
            for try await f in group { frames.append(f); done += 1; report(Progress(stage: .looking, part: Double(done) / Double(times.count))) }
        }
        return (frames.sorted { $0.time < $1.time }, picture)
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

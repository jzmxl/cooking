import AVFoundation
import ExpoModulesCore
import Speech
import UIKit

public class VideoReaderModule: Module {
  public func definition() -> ModuleDefinition {
    Name("VideoReader")

    AsyncFunction("duration") { (url: URL) -> Double in
      let asset = AVURLAsset(url: url)
      guard try await !asset.loadTracks(withMediaType: .video).isEmpty else { throw UnreadableVideo() }
      return try await asset.load(.duration).seconds
    }

    AsyncFunction("stills") { (url: URL, times: [Double], maxSide: Double) -> [String] in
      let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
      generator.appliesPreferredTrackTransform = true
      generator.maximumSize = CGSize(width: maxSide, height: maxSide)
      // Exact times, so that asking again for a larger copy gives the same picture.
      generator.requestedTimeToleranceBefore = .zero
      generator.requestedTimeToleranceAfter = .zero
      var files: [String] = []
      for time in times {
        let image = try await generator.image(at: CMTime(seconds: time, preferredTimescale: 600)).image
        guard let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) else { throw UnreadableVideo() }
        let file = temporaryFile("jpg")
        try data.write(to: file)
        files.append(file.absoluteString)
      }
      return files
    }

    AsyncFunction("transcribe") { (url: URL) -> [String: Any] in
      guard let audio = try await extractAudio(url) else { return ["status": "none"] }
      defer { try? FileManager.default.removeItem(at: audio) }
      #if targetEnvironment(simulator)
      return ["status": "unsupported"]
      #else
      return await transcribe(audio)
      #endif
    }
  }
}

final class UnreadableVideo: Exception {
  override var reason: String { "That video couldn't be read. Try another copy of it." }
}

private func temporaryFile(_ type: String) -> URL {
  FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).\(type)")
}

/// Speech recognition reads audio files, not videos. Returns nil if there is no sound.
private func extractAudio(_ url: URL) async throws -> URL? {
  let asset = AVURLAsset(url: url)
  if try await asset.loadTracks(withMediaType: .audio).isEmpty { return nil }
  guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else { throw UnreadableVideo() }
  let file = temporaryFile("m4a")
  export.outputURL = file
  export.outputFileType = .m4a
  await export.export()
  guard export.status == .completed else { throw UnreadableVideo() }
  return file
}

/// Uses only on-device recognition, so the sound never leaves the phone.
private func transcribe(_ audio: URL) async -> [String: Any] {
  guard let recognizer = SFSpeechRecognizer(), recognizer.supportsOnDeviceRecognition else { return ["status": "unsupported"] }
  let allowed = await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0) } }
  guard allowed == .authorized else { return ["status": "denied"] }
  guard recognizer.isAvailable else { return ["status": "failed"] }

  let request = SFSpeechURLRecognitionRequest(url: audio)
  request.requiresOnDeviceRecognition = true
  request.shouldReportPartialResults = true
  request.addsPunctuation = true
  recognizer.queue = OperationQueue()
  recognizer.queue.maxConcurrentOperationCount = 1

  let collector = SpeechCollector()
  collector.recognizer = recognizer
  let segments: [Spoken]? = await withCheckedContinuation { done in
    collector.finish = { done.resume(returning: $0) }
    // Give up on a recogniser that goes quiet, keeping what it heard.
    collector.watch()
    collector.task = recognizer.recognitionTask(with: request) { result, error in
      collector.receive(result, error)
    }
  }
  guard let segments else { return ["status": "failed"] }
  return segments.isEmpty ? ["status": "none"] : ["status": "ok", "lines": lines(segments)]
}

struct Spoken {
  let start: Double
  let end: Double
  let text: String
}

private final class SpeechCollector: @unchecked Sendable {
  var finish: (([Spoken]?) -> Void)?
  var task: SFSpeechRecognitionTask?
  /// Held so that it lives as long as the task does.
  var recognizer: SFSpeechRecognizer?
  private var heard: [Spoken] = []
  private var lastNews = Date()
  private let lock = NSLock()

  func receive(_ result: SFSpeechRecognitionResult?, _ error: Error?) {
    lock.lock()
    defer { lock.unlock() }
    lastNews = Date()
    // Only finished phrases have reliable times. After a pause the recogniser may start afresh
    // or repeat everything so far; replacing from the first new time onwards handles both.
    if let result, result.isFinal || result.speechRecognitionMetadata != nil {
      let new = result.bestTranscription.segments.map { Spoken(start: $0.timestamp, end: $0.timestamp + $0.duration, text: $0.substring) }
      if let first = new.first { heard = heard.filter { $0.start < first.start } + new }
    }
    if let error {
      let e = error as NSError
      let silent = e.domain == "kAFAssistantErrorDomain" && e.code == 1110
      end(heard.isEmpty && !silent ? nil : heard)
    } else if result?.isFinal == true {
      end(heard)
    }
  }

  func watch() {
    DispatchQueue.global().asyncAfter(deadline: .now() + 5) { [weak self] in
      guard let self else { return }
      self.lock.lock()
      defer { self.lock.unlock() }
      if self.finish == nil { return }
      if Date().timeIntervalSince(self.lastNews) > 45 {
        self.end(self.heard.isEmpty ? nil : self.heard)
      } else {
        self.watch()
      }
    }
  }

  private func end(_ value: [Spoken]?) {
    let done = finish
    finish = nil
    task?.cancel()
    done?(value)
  }
}

/// Joins words into short lines, broken at pauses.
private func lines(_ words: [Spoken]) -> [[String: Any]] {
  var out: [(start: Double, end: Double, words: [String])] = []
  for w in words {
    if let last = out.last, w.start - last.end < 1.2, last.words.count < 14 {
      out[out.count - 1].words.append(w.text)
      out[out.count - 1].end = w.end
    } else {
      out.append((w.start, w.end, [w.text]))
    }
  }
  return out.map { ["start": $0.start, "text": $0.words.joined(separator: " ")] }
}

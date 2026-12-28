import Foundation
import RecipeEngine
import Speech

// Runs the app's own video reader on a Mac: ReadVideo <video> [caption]
let args = CommandLine.arguments
setenv("COOKALONG_LOG", "1", 1)
print("NEWEST READER:", SpeechTranscriber.isAvailable, await SpeechTranscriber.supportedLocales.count, "DICTATION:", await DictationTranscriber.supportedLocales.count)
setvbuf(stdout, nil, _IONBF, 0)
let result = try await VideoReader.read(URL(fileURLWithPath: args[1]), caption: args.count > 2 ? args[2] : "") { _ in }
print("SPEECH PROBLEM:", result.heardNothing ?? "none")
print("TEXT PROBLEM:", result.sawNothing ?? "none", "| frames", result.notes.screen.count)
print("HEARD:", result.notes.speech.map(\.text).joined(separator: " "))
print("SEEN:", Set(result.notes.screen.flatMap { $0.lines.map(\.text) }).sorted().joined(separator: " | "))
let recipe = RecipeEngine.read(result.notes)
print("----\n" + recipe.plainText + "\n----")
for s in recipe.steps { print(s.text, "| needs", s.needs, "| timers", s.timers.map(\.seconds)) }
print("TO CHECK:", recipe.ingredients.filter { $0.check != nil }.map { $0.name + ": " + $0.check! })

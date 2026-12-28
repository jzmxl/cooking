import Foundation

/// Words heard in the video, with when they were said (seconds).
public struct TimedText: Codable, Sendable, Equatable {
    public var text: String
    public var start: Double
    public var end: Double
    public init(_ text: String, start: Double = 0, end: Double = 0) {
        self.text = text; self.start = start; self.end = end
    }
}

/// One line of text seen on screen. Positions run 0 to 1 from the top left.
public struct ScreenLine: Codable, Sendable, Equatable {
    public var text: String
    public var x: Double
    public var y: Double
    public var height: Double
    public init(_ text: String, x: Double = 0.1, y: Double = 0.5, height: Double = 0.04) {
        self.text = text; self.x = x; self.y = y; self.height = height
    }
}

/// Everything read from one frame of the video.
public struct ScreenFrame: Codable, Sendable, Equatable {
    public var time: Double
    public var lines: [ScreenLine]
    public init(time: Double, lines: [ScreenLine]) { self.time = time; self.lines = lines }
}

/// All the app managed to get out of a video, before it is understood.
public struct VideoNotes: Codable, Sendable {
    public var speech: [TimedText]
    public var screen: [ScreenFrame]
    public var caption: String
    public init(speech: [TimedText] = [], screen: [ScreenFrame] = [], caption: String = "") {
        self.speech = speech; self.screen = screen; self.caption = caption
    }
}

public struct Ingredient: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id = UUID()
    public var name: String
    public var amount: String
    /// "For the sauce", when the caption splits the list up.
    public var group: String?
    /// Why this line wants a second look, in plain words.
    public var check: String?
    public init(name: String, amount: String = "", group: String? = nil, check: String? = nil) {
        self.name = name; self.amount = amount; self.group = group; self.check = check
    }
    public var line: String { RecipeEngineText.phrase(amount, name) }
}

public struct StepTimer: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id = UUID()
    public var seconds: Int
    public init(seconds: Int) { self.seconds = seconds }
}

public struct Step: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id = UUID()
    public var text: String
    public var needs: [String]
    public var timers: [StepTimer]
    /// Seconds into the video where this happens, when it is known.
    public var start: Double?
    public init(text: String, needs: [String] = [], timers: [StepTimer] = [], start: Double? = nil) {
        self.text = text; self.needs = needs; self.timers = timers; self.start = start
    }
}

public struct Recipe: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id = UUID()
    public var title: String
    public var serves: String?
    public var minutes: Int?
    public var ingredients: [Ingredient]
    public var steps: [Step]
    /// Things the cook should know about how this was put together.
    public var notes: [String]
    public init(title: String, serves: String? = nil, minutes: Int? = nil, ingredients: [Ingredient] = [],
                steps: [Step] = [], notes: [String] = []) {
        self.title = title; self.serves = serves; self.minutes = minutes
        self.ingredients = ingredients; self.steps = steps; self.notes = notes
    }
    public var isEmpty: Bool { ingredients.isEmpty && steps.isEmpty }
    public var toCheck: Int { ingredients.filter { $0.check != nil }.count }

    /// The recipe as plain words, for sharing.
    public var plainText: String {
        var out = [title]
        if let serves { out.append(serves) }
        if !ingredients.isEmpty {
            out += ["", "Ingredients"]
            var group: String?
            for i in ingredients {
                if i.group != group, let g = i.group { out.append(g) }
                group = i.group
                out.append("- " + i.line)
            }
        }
        if !steps.isEmpty { out += ["", "Method"] + steps.enumerated().map { "\($0 + 1). \($1.text)" } }
        return out.joined(separator: "\n")
    }
}

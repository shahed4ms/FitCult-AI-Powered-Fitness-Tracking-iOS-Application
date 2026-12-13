import Foundation

enum HealthWorkoutKind: String, CaseIterable, Codable, Identifiable {
    case strength = "Strength training", functional = "Functional strength"
    case walk = "Walking", run = "Running", cycle = "Cycling", swim = "Swimming"
    case elliptical = "Elliptical", row = "Rowing", stairs = "Stairs", cardio = "Mixed cardio"
    case flexibility = "Flexibility", yoga = "Yoga", pilates = "Pilates", other = "Other"

    var id: Self { self }

    static func suggested(for workout: Workout) -> Self {
        switch workout.category {
        case .strength: return .strength
        case .mobility:
            if workout.name.localizedCaseInsensitiveContains("yoga") { return .yoga }
            if workout.name.localizedCaseInsensitiveContains("pilates") { return .pilates }
            return .flexibility
        case .cardio:
            let words = Set(workout.name.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init))
            if !words.isDisjoint(with: ["run", "running", "jog", "jogging"]) { return .run }
            if !words.isDisjoint(with: ["walk", "walking"]) { return .walk }
            if !words.isDisjoint(with: ["cycle", "cycling", "bike", "biking"]) { return .cycle }
            if !words.isDisjoint(with: ["swim", "swimming"]) { return .swim }
            if !words.isDisjoint(with: ["row", "rowing"]) { return .row }
            if words.contains("elliptical") { return .elliptical }
            if !words.isDisjoint(with: ["stair", "stairs", "stairmaster"]) { return .stairs }
            return .cardio
        }
    }
}

struct HealthWorkoutDetails: Codable, Equatable {
    let kind: HealthWorkoutKind
    let end: Date
    let minutes: Int

    var start: Date { end.addingTimeInterval(-Double(minutes) * 60) }

    func isValid(for workout: Workout, now: Date = .now, calendar: Calendar = .current) -> Bool {
        (1...1440).contains(minutes) && end <= now &&
            calendar.isDate(end, inSameDayAs: workout.date)
    }
}

struct HealthShareReceipt: Codable, Equatable {
    let details: HealthWorkoutDetails
    let version: Int
    var completed: Bool

    static func preparing(_ details: HealthWorkoutDetails, previous: Self?) -> Self {
        if let previous, details == previous.details { return previous }
        return Self(details: details, version: (previous?.version ?? 0) + 1, completed: false)
    }
}

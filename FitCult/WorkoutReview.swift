import Foundation

enum LoadUnit: String, CaseIterable, Codable, Identifiable {
    case kg, lbs
    var id: Self { self }

    func kilograms(_ amount: Double) -> Double { self == .kg ? amount : amount * 0.45359237 }
    func enteredValue(from kilograms: Double) -> Double { self == .kg ? kilograms : kilograms / 0.45359237 }
}

enum ProfileGender: String, CaseIterable, Codable, Identifiable {
    case female = "Female", male = "Male", nonbinary = "Nonbinary", undisclosed = "Prefer not to say"
    var id: Self { self }
}

enum BodyBuild: String, CaseIterable, Codable, Identifiable {
    case narrow = "Smaller frame", medium = "Medium frame", wide = "Broader frame", undisclosed = "Skip"
    var id: Self { self }
}

enum TrainingGoal: String, CaseIterable, Codable, Identifiable {
    case muscle = "Build muscle", endurance = "Improve endurance", strength = "Get stronger", fitness = "General fitness"
    var id: Self { self }
    var icon: String {
        switch self {
        case .muscle: "dumbbell"
        case .endurance: "figure.run"
        case .strength: "bolt"
        case .fitness: "heart"
        }
    }
}

enum MuscleArea: String, CaseIterable, Codable, Identifiable {
    case chest = "Chest", back = "Back", shoulders = "Shoulders", arms = "Arms"
    case adductors = "Inner thighs"
    case belly = "Belly", core = "Core", glutes = "Glutes", quads = "Quads", hamstrings = "Hamstrings", calves = "Calves"
    var id: Self { self }

    var planFocus: Focus {
        switch self {
        case .chest, .back, .shoulders, .arms: .upper
        case .belly, .core: .core
        case .glutes, .quads, .hamstrings, .calves, .adductors: .lower
        }
    }
}

struct MuscleTargets {
    let primary: [MuscleArea]
    let supporting: [MuscleArea]

    static func forExercise(_ name: String) -> Self? {
        let exercise = Exercise.named(name)
        if let targets = exercise?.targets { return targets }
        let key = ExerciseSuggestion.key(exercise?.name ?? name)
        guard !key.isEmpty else { return nil }
        let padded = " " + key + " "
        return patterns.first { entry in entry.names.contains { padded.contains(" " + $0 + " ") } }?.targets
    }

    private static let patterns: [(names: [String], targets: Self)] = [
        (["pike push up"], .init(primary: [.shoulders], supporting: [.arms])),
        (["prone w raise"], .init(primary: [.back], supporting: [.shoulders])),
        (["bench press", "push up", "push ups", "pushups", "pushup", "chest press", "chest fly", "pec deck", "pec fly"], .init(primary: [.chest], supporting: [.shoulders, .arms])),
        (["crunch", "crunches", "sit up", "sit ups", "leg raise", "leg raises", "ab wheel"], .init(primary: [.belly], supporting: [.core])),
        (["side plank", "side planks"], .init(primary: [.core], supporting: [])),
        (["dead bug", "dead bugs", "plank", "planks"], .init(primary: [.core], supporting: [.belly])),
        (["hip thrust", "hip thrusts", "glute bridge", "glute bridges"], .init(primary: [.glutes], supporting: [.hamstrings])),
        (["romanian deadlift", "rdl", "deadlift", "deadlifts"], .init(primary: [.hamstrings, .glutes], supporting: [.back, .core])),
        (["squat", "squats", "leg press", "lunge", "lunges", "split squat"], .init(primary: [.quads, .glutes], supporting: [.hamstrings, .core])),
        (["leg curl", "hamstring curl"], .init(primary: [.hamstrings], supporting: [])),
        (["leg extension", "leg extensions"], .init(primary: [.quads], supporting: [])),
        (["calf raise", "calf raises", "jump rope", "skipping"], .init(primary: [.calves], supporting: [])),
        (["lat pulldown", "pulldown", "pull up", "pull ups", "pullups", "chin up", "chin ups", "row", "rows", "rowing", "band pull apart", "band pull aparts"], .init(primary: [.back], supporting: [.arms, .shoulders])),
        (["shoulder press", "overhead press", "military press", "lateral raise", "lateral raises", "face pull"], .init(primary: [.shoulders], supporting: [.arms, .back])),
        (["bicep curl", "biceps curl", "bicep curls", "biceps curls", "hammer curl", "barbell curl", "dumbbell curl", "curls", "tricep pushdown", "triceps pushdown", "tricep extension", "triceps extension"], .init(primary: [.arms], supporting: [])),
        (["stationary bike", "cycling", "exercise bike", "biking"], .init(primary: [.quads], supporting: [.glutes, .calves])),
        (["brisk walk", "walking", "walk", "treadmill", "elliptical", "running", "run", "jog", "jogging"], .init(primary: [.quads, .calves], supporting: [.glutes, .hamstrings])),
        (["90 90 hip switches", "hip switches"], .init(primary: [.glutes], supporting: [])),
        (["bird dog"], .init(primary: [.core], supporting: [.glutes, .back])),
        (["march in place"], .init(primary: [.quads], supporting: [.calves, .core])),
        (["jumping jack", "jumping jacks"], .init(primary: [.calves], supporting: [.glutes, .shoulders])),
        (["cat cow"], .init(primary: [.back], supporting: [.core])),
        (["open book rotation"], .init(primary: [.back], supporting: [.chest]))
    ]
}

struct WorkoutReview {
    struct AreaActivity: Identifiable {
        let area: MuscleArea
        let primary: Int
        let supporting: Int

        var id: MuscleArea { area }
        var total: Int { primary + supporting }
    }

    let primary: [MuscleArea]
    let supporting: [MuscleArea]
    let unmapped: [String]
    let areas: [AreaActivity]

    init(_ workouts: [Workout]) {
        var primaryCounts: [MuscleArea: Int] = [:]
        var supportingCounts: [MuscleArea: Int] = [:]
        var unknown: [String] = []

        for workout in workouts {
            let targets: MuscleTargets?
            if let manual = workout.muscleAreas, !manual.isEmpty {
                targets = MuscleTargets(primary: manual, supporting: [])
            } else {
                targets = MuscleTargets.forExercise(workout.name)
            }
            guard let targets else {
                if !unknown.contains(workout.name) { unknown.append(workout.name) }
                continue
            }
            for area in Set(targets.primary) { primaryCounts[area, default: 0] += 1 }
            for area in Set(targets.supporting).subtracting(targets.primary) { supportingCounts[area, default: 0] += 1 }
        }
        primary = Self.ranked(primaryCounts)
        supporting = Self.ranked(supportingCounts).filter { primaryCounts[$0] == nil }
        unmapped = unknown
        areas = MuscleArea.allCases.compactMap { area -> AreaActivity? in
            let entry = AreaActivity(area: area, primary: primaryCounts[area, default: 0],
                                     supporting: supportingCounts[area, default: 0])
            return entry.total > 0 ? entry : nil
        }.sorted {
            if $0.total == $1.total { return $0.area.rawValue < $1.area.rawValue }
            return $0.total > $1.total
        }
    }

    private static func ranked(_ counts: [MuscleArea: Int]) -> [MuscleArea] {
        MuscleArea.allCases.filter { counts[$0] != nil }.sorted {
            let left = counts[$0, default: 0], right = counts[$1, default: 0]
            return left == right ? $0.rawValue < $1.rawValue : left > right
        }
    }
}

enum WorkoutDay {
    static func editedDate(_ day: Date, original: Date?, now: Date = .now, calendar: Calendar = .current) -> Date {
        if let original, calendar.isDate(day, inSameDayAs: original) { return original }
        if calendar.isDate(day, inSameDayAs: now) { return now }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? calendar.startOfDay(for: day)
    }
}

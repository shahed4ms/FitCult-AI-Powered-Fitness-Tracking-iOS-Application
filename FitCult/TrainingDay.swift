import Foundation

enum TrainingDay: String, CaseIterable, Identifiable {
    case chest = "Chest", back = "Back", shoulders = "Shoulders", legs = "Legs", arms = "Arms"
    case glutes = "Glutes", hamstrings = "Hamstrings", calves = "Calves", core = "Abs & Core"
    case push = "Push Day", pull = "Pull Day", upper = "Upper Body", full = "Full Body"

    var id: Self { self }

    var title: String {
        switch self {
        case .chest, .back, .shoulders, .arms, .glutes, .hamstrings, .calves: rawValue + " Day"
        case .legs: "Leg Day"
        default: rawValue
        }
    }

    var targets: [TrainingDayTarget] {
        switch self {
        case .chest: [.chest, .chestFly, .chestVariation]
        case .back: [.back, .upperBack, .lowerBack]
        case .shoulders: [.shoulders, .sideShoulders, .rearShoulders]
        case .arms: [.biceps, .triceps, .forearms]
        case .glutes: [.glutes, .outerHips]
        case .hamstrings: [.hamstrings, .hamstringHinge]
        case .calves: [.calves, .bentKneeCalves]
        case .legs: [.quads, .hamstrings, .glutes, .calves, .innerThighs]
        case .push: [.chest, .shoulders, .triceps]
        case .pull: [.back, .rearShoulders, .biceps]
        case .upper: [.chest, .back, .shoulders, .biceps, .triceps]
        case .core: [.abs, .core]
        case .full: [.quads, .glutes, .chest, .back, .core]
        }
    }
}

enum TrainingDayTarget: String, Identifiable {
    case quads = "Quads", hamstrings = "Hamstrings", glutes = "Glutes", calves = "Calves", innerThighs = "Inner thighs"
    case chest = "Chest", shoulders = "Shoulders", triceps = "Triceps"
    case back = "Back", rearShoulders = "Rear shoulders", biceps = "Biceps"
    case abs = "Abs", core = "Core stability"
    case chestFly = "Fly or squeeze", chestVariation = "Second press"
    case upperBack = "Upper back", lowerBack = "Lower back"
    case sideShoulders = "Side shoulders", forearms = "Forearms"
    case outerHips = "Outer hips", hamstringHinge = "Hip hinge", bentKneeCalves = "Bent-knee calves"

    var id: Self { self }

    func exercises(homeOnly: Bool) -> [WorkoutSetSuggestion] {
        let gym: [(String, Int)]
        let home: [(String, Int)]
        switch self {
        case .quads:
            gym = [("Leg press", 10), ("Hack squat", 8), ("Leg extension", 12)]
            home = [("Bodyweight squat", 10), ("Reverse lunge", 8)]
        case .hamstrings:
            gym = [("Seated leg curl", 12), ("Dumbbell Romanian deadlift", 10), ("Lying leg curl", 12)]
            home = [("Hamstring walkout", 6)]
        case .glutes:
            gym = [("Hip thrust", 10), ("Cable glute kickback", 12)]
            home = [("Glute bridge", 12), ("Single-leg glute bridge", 8)]
        case .calves:
            gym = [("Standing machine calf raise", 12), ("Seated calf raise", 12)]
            home = [("Calf raise", 12)]
        case .innerThighs:
            gym = [("Hip adduction machine", 12), ("Sumo deadlift", 8)]
            home = [("Side-lying hip adduction", 10)]
        case .chest:
            gym = [("Machine chest press", 10), ("Dumbbell bench press", 8)]
            home = [("Push-up", 6)]
        case .shoulders:
            gym = [("Dumbbell shoulder press", 8), ("Machine shoulder press", 10)]
            home = [("Pike push-up", 5)]
        case .triceps:
            gym = [("Triceps pushdown", 12), ("Dumbbell overhead triceps extension", 10)]
            home = [("Close-grip push-up", 6)]
        case .back:
            gym = [("Lat pulldown", 10), ("Cable row", 10), ("One-arm dumbbell row", 8)]
            home = [("Prone W raise", 10)]
        case .rearShoulders:
            gym = [("Reverse pec deck", 12), ("Cable face pull", 12)]
            home = [("Prone T raise", 10)]
        case .biceps:
            gym = [("Bicep curl", 10), ("Cable bicep curl", 10)]
            home = [("Self-resisted bicep curl", 8)]
        case .abs:
            gym = [("Cable crunch", 10), ("Ab crunch machine", 10)]
            home = [("Crunch", 8), ("Reverse crunch", 8)]
        case .chestFly:
            gym = [("Cable fly", 12), ("Pec deck fly", 12), ("Dumbbell fly", 10)]
            home = [("Palm press", 10)]
        case .chestVariation:
            gym = [("Incline dumbbell press", 8), ("Incline machine chest press", 10)]
            home = [("Wide push-up", 6)]
        case .upperBack:
            gym = [("Chest-supported machine row", 10), ("Barbell bent-over row", 8)]
            home = [("Prone T raise", 10)]
        case .lowerBack:
            gym = [("Back extension", 10)]
            home = [("Bird dog", 8)]
        case .sideShoulders:
            gym = [("Dumbbell lateral raise", 12), ("Cable lateral raise", 12)]
            home = [("Self-resisted lateral raise", 8)]
        case .forearms:
            gym = [("Hammer curl", 10)]
            home = [("Self-resisted wrist curl", 10)]
        case .outerHips:
            gym = [("Hip abduction machine", 12)]
            home = [("Side-lying leg raise", 10)]
        case .hamstringHinge:
            gym = [("Barbell Romanian deadlift", 8), ("Kettlebell deadlift", 10)]
            home = [("Bodyweight good morning", 10)]
        case .bentKneeCalves:
            gym = [("Seated calf raise", 12)]
            home = [("Bent-knee calf raise", 12)]
        case .core:
            gym = [("Pallof press", 8), ("Cable wood chop", 8)]
            home = [("Dead bug", 8), ("Bird dog", 8)]
        }

        return (homeOnly ? home : gym + home).compactMap { name, reps in
            guard let exercise = Exercise.named(name), !homeOnly || exercise.noEquipment else { return nil }
            return WorkoutSetSuggestion(exercise: exercise, sets: 2, reps: reps)
        }
    }
}

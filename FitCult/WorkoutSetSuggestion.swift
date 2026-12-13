import Foundation

struct WorkoutSetSuggestion: Identifiable {
    let exercise: Exercise
    let sets: Int
    let reps: Int

    var id: String { exercise.id }
    var dose: String { "\(sets) sets × \(reps) reps" }

    var routineExercise: RoutineExercise {
        RoutineExercise(name: exercise.name, category: exercise.category, sets: sets,
                        reps: reps, unit: .kg, notes: "")
    }

    static func exercises(for area: MuscleArea, homeOnly: Bool) -> [Self] {
        let home: [(String, Int)]
        let gym: [(String, Int)]
        switch area {
        case .chest:
            home = [("Push-up", 6)]
            gym = [("Machine chest press", 10), ("Cable fly", 10)]
        case .back:
            home = [("Prone W raise", 10), ("Bird dog", 6)]
            gym = [("Cable row", 10), ("Lat pulldown", 8)]
        case .shoulders:
            home = [("Pike push-up", 5), ("Prone W raise", 10)]
            gym = [("Band pull-apart", 10), ("Dumbbell bench press", 8)]
        case .arms:
            home = [("Push-up", 6), ("Pike push-up", 5)]
            gym = [("Bicep curl", 10), ("Triceps pushdown", 10)]
        case .belly:
            home = [("Crunch", 8), ("Dead bug", 6)]
            gym = []
        case .core:
            home = [("Bird dog", 6), ("Dead bug", 6)]
            gym = [("Goblet squat", 8)]
        case .glutes:
            home = [("Glute bridge", 10), ("Reverse lunge", 6)]
            gym = [("Hip thrust", 8)]
        case .quads:
            home = [("Bodyweight squat", 8), ("Reverse lunge", 6)]
            gym = [("Leg press", 10), ("Leg extension", 10)]
        case .hamstrings:
            home = [("Glute bridge", 10), ("Reverse lunge", 6)]
            gym = [("Kettlebell deadlift", 8)]
        case .calves:
            home = [("Calf raise", 12)]
            gym = [("Seated calf raise", 12)]
        case .adductors:
            home = [("Side-lying hip adduction", 8)]
            gym = [("Hip adduction machine", 10)]
        }
        let selection = homeOnly ? home : Array((gym + home).prefix(3))
        return selection.compactMap { name, reps in
            guard let exercise = Exercise.catalog.first(where: { $0.name == name }) else { return nil }
            return Self(exercise: exercise, sets: 2, reps: reps)
        }
    }
}

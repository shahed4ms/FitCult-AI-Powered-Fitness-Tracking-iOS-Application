import Foundation

struct ExerciseSuggestion: Identifiable {
    let name: String
    let category: Category
    var aliases: [String] = []

    var id: String { Self.key(name) }

    static func matches(_ query: String, workouts: [Workout], routines: [WorkoutRoutine], limit: Int = 7) -> [Self] {
        let prefix = key(query)
        guard !prefix.isEmpty, limit > 0 else { return [] }
        let logged = workouts.reversed().map { Self(name: $0.name, category: $0.category) }
        let templates = routines.flatMap { $0.exercises.map { Self(name: $0.name, category: $0.category) } }
        let catalog = Exercise.catalog.map { Self(name: $0.name, category: $0.category, aliases: $0.aliases) }
        var seen = Set<String>()
        let ranked = (catalog + common + templates + logged).compactMap { exercise -> (ExerciseSuggestion, Int)? in
            let name = exercise.id
            guard !name.isEmpty, seen.insert(name).inserted else { return nil }
            if exercise.aliases.isEmpty, let canonical = Exercise.named(name), canonical.id != exercise.name {
                return nil
            }
            let names = [name] + exercise.aliases.map(key)
            if names.contains(prefix) { return (exercise, 0) }
            if names.contains(where: { $0.hasPrefix(prefix) }) { return (exercise, 1) }
            let terms = prefix.split(separator: " ")
            if names.contains(where: { name in
                let words = name.split(separator: " ")
                return terms.allSatisfy { term in words.contains { $0.hasPrefix(term) } }
            }) { return (exercise, 2) }
            return nil
        }
        return ranked.sorted {
            if $0.1 != $1.1 { return $0.1 < $1.1 }
            return $0.0.name.localizedStandardCompare($1.0.name) == .orderedAscending
        }.prefix(limit).map(\.0)
    }

    static func key(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .joined(separator: " ")
    }

    private static let common: [Self] = {
        let strength = ["Barbell bench press", "Barbell squat", "Bicep curl", "Calf raise", "Chest press",
                        "Deadlift", "Dumbbell row", "Hamstring curl", "Leg extension", "Lunge",
                        "Overhead press", "Plank", "Pull-up", "Push-up", "Romanian deadlift", "Shoulder press",
                        "Triceps pushdown"]
        let cardio = ["Cycling", "Elliptical", "Jump rope", "Rowing", "Running", "Stair climbing", "Swimming", "Treadmill walk"]
        return strength.map { Self(name: $0, category: .strength) }
            + cardio.map { Self(name: $0, category: .cardio) }
    }()
}

struct RoutineExercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var category: Category
    var minutes: Int?
    var sets: Int?
    var reps: Int?
    var load: Double?
    var unit: LoadUnit
    var notes: String
    var muscleAreas: [MuscleArea]?

    func workout(at date: Date) -> Workout {
        Workout(name: name, date: date, category: category, minutes: minutes ?? 0,
                sets: sets, reps: reps, load: load, notes: notes, loadUnit: category == .strength ? unit : nil,
                muscleAreas: muscleAreas)
    }
}

struct WorkoutRoutine: Identifiable, Codable {
    var id = UUID()
    var name: String
    var exercises: [RoutineExercise]

    static let homePresets: [Self] = [
        home("Full-body strength", exercises: [
            ("Bodyweight squat", nil, 2, 8), ("Push-up", nil, 2, 6), ("Glute bridge", nil, 2, 8)
        ]),
        home("Low-impact cardio", exercises: [
            ("March in place", 3, nil, nil), ("Jumping jack", 2, nil, nil), ("March in place", 2, nil, nil)
        ], notes: "Use the step-out version for jumping jacks."),
        home("Core and mobility", exercises: [
            ("Dead bug", nil, 2, 6), ("Bird dog", nil, 2, 6), ("Cat–cow", 2, nil, nil)
        ])
    ]

    private static func home(_ name: String, exercises: [(String, Int?, Int?, Int?)], notes: String = "") -> Self {
        let entries = exercises.compactMap { name, minutes, sets, reps -> RoutineExercise? in
            guard let exercise = Exercise.catalog.first(where: { $0.name == name && $0.noEquipment }) else { return nil }
            return RoutineExercise(name: exercise.name, category: exercise.category, minutes: minutes,
                                   sets: sets, reps: reps, unit: .kg, notes: notes)
        }
        return Self(name: name, exercises: entries)
    }
}

struct ExerciseDraft: Identifiable {
    var id = UUID()
    var name = ""
    var category = Category.strength
    var minutes = ""
    var sets = ""
    var reps = ""
    var load = ""
    var unit = LoadUnit.kg
    var notes = ""
    var areas: Set<MuscleArea> = []
    var included = true

    init() {}

    init(exercise: RoutineExercise) {
        id = exercise.id
        name = exercise.name
        category = exercise.category
        minutes = exercise.minutes.map(String.init) ?? ""
        sets = exercise.sets.map(String.init) ?? ""
        reps = exercise.reps.map(String.init) ?? ""
        load = exercise.load.map(numberText) ?? ""
        unit = exercise.unit
        notes = exercise.notes
        areas = Set(exercise.muscleAreas ?? [])
    }

    init(workout: Workout) {
        self.init(exercise: RoutineExercise(
            id: workout.id, name: workout.name, category: workout.category,
            minutes: workout.minutes > 0 ? workout.minutes : nil, sets: workout.sets, reps: workout.reps,
            load: workout.load, unit: workout.loadUnit ?? .kg, notes: workout.notes, muscleAreas: workout.muscleAreas
        ))
    }

    func exercise(requiresResults: Bool) -> RoutineExercise? {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean.count <= 100,
              minutes.isEmpty || (1...1440).contains(Int(minutes) ?? 0) else { return nil }

        let duration = Int(minutes)
        let strength = category == .strength
        let setCount = strength ? Int(sets) : nil
        let repCount = strength ? Int(reps) : nil
        let weight = strength ? decimal(load) : nil
        if strength {
            guard sets.isEmpty || (1...500).contains(setCount ?? 0),
                  reps.isEmpty || (1...1000).contains(repCount ?? 0),
                  load.isEmpty || (0...2000.000001).contains(weight.map(unit.kilograms) ?? -1) else { return nil }
        }
        if requiresResults && duration == nil && setCount == nil && repCount == nil { return nil }

        return RoutineExercise(id: id, name: clean, category: category, minutes: duration,
                               sets: setCount, reps: repCount, load: weight, unit: unit, notes: notes,
                               muscleAreas: areas.isEmpty ? nil : MuscleArea.allCases.filter(areas.contains))
    }

}

func numberText(_ value: Double) -> String {
    value.formatted(.number.grouping(.never).precision(.fractionLength(0...6)))
}

func decimal(_ text: String) -> Double? {
    guard let value = try? Double(text, format: .number), value.isFinite else { return nil }
    return value
}

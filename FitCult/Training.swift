import Foundation
import Observation

struct Athlete: Codable {
    var name: String
    var age: Int
    var height: Double
    var weight: Double
    var bodyFat: Double?
    var weeklyGoal: Int = 3
    var gender: ProfileGender? = nil
    var build: BodyBuild? = nil
    var targetBodyFat: Double? = nil
    var trainingGoal: TrainingGoal? = nil
    var focusAreas: [MuscleArea]? = nil
    var preferredMinutes: Int? = nil
}

enum Focus: String, CaseIterable, Identifiable, Codable {
    case full = "Full body", lower = "Hips & legs", core = "Core", upper = "Upper body"
    var id: Self { self }
    var icon: String {
        switch self {
        case .full: "figure.strengthtraining.functional"
        case .lower: "figure.step.training"
        case .core: "figure.core.training"
        case .upper: "dumbbell"
        }
    }
}

enum Category: String, CaseIterable, Codable {
    case strength = "Strength", cardio = "Cardio", mobility = "Mobility"
    var icon: String {
        switch self {
        case .strength: "dumbbell"
        case .cardio: "figure.run"
        case .mobility: "figure.cooldown"
        }
    }
}

struct Exercise: Identifiable {
    let name: String
    let category: Category
    let focus: Focus
    let muscles: String
    let equipment: String
    let benefit: String
    let steps: [String]
    var noEquipment = false
    var aliases: [String] = []
    var targets: MuscleTargets? = nil
    var equipmentLabel: String {
        if noEquipment && equipment != "No equipment" { return "No equipment · \(equipment)" }
        return equipment
    }
    var id: String { name }

    var searchNames: [String] { [name] + aliases }

    static func search(_ query: String, category: Category? = nil, noEquipment: Bool = false) -> [Self] {
        let key = ExerciseSuggestion.key(query)
        let terms = key.split(separator: " ")
        let filtered = catalog.filter { exercise in
            guard (!noEquipment || exercise.noEquipment), (category == nil || exercise.category == category) else { return false }
            if terms.isEmpty { return true }
            let fields = (exercise.searchNames + [exercise.muscles, exercise.equipmentLabel,
                                                 exercise.focus.rawValue, exercise.category.rawValue]).map(ExerciseSuggestion.key)
            return terms.allSatisfy { word in fields.contains { $0.contains(word) } }
        }
        guard !terms.isEmpty else { return filtered }
        var prioritized: [Self] = []
        var other: [Self] = []
        for exercise in filtered {
            if exercise.searchNames.contains(where: { ExerciseSuggestion.key($0) == key }) {
                prioritized.append(exercise)
            } else {
                other.append(exercise)
            }
        }
        return prioritized + other
    }

    static func named(_ name: String) -> Self? {
        names[ExerciseSuggestion.key(name)]
    }

    private static let names: [String: Self] = {
        var result: [String: Self] = [:]
        for exercise in catalog { result[ExerciseSuggestion.key(exercise.name)] = exercise }
        for exercise in catalog {
            for alias in exercise.aliases where result[ExerciseSuggestion.key(alias)] == nil {
                result[ExerciseSuggestion.key(alias)] = exercise
            }
        }
        return result
    }()

    static let catalog: [Self] = [
        .init(name: "Goblet squat", category: .strength, focus: .lower, muscles: "Quads, glutes, core", equipment: "Dumbbell", benefit: "Builds leg strength and control through a squat.", steps: ["Hold one dumbbell close to your chest.", "Sit between your hips and keep your feet planted.", "Stand by pushing evenly through both feet."]),
        .init(name: "Hip thrust", category: .strength, focus: .lower, muscles: "Glutes, hamstrings", equipment: "Bench and optional padded barbell", benefit: "Trains hip extension and glute strength.", steps: ["Brace a stable bench and place your upper back against it.", "Plant your feet and push through your heels.", "Lift until your hips align with your shoulders and knees, then lower slowly."]),
        .init(name: "Leg press", category: .strength, focus: .lower, muscles: "Quads, glutes, hamstrings", equipment: "Leg press machine", benefit: "Trains leg drive with back support.", steps: ["Adjust the seat so your back and hips stay on the pad.", "Set feet about shoulder-width apart and release the safety when ready.", "Lower under control, press without snapping the knees, and re-engage the safety."]),
        .init(name: "Dead bug", category: .strength, focus: .core, muscles: "Deep abdominals, hip stabilizers", equipment: "Mat optional", benefit: "Builds trunk control while moving the arms and legs.", steps: ["Lie on your back with knees above hips and arms up.", "Exhale and reach opposite arm and leg away.", "Keep the ribs down and switch sides slowly."], noEquipment: true),
        .init(name: "Side plank", category: .strength, focus: .core, muscles: "Obliques, glutes", equipment: "Mat optional", benefit: "Builds lateral trunk stability.", steps: ["Set your elbow under your shoulder.", "Use bent knees or stacked feet and lift your hips.", "Breathe steadily, then repeat on the other side."], noEquipment: true),
        .init(name: "Dumbbell bench press", category: .strength, focus: .upper, muscles: "Chest, triceps, front shoulders", equipment: "Flat bench and dumbbells", benefit: "Builds upper-body pushing strength.", steps: ["Lie on a stable bench with feet flat and weights above the chest.", "Lower the weights with elbows angled slightly toward your ribs.", "Press up smoothly with wrists over elbows."]),
        .init(name: "Lat pulldown", category: .strength, focus: .upper, muscles: "Lats, upper back, biceps", equipment: "Lat pulldown machine", benefit: "Builds vertical pulling strength.", steps: ["Set the thigh pad snugly and choose a manageable load.", "Pull the bar toward your upper chest by driving elbows down.", "Return slowly without leaning back farther."]),
        .init(name: "Cable row", category: .strength, focus: .upper, muscles: "Mid back, lats, biceps", equipment: "Seated cable row", benefit: "Builds upper-back strength through a horizontal pull.", steps: ["Sit tall with knees slightly bent and feet braced.", "Pull the handle to your lower ribs.", "Reach forward under control while keeping your torso steady."]),
        .init(name: "Brisk walk", category: .cardio, focus: .full, muscles: "Legs and cardiovascular system", equipment: "Walking shoes or treadmill", benefit: "Builds aerobic endurance at a low impact.", steps: ["Start at a relaxed pace.", "Pick up the pace until you can talk but would struggle to sing.", "Ease back down to cool off."]),
        .init(name: "Stationary bike", category: .cardio, focus: .lower, muscles: "Quads, glutes, cardiovascular system", equipment: "Stationary bike", benefit: "Builds endurance with low impact.", steps: ["Set the seat so the knee stays slightly bent at the bottom of the pedal stroke.", "Start at low resistance and pedal smoothly.", "Gradually increase effort, then cool down at an easy pace."]),
        .init(name: "90/90 hip switches", category: .mobility, focus: .lower, muscles: "Hip rotators and glutes", equipment: "Mat optional", benefit: "Practices controlled hip rotation.", steps: ["Sit with both knees bent and hands behind you if needed.", "Guide both knees toward one side through a comfortable range.", "Return through the center and switch sides."], noEquipment: true),
        .init(name: "Open book rotation", category: .mobility, focus: .upper, muscles: "Upper back and chest", equipment: "Mat optional", benefit: "Improves upper-back rotation.", steps: ["Lie on your side with knees stacked and arms extended.", "Open the top arm toward the other side without lifting your knees.", "Return slowly and repeat on both sides."], noEquipment: true),
        .init(name: "Machine chest press", category: .strength, focus: .upper, muscles: "Chest, triceps, front shoulders", equipment: "Chest press machine", benefit: "Trains a horizontal push with back support.", steps: ["Set the seat so the handles are around mid-chest height.", "Press forward while keeping your back against the pad.", "Return the handles smoothly through a comfortable range."], aliases: ["Chest press", "Chest press machine", "Seated chest press"]),
        .init(name: "Leg extension", category: .strength, focus: .lower, muscles: "Quads", equipment: "Leg extension machine", benefit: "Trains the front of the thigh through knee extension.", steps: ["Set the knee near the machine's pivot and the roller above the ankle.", "Straighten the knee smoothly through a comfortable range.", "Lower the pad without letting the weight stack drop."]),
        .init(name: "Kettlebell deadlift", category: .strength, focus: .lower, muscles: "Glutes, hamstrings, back", equipment: "Kettlebell", benefit: "Practices a hip hinge with the load close to your body.", steps: ["Place the bell between your feet.", "Hinge at the hips and take a firm grip with both hands.", "Stand tall, then hinge and lower the bell under control."]),
        .init(name: "Band pull-apart", category: .strength, focus: .upper, muscles: "Upper back and rear shoulders", equipment: "Resistance band", benefit: "Trains upper-back control and shoulder movement.", steps: ["Hold a light band at chest height.", "Keep your elbows slightly unlocked and widen your hands.", "Return slowly without letting the band snap back."]),
        .init(name: "Bicep curl", category: .strength, focus: .upper, muscles: "Biceps, forearms", equipment: "Dumbbells",
              benefit: "Trains the muscles that bend your elbows.",
              steps: ["Hold the dumbbells by your sides.", "Curl them while keeping your elbows near your ribs.", "Lower the dumbbells slowly."]),
        .init(name: "Elliptical", category: .cardio, focus: .lower, muscles: "Legs and cardiovascular system", equipment: "Elliptical trainer", benefit: "Builds aerobic endurance with guided, low-impact strides.", steps: ["Use the stationary handles to step onto the pedals.", "Begin at low resistance and maintain a comfortable rhythm.", "Slow down to a full stop before stepping off."])
    ] + homeExercises + expandedCatalog

    private static let homeExercises: [Self] = [
        .init(name: "Bodyweight squat", category: .strength, focus: .lower, muscles: "Quads, glutes, core",
              equipment: "No equipment", benefit: "Trains the legs through a squat using body weight.",
              steps: ["Stand with feet about shoulder-width apart.",
                      "Bend at the hips and knees, keeping your heels on the floor.",
                      "Straighten your legs to stand. Use a range you can control."], noEquipment: true),
        .init(name: "Push-up", category: .strength, focus: .upper, muscles: "Chest, triceps, front shoulders",
              equipment: "No equipment", benefit: "Trains upper-body pushing strength.",
              steps: ["Put hands slightly wider than shoulder-width. Keep knees on the floor for an easier version.",
                      "Bend your elbows and lower your chest while keeping your trunk steady.",
                      "Press back up and repeat."], noEquipment: true),
        .init(name: "Reverse lunge", category: .strength, focus: .lower, muscles: "Quads, glutes, hamstrings",
              equipment: "No equipment", benefit: "Trains one leg at a time and challenges balance.",
              steps: ["Step one foot backwards and keep your front foot planted.",
                      "Bend both knees through a comfortable range.",
                      "Drive through the front foot to stand, then switch legs."], noEquipment: true),
        .init(name: "Glute bridge", category: .strength, focus: .lower, muscles: "Glutes, hamstrings",
              equipment: "No equipment", benefit: "Trains hip extension from the floor.",
              steps: ["Lie on your back with knees bent and feet flat.",
                      "Press through your feet and lift your hips without arching your lower back.",
                      "Lower your hips under control."], noEquipment: true),
        .init(name: "Forearm plank", category: .strength, focus: .core, muscles: "Abdominals, shoulders",
              equipment: "No equipment", benefit: "Practices keeping the trunk steady during a hold.",
              steps: ["Put your elbows under your shoulders and rest on your toes or knees.",
                      "Keep your head, shoulders, and hips in line while breathing steadily.",
                      "Lower to the floor when you can no longer maintain your position."], noEquipment: true),
        .init(name: "Bird dog", category: .strength, focus: .core, muscles: "Core, glutes, back",
              equipment: "No equipment", benefit: "Trains trunk control while the arms and legs move.",
              steps: ["Start with hands under shoulders and knees under hips.",
                      "Reach one arm and the opposite leg out while keeping your hips level.",
                      "Return to the start under control, then switch sides."], noEquipment: true),
        .init(name: "March in place", category: .cardio, focus: .lower, muscles: "Hip flexors, quads, calves",
              equipment: "No equipment", benefit: "Raises your heart rate in a small space.",
              steps: ["Stand tall and lift one knee at a time to a comfortable height.",
                      "Swing your arms naturally as you alternate legs.",
                      "Keep the pace steady and adjust it to your comfort."], noEquipment: true),
        .init(name: "Jumping jack", category: .cardio, focus: .full, muscles: "Calves, hips, shoulders",
              equipment: "No equipment", benefit: "Combines a quick whole-body movement with cardio.",
              steps: ["Start with feet together and arms at your sides.",
                      "Hop your feet apart as you raise your arms, then return to the start.",
                      "For a lower-impact version, step one foot out at a time instead of hopping."], noEquipment: true),
        .init(name: "Crunch", category: .strength, focus: .core, muscles: "Abdominals",
              equipment: "No equipment", benefit: "Trains the front abdominal muscles through a small curl.",
              steps: ["Lie on your back with knees bent and feet flat.", "Exhale and curl your shoulders a little away from the floor.",
                      "Lower slowly without pulling on your neck."], noEquipment: true),
        .init(name: "Calf raise", category: .strength, focus: .lower, muscles: "Calves",
              equipment: "No equipment", benefit: "Trains the muscles that lift your heels.",
              steps: ["Stand with feet about hip-width apart.",
                      "Lift your heels slowly, then lower them under control.",
                      "Use a wall for balance if needed."], noEquipment: true),
        .init(name: "Pike push-up", category: .strength, focus: .upper, muscles: "Shoulders, triceps",
              equipment: "No equipment", benefit: "Trains a shoulder-focused push using body weight.",
              steps: ["Place hands and feet on the floor and lift your hips.",
                      "Bend your elbows and bring your head toward the floor through a comfortable range.",
                      "Press back up. Keep the range small while learning."], noEquipment: true),
        .init(name: "Prone W raise", category: .strength, focus: .upper, muscles: "Upper back, rear shoulders",
              equipment: "No equipment", benefit: "Trains upper-back and shoulder control from the floor.",
              steps: ["Lie face down and bend your elbows to form a W.",
                      "Lift your hands and elbows slightly while keeping your neck relaxed.",
                      "Lower slowly, then repeat."], noEquipment: true),
        .init(name: "Cat–cow", category: .mobility, focus: .core, muscles: "Back, abdominals",
              equipment: "No equipment", benefit: "Practices gentle movement through the spine.",
              steps: ["Start on hands and knees with a relaxed neck.",
                      "Exhale and gently round your back.",
                      "Inhale and gently move the other way. Keep the range comfortable."], noEquipment: true)
    ]
}

struct Workout: Identifiable, Codable {
    var id = UUID()
    var name: String
    var date: Date
    var category: Category
    var minutes: Int
    var sets: Int?
    var reps: Int?
    var load: Double?
    var notes: String
    var loadUnit: LoadUnit? = nil
    var muscleAreas: [MuscleArea]? = nil
    var healthShare: HealthShareReceipt? = nil
    var elapsedSeconds: Int? = nil
    var totalReps: Int { reps.map { (sets ?? 1) * $0 } ?? 0 }
    var volume: Double { Double(totalReps) * (load.map { (loadUnit ?? .kg).kilograms($0) } ?? 0) }

    var logDetail: String {
        var details: [String] = []
        if let reps {
            details.append(sets.map { "\($0) × \(reps)" } ?? "\(reps) reps")
        } else if let sets {
            details.append("\(sets) sets")
        }
        if let load {
            details.append("\(load.formatted(.number.precision(.fractionLength(0...3)))) \((loadUnit ?? .kg).rawValue)")
        }
        if let elapsedSeconds {
            details.append(Duration.seconds(elapsedSeconds).formatted(.time(pattern: .minuteSecond)))
        } else if minutes > 0 {
            details.append("\(minutes) min")
        }
        return details.isEmpty ? category.rawValue : details.joined(separator: " · ")
    }
}

struct Measurement: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var weight: Double
    var bodyFat: Double?
}

struct PlanDay: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var title: String
    var detail: String
    var complete = false
}

struct TrainingPlan: Codable {
    var focus: Focus
    var weeks: Int
    var meals: Bool
    var days: [PlanDay]

    static func make(focus: Focus, weeks: Int, meals: Bool, start: Date = .now, calendar: Calendar = .current) -> Self {
        let sessions: [[String]]
        switch focus {
        case .full:
            sessions = [["Goblet squat", "Cable row"], ["Dumbbell bench press", "Dead bug"], ["Hip thrust", "Lat pulldown"]]
        case .lower:
            sessions = [["Goblet squat", "Hip thrust"], ["Leg press", "90/90 hip switches"], ["Goblet squat", "Dead bug"]]
        case .core:
            sessions = [["Dead bug", "Side plank"], ["Goblet squat", "Dead bug"], ["Side plank", "Cable row"]]
        case .upper:
            sessions = [["Dumbbell bench press", "Cable row"], ["Lat pulldown", "Open book rotation"], ["Dumbbell bench press", "Lat pulldown"]]
        }
        let focusDays = [0, 2, 4]
        let days = (0..<(7 * weeks)).compactMap { index -> PlanDay? in
            guard let date = calendar.date(byAdding: .day, value: index, to: calendar.startOfDay(for: start)) else { return nil }
            let day = index % 7
            if let slot = focusDays.firstIndex(of: day) {
                let dose = switch index / 7 {
                case 0: "Start with two easy sets per strength movement."
                case 1: "Repeat two sets and aim for smoother reps."
                case 2: "Add a set if the previous week felt comfortable."
                default: "Repeat your best comfortable workload and review progress."
                }
                return PlanDay(date: date, title: sessions[slot].joined(separator: " + "), detail: dose)
            }
            if day == 1 || day == 5 {
                return PlanDay(date: date, title: "Brisk walk", detail: "Try 15–25 minutes at a conversational pace.")
            }
            return PlanDay(date: date, title: "Recovery", detail: "Rest or take an easy walk if you feel like moving.")
        }
        return Self(focus: focus, weeks: weeks, meals: meals, days: days)
    }
}

struct MealMenu {
    let breakfast: String
    let lunch: String
    let dinner: String

    static func forDay(_ index: Int) -> Self {
        menus[index % menus.count]
    }

    private static let menus: [Self] = [
        .init(breakfast: "Yogurt or soy yogurt with oats and fruit", lunch: "Dal, rice and mixed vegetables", dinner: "Tofu or egg bhurji with spinach and roti"),
        .init(breakfast: "Idli, sambar and fruit", lunch: "Chana, roti and cucumber", dinner: "Grilled paneer or fish with beans and rice"),
        .init(breakfast: "Moong dal chilla with tomato chutney", lunch: "Rajma, rice and carrot salad", dinner: "Lentil soup with whole-grain toast and greens"),
        .init(breakfast: "Vegetable poha with peanuts", lunch: "Curd or soy yogurt rice with chickpeas and cucumber", dinner: "Chickpea and vegetable curry with millet"),
        .init(breakfast: "Peanut butter toast, banana and milk or soy milk", lunch: "Sambar, brown rice and a vegetable poriyal", dinner: "Tofu or chicken with roasted vegetables and roti"),
        .init(breakfast: "Vegetable upma with curd or soy yogurt", lunch: "Moong dal khichdi with spinach", dinner: "Paneer or tofu peppers with rice"),
        .init(breakfast: "Besan dosa with fruit", lunch: "Chickpea and cucumber bowl with millet", dinner: "Vegetable pulao with dal and salad")
    ]
}

struct DayActivity: Identifiable {
    var id: Date { date }
    var date: Date
    var minutes: Int
    var workoutCount: Int
}

struct ActivitySummary {
    let workouts: [Workout]
    var minutes: Int { workouts.reduce(0) { $0 + $1.minutes } }
    var volume: Double { workouts.reduce(0) { $0 + $1.volume } }
    var reps: Int { workouts.reduce(0) { $0 + $1.totalReps } }
}

struct ChatMessage: Identifiable, Codable {
    var id = UUID()
    var user: Bool
    var text: String
    var source: String? = nil
}

struct ScheduledExercise: Identifiable, Codable, Sendable {
    var id = UUID()
    let sourceID: UUID
    let workout: Workout

    init(copying workout: Workout, to day: Date, calendar: Calendar = .current) {
        sourceID = workout.id
        var copy = workout
        copy.id = id
        copy.date = calendar.startOfDay(for: day)
        copy.healthShare = nil
        self.workout = copy
    }
}

struct TrainingData: Codable, Sendable {
    var athlete: Athlete?
    var workouts: [Workout] = []
    var measurements: [Measurement] = []
    var plan: TrainingPlan?
    var messages: [ChatMessage] = []
    private var savedRoutines: [WorkoutRoutine]? = nil
    private var savedSchedule: [ScheduledExercise]? = nil

    var schedule: [ScheduledExercise] {
        get { savedSchedule ?? [] }
        set { savedSchedule = newValue }
    }

    var routines: [WorkoutRoutine] {
        get { savedRoutines ?? [] }
        set { savedRoutines = newValue }
    }
}

@Observable @MainActor
final class TrainingStore {
    private let file: URL
    private(set) var data: TrainingData
    var storageError: String?
    var coachPending = false
    private var canWrite = true

    enum Load: Sendable {
        case ready(TrainingData), unreadable
    }

    convenience init(file: URL = URL.applicationSupportDirectory.appending(path: "Fit Cult/training.json")) {
        self.init(file: file, loaded: Self.read(file: file))
    }

    init(file: URL, loaded: Load) {
        self.file = file
        switch loaded {
        case .ready(let decoded):
            data = decoded
        case .unreadable:
            data = TrainingData()
            canWrite = false
            storageError = "Fit Cult could not read the saved data on this device."
        }
    }

    nonisolated static func read(file: URL) -> Load {
        do {
            return .ready(try JSONDecoder().decode(TrainingData.self, from: Data(contentsOf: file)))
        } catch CocoaError.fileReadNoSuchFile {
            return .ready(TrainingData())
        } catch {
            return .unreadable
        }
    }

    @discardableResult
    func save(_ change: (inout TrainingData) -> Void) -> Bool {
        guard canWrite else {
            storageError = "This change could not be saved because the existing data is unreadable."
            return false
        }
        var updated = data
        change(&updated)
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(updated).write(to: file, options: [.atomic, .completeFileProtectionUnlessOpen])
            data = updated
            return true
        } catch {
            storageError = "Fit Cult could not save this change. Please try again."
            return false
        }
    }

    func scheduledExercises(on day: Date, calendar: Calendar = .current) -> [ScheduledExercise] {
        data.schedule.filter { calendar.isDate($0.workout.date, inSameDayAs: day) }
    }

    func copyWorkout(_ id: UUID, to day: Date, calendar: Calendar = .current) -> Bool {
        guard let source = data.workouts.first(where: { $0.id == id })
                ?? data.schedule.first(where: { $0.id == id })?.workout,
              !calendar.isDate(source.date, inSameDayAs: day)
        else { return false }
        let origin = data.schedule.first(where: { $0.id == id })?.sourceID ?? id
        if scheduledExercises(on: day, calendar: calendar).contains(where: { $0.sourceID == origin }) {
            return true
        }
        var template = source
        template.id = origin
        let copy = ScheduledExercise(copying: template, to: day, calendar: calendar)
        return save { $0.schedule.append(copy) }
    }

    func summary(for date: Date = .now, calendar: Calendar = .current) -> ActivitySummary {
        ActivitySummary(workouts: data.workouts.filter { calendar.isDate($0.date, inSameDayAs: date) })
    }

    func week(ending date: Date = .now, calendar: Calendar = .current) -> [DayActivity] {
        let end = calendar.startOfDay(for: date)
        let totals = Dictionary(grouping: data.workouts) { calendar.startOfDay(for: $0.date) }
        return (-6...0).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: end) else { return nil }
            let activity = ActivitySummary(workouts: totals[day, default: []])
            return DayActivity(date: day, minutes: activity.minutes, workoutCount: activity.workouts.count)
        }
    }
}

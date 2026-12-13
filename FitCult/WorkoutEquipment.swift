import Foundation

struct WorkoutEquipment: Identifiable {
    enum Kind: String, CaseIterable {
        case freeWeights = "Free weights", machine = "Machines", cardio = "Cardio", accessories = "Accessories"

        var icon: String {
            switch self {
            case .freeWeights: "dumbbell"
            case .machine: "figure.strengthtraining.traditional"
            case .cardio: "heart.circle"
            case .accessories: "square.stack"
            }
        }
    }

    let name: String
    let kind: Kind
    let icon: String
    let use: String
    let targets: String
    let steps: [String]
    let exerciseNames: [String]
    var id: String { name }

    var exercises: [Exercise] { exerciseNames.compactMap { name in Exercise.catalog.first { $0.name == name } } }
    static func forExercise(_ exercise: Exercise) -> [Self] {
        catalog.filter { $0.exerciseNames.contains(exercise.id) }
    }

    static let catalog: [Self] = [
        .init(name: "Dumbbells", kind: .freeWeights, icon: "dumbbell",
              use: "Handheld weights for squats, presses and other strength exercises.",
              targets: "Depends on the lift, including legs, chest and arms",
              steps: ["Choose a load you can lift and lower under control.",
                      "Grip the handles with your wrists in line with your forearms.",
                      "Move through a comfortable range and set the weights down under control."],
              exerciseNames: ["Goblet squat", "Dumbbell bench press", "Bicep curl", "Incline dumbbell press", "Dumbbell fly",
                              "One-arm dumbbell row", "Dumbbell shoulder press", "Dumbbell lateral raise", "Dumbbell front raise",
                              "Hammer curl", "Dumbbell overhead triceps extension", "Triceps kickback", "Dumbbell walking lunge",
                              "Dumbbell step-up", "Dumbbell Romanian deadlift"]),
        .init(name: "Barbell", kind: .freeWeights, icon: "dumbbell.fill",
              use: "A straight bar that lets both sides move the same load together.",
              targets: "Depends on the lift, including glutes and legs",
              steps: ["Start with the unloaded bar or a manageable load. Load both sides evenly and secure the plates with collars.",
                      "For hip thrusts, place a pad over the bar and brace the bench before starting.",
                      "Lower the bar fully before unloading."],
              exerciseNames: ["Hip thrust", "Barbell bench press", "Barbell bent-over row", "Barbell overhead press",
                              "Barbell back squat", "Barbell front squat", "Conventional deadlift", "Sumo deadlift",
                              "Barbell Romanian deadlift"]),
        .init(name: "Kettlebell", kind: .freeWeights, icon: "figure.strengthtraining.functional",
              use: "A handled weight for movements such as deadlifts, squats and carries.",
              targets: "Glutes, hamstrings and grip for deadlifts",
              steps: ["Start with the bell on the floor between your feet.",
                      "Hinge at your hips and take a firm grip with both hands.",
                      "Stand tall with the bell close to you, then lower it under control."],
              exerciseNames: ["Kettlebell deadlift", "Kettlebell swing"]),
        .init(name: "Flat workout bench", kind: .accessories, icon: "rectangle.bottomthird.inset.filled",
              use: "A stable surface for supported lifts and hip thrusts.",
              targets: "Chest, shoulders and triceps for presses, or glutes for hip thrusts",
              steps: ["Make sure the bench is stable. If it's adjustable, lock the backrest in its flat setting.",
                      "For a press, lie with feet planted and your head, upper back and hips supported.",
                      "For hip thrusts, secure the bench so it can't slide before resting your upper back against it."],
              exerciseNames: ["Dumbbell bench press", "Hip thrust"]),
        .init(name: "Leg press machine", kind: .machine, icon: "figure.step.training",
              use: "Lets you practice a loaded leg press with your torso supported.",
              targets: "Quads, glutes and hamstrings",
              steps: ["Adjust the seat or backrest and read the machine's instructions for its safety stops.",
                      "Place both feet firmly on the platform. Keep your hips and back against the pad.",
                      "Press smoothly without locking your knees. Lower only while your hips stay supported, then reset the safety stops where applicable."],
              exerciseNames: ["Leg press"]),
        .init(name: "Lat pulldown machine", kind: .machine, icon: "figure.strengthtraining.traditional",
              use: "Provides adjustable resistance for a downward pull.",
              targets: "Lats, upper back and biceps",
              steps: ["Set the thigh pad so you can stay seated securely and choose a light load to start.",
                      "With your chest tall, pull the bar down in front of you toward your upper chest.",
                      "Let your arms extend slowly without swinging your torso or pulling behind your neck."],
              exerciseNames: ["Lat pulldown", "Seated neutral-grip pulldown"]),
        .init(name: "Seated cable row", kind: .machine, icon: "figure.rower",
              use: "Adds resistance to a pulling motion across the body.",
              targets: "Mid-back, lats and biceps",
              steps: ["Select a load and check that the handle is attached securely.",
                      "Place your feet on the supports and sit tall with a slight knee bend.",
                      "Pull toward your lower ribs without rocking your torso. Return the handle slowly."],
              exerciseNames: ["Cable row"]),
        .init(name: "Cable station", kind: .machine, icon: "figure.strengthtraining.traditional",
              use: "An adjustable pulley system for flyes, raises, curls, and other resistance exercises.",
              targets: "Depends on the attachment, pulley height, and movement.",
              steps: ["Select the load before moving the handles.",
                      "Set the pulley height and check that the attachment clip is closed.",
                      "Keep the cable path clear and return the stack under control."],
              exerciseNames: ["Cable fly", "Low-to-high cable fly", "High-to-low cable fly", "Straight-arm cable pulldown",
                              "Cable lateral raise", "Cable face pull", "Cable bicep curl", "Triceps pushdown",
                              "Overhead cable triceps extension", "Cable glute kickback", "Cable crunch",
                              "Pallof press", "Cable wood chop"]),
        .init(name: "Pec deck machine", kind: .machine, icon: "figure.strengthtraining.traditional",
              use: "Supports chest flyes and, on dual-purpose machines, reverse flyes.",
              targets: "Chest for flyes, rear shoulders and upper back for reverse flyes.",
              steps: ["Adjust the seat for a comfortable shoulder-height start.",
                      "Set the arms to the position specified for the movement.",
                      "Move through a controlled range without letting the weight stack drop."],
              exerciseNames: ["Pec deck fly", "Reverse pec deck"]),
        .init(name: "Chest press machine", kind: .machine, icon: "figure.arms.open",
              use: "Supports your back during a horizontal push.",
              targets: "Chest, front shoulders and triceps",
              steps: ["Adjust the seat so the handles begin around mid-chest height.",
                      "Keep your feet planted and your back supported. Press forward without locking your elbows.",
                      "Return slowly and stop at a comfortable position for your shoulders."],
              exerciseNames: ["Machine chest press", "Incline machine chest press"]),
        .init(name: "Leg extension machine", kind: .machine, icon: "figure.walk.motion",
              use: "Adds resistance to straightening the knee from a seated position.",
              targets: "Quads",
              steps: ["Sit with your back supported and line up your knees with the machine's pivot.",
                      "Adjust the roller to rest across the lower shin, above the ankle.",
                      "Straighten your legs through a comfortable range, then lower the pad slowly."],
              exerciseNames: ["Leg extension"]),
        .init(name: "Treadmill", kind: .cardio, icon: "figure.run",
              use: "Provides an indoor surface for walking or running at an adjustable pace.",
              targets: "Legs and cardiovascular endurance",
              steps: ["Stand on the side rails, attach the safety clip if provided and start at a slow speed.",
                      "Step onto the moving belt when ready and increase the speed gradually.",
                      "Slow down and stop the belt before stepping off."],
              exerciseNames: ["Brisk walk", "Treadmill walk", "Incline treadmill walk", "Treadmill run"]),
        .init(name: "Stationary bike", kind: .cardio, icon: "figure.indoor.cycle",
              use: "Lets you build aerobic endurance with seated, low-impact pedaling.",
              targets: "Quads, glutes and cardiovascular endurance",
              steps: ["Set the saddle so your knee is slightly bent at the lowest pedal position.",
                      "Check the seat and handlebars are locked, then begin with low resistance.",
                      "Pedal smoothly and reduce the resistance before stopping."],
              exerciseNames: ["Stationary bike"]),
        .init(name: "Elliptical trainer", kind: .cardio, icon: "figure.elliptical",
              use: "Provides continuous cardio using guided foot pedals.",
              targets: "Legs and cardiovascular endurance",
              steps: ["Hold the stationary handles while stepping onto the pedals.",
                      "Start with low resistance and keep both feet supported on the pedals.",
                      "Slow to a stop before stepping off, using the stationary handles for support."],
              exerciseNames: ["Elliptical"]),
        .init(name: "Exercise mat", kind: .accessories, icon: "square.stack",
              use: "Cushions your body during floor strength and mobility exercises.",
              targets: "Depends on the exercise, including belly, core and hips",
              steps: ["Place the mat on a dry, flat surface and check that it doesn't slide.",
                      "Position yourself in the center with room for your arms and legs.",
                      "Use a stable position and move through the exercise at a controlled pace."],
              exerciseNames: ["Dead bug", "Side plank", "90/90 hip switches", "Open book rotation"]),
        .init(name: "Resistance band", kind: .accessories, icon: "circle.dotted",
              use: "Adds elastic resistance for controlled strength and mobility movements.",
              targets: "Upper back and rear shoulders for pull-aparts",
              steps: ["Check the band for tears and choose light tension to start.",
                      "For a pull-apart, hold it at chest height with elbows slightly unlocked.",
                      "Pull your hands apart under control and slowly return without letting the band snap back."],
              exerciseNames: ["Band pull-apart"])
    ]
}

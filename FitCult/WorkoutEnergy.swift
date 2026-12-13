import Foundation

enum WorkoutReviewPeriod: String, CaseIterable, Identifiable {
    case day = "Day", week = "Week", month = "Month"

    var id: Self { self }

    func interval(containing date: Date, calendar: Calendar = .current) -> DateInterval? {
        let component: Calendar.Component = switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }
        return calendar.dateInterval(of: component, for: date)
    }
}

struct WorkoutEnergy {
    let activeCalories: ClosedRange<Double>?
    let timedEntries: Int
    let totalEntries: Int

    var calorieLabel: String? {
        guard let range = activeCalories else { return nil }
        let low = range.lowerBound.rounded(.down).formatted(.number.precision(.fractionLength(0)))
        let high = range.upperBound.rounded(.up).formatted(.number.precision(.fractionLength(0)))
        return "\(low)–\(high) kcal"
    }

    init(workouts: [Workout], athlete: Athlete, measurements: [Measurement]) {
        totalEntries = workouts.count
        let timed = workouts.compactMap { workout -> (Workout, Double)? in
            let minutes = workout.elapsedSeconds.map { Double($0) / 60 } ?? Double(workout.minutes)
            return minutes > 0 ? (workout, minutes) : nil
        }
        timedEntries = timed.count
        guard (19...59).contains(athlete.age), athlete.weight.isFinite, athlete.weight > 0, !timed.isEmpty else {
            activeCalories = nil
            return
        }

        let weights = measurements.filter { $0.weight.isFinite && $0.weight > 0 }.sorted { $0.date < $1.date }
        var weightIndex = 0
        var kilograms = athlete.weight
        var low = 0.0
        var high = 0.0
        for (workout, minutes) in timed.sorted(by: { $0.0.date < $1.0.date }) {
            while weightIndex < weights.count && weights[weightIndex].date <= workout.date {
                kilograms = weights[weightIndex].weight
                weightIndex += 1
            }
            let met = Self.intensity(for: workout)
            // Convert oxygen uptake to kcal and subtract the 1-MET resting baseline.
            let energyPerMET = kilograms * 3.5 * minutes / 200
            low += (met.lowerBound - 1) * energyPerMET
            high += (met.upperBound - 1) * energyPerMET
        }
        activeCalories = low...high
    }

    private static func intensity(for workout: Workout) -> ClosedRange<Double> {
        let name = ExerciseSuggestion.key(workout.name)
        // Representative Compendium activities. Logged workouts do not include measured intensity.
        switch workout.category {
        case .strength:
            return 2.8...6.0
        case .mobility:
            return 2.3...3.5
        case .cardio:
            switch name {
            case "brisk walk": return 3.8...4.8
            case "stationary bike": return 3.5...8.0
            case "elliptical": return 5.0...9.0
            default: return 3.0...9.0
            }
        }
    }
}

import Foundation
import HealthKit
import Observation

struct AppleHealthDay {
    let steps: Double?
    let workouts: [AppleHealthWorkout]
    let unavailableMetrics: Bool
}

struct AppleHealthWorkout: Identifiable {
    let id: UUID
    let activity: String
    let source: String
    let start: Date
    let duration: TimeInterval

    private static let extraNames: [HKWorkoutActivityType: String] = [
        .highIntensityIntervalTraining: "High-intensity intervals",
        .socialDance: "Social dance", .cardioDance: "Cardio dance", .hiking: "Hiking",
        .crossTraining: "Cross training", .coreTraining: "Core training",
        .soccer: "Football", .cricket: "Cricket", .basketball: "Basketball",
        .badminton: "Badminton", .tennis: "Tennis",
        .stairClimbing: "Stair climbing", .cooldown: "Cooldown",
        .mindAndBody: "Mind and body", .jumpRope: "Jump rope"
    ]

    init(_ workout: HKWorkout) {
        id = workout.uuid
        start = workout.startDate
        duration = workout.duration
        source = workout.sourceRevision.source.name
        activity = HealthWorkoutKind.allCases.first { $0.activity == workout.workoutActivityType }?.rawValue
            ?? Self.extraNames[workout.workoutActivityType] ?? "Workout"
    }
}

extension HealthWorkoutKind {
    fileprivate var activity: HKWorkoutActivityType {
        switch self {
        case .strength: .traditionalStrengthTraining
        case .functional: .functionalStrengthTraining
        case .walk: .walking
        case .run: .running
        case .cycle: .cycling
        case .swim: .swimming
        case .elliptical: .elliptical
        case .row: .rowing
        case .stairs: .stairs
        case .cardio: .mixedCardio
        case .flexibility: .flexibility
        case .yoga: .yoga
        case .pilates: .pilates
        case .other: .other
        }
    }
}

@Observable @MainActor
final class AppleHealthStore {
    private static let enabledKey = "fitcult.healthFeaturesEnabled"
    private static let scaleEnabledKey = "fitcult.healthScaleEnabled"
    private let healthStore = HKHealthStore()
    private let workoutType = HKObjectType.workoutType()
    private let stepsType = HKQuantityType(.stepCount)
    private(set) var isEnabled = UserDefaults.standard.bool(forKey: enabledKey)
    private(set) var isScaleEnabled = UserDefaults.standard.bool(forKey: scaleEnabledKey)
    private(set) var isRequesting = false
    private(set) var isSharing = false

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    var canSaveWorkouts: Bool {
        isAvailable && healthStore.authorizationStatus(for: workoutType) == .sharingAuthorized
    }

    func enable() async throws {
        guard isAvailable else { throw HealthFailure.unavailable }
        guard !isRequesting else { return }
        isRequesting = true
        defer { isRequesting = false }
        try await healthStore.requestAuthorization(toShare: [workoutType], read: [workoutType, stepsType])
        isEnabled = true
        UserDefaults.standard.set(true, forKey: Self.enabledKey)
    }

    func pause() {
        isEnabled = false
        UserDefaults.standard.set(false, forKey: Self.enabledKey)
    }

    func enableScale() async throws {
        guard isAvailable else { throw HealthFailure.unavailable }
        guard !isRequesting else { return }
        isRequesting = true
        defer { isRequesting = false }
        let types = Set<HKObjectType>(SmartScaleMetric.allCases.map { HKQuantityType($0.healthIdentifier) })
        try await healthStore.requestAuthorization(toShare: [], read: types)
        isScaleEnabled = true
        UserDefaults.standard.set(true, forKey: Self.scaleEnabledKey)
    }

    func pauseScale() {
        isScaleEnabled = false
        UserDefaults.standard.set(false, forKey: Self.scaleEnabledKey)
    }

    func scaleReadings(now: Date = .now) async -> SmartScaleSnapshot? {
        guard isAvailable, isScaleEnabled else { return nil }
        let from = Calendar.current.date(byAdding: .year, value: -1, to: now)
        let filter = HKQuery.predicateForSamples(withStart: from, end: now, options: .strictStartDate)
        async let weight = scaleSamples(.weight, filter: filter)
        async let fat = scaleSamples(.bodyFat, filter: filter)
        async let lean = scaleSamples(.leanMass, filter: filter)
        async let bmi = scaleSamples(.bmi, filter: filter)
        let results = await [weight, fat, lean, bmi]
        guard isScaleEnabled, !Task.isCancelled else { return nil }
        return SmartScaleSnapshot(
            readings: results.compactMap { $0 }.flatMap { $0 },
            unavailable: Set(zip(SmartScaleMetric.allCases, results).compactMap { $0.1 == nil ? $0.0 : nil })
        )
    }

    private func scaleSamples(_ metric: SmartScaleMetric, filter: NSPredicate) async -> [SmartScaleReading]? {
        let type = HKQuantityType(metric.healthIdentifier)
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: type, predicate: filter)],
                                            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)],
                                            limit: 1_000)
        guard let samples = try? await query.result(for: healthStore) else { return nil }
        return samples.compactMap { sample in
            guard let value = metric.normalizedValue(sample.quantity.doubleValue(for: metric.healthUnit))
            else { return nil }
            let source = sample.sourceRevision.source
            return SmartScaleReading(id: sample.uuid, metric: metric, value: value, date: sample.startDate,
                                     source: SmartScaleSource(id: source.bundleIdentifier, name: source.name))
        }
    }

    func activity(on date: Date, calendar: Calendar = .current) async -> AppleHealthDay? {
        guard isEnabled, isAvailable,
              let day = calendar.dateInterval(of: .day, for: date)
        else { return nil }
        let dateFilter = HKQuery.predicateForSamples(withStart: day.start, end: day.end, options: .strictStartDate)
        async let steps = stepTotal(dateFilter)
        async let workouts = externalWorkouts(dateFilter)
        let (count, entries) = await (steps, workouts)
        return AppleHealthDay(steps: count, workouts: entries ?? [], unavailableMetrics: entries == nil)
    }

    private func stepTotal(_ filter: NSPredicate) async -> Double? {
        let query = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: stepsType, predicate: filter),
                                                options: .cumulativeSum)
        return (try? await query.result(for: healthStore))?.sumQuantity()?.doubleValue(for: .count())
    }

    private func externalWorkouts(_ filter: NSPredicate) async -> [AppleHealthWorkout]? {
        let otherSources = NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: .default()))
        let combined = NSCompoundPredicate(andPredicateWithSubpredicates: [filter, otherSources])
        let query = HKSampleQueryDescriptor(predicates: [.workout(combined)],
                                            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)])
        guard let results = try? await query.result(for: healthStore) else { return nil }
        return results.map(AppleHealthWorkout.init)
    }

    func share(workoutID: UUID, details: HealthWorkoutDetails, training: TrainingStore) async throws {
        guard isAvailable, isEnabled else { throw HealthFailure.unavailable }
        guard canSaveWorkouts else { throw HealthFailure.writePermission }
        guard !isSharing else { throw HealthFailure.busy }
        guard let workout = training.data.workouts.first(where: { $0.id == workoutID }),
              details.isValid(for: workout) else { throw HealthFailure.invalidWorkout }

        var receipt = HealthShareReceipt.preparing(details, previous: workout.healthShare)
        guard !receipt.completed else { return }
        isSharing = true
        defer { isSharing = false }
        if receipt != workout.healthShare {
            guard record(receipt, for: workoutID, in: training) else { throw HealthFailure.localSave }
        }

        let identifier = "fitcult.workout.\(workoutID.uuidString.lowercased())"
        if !(await alreadyShared(identifier, version: receipt.version)) {
            let configuration = HKWorkoutConfiguration()
            configuration.activityType = details.kind.activity
            configuration.locationType = .unknown
            let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: nil)
            do {
                try await builder.beginCollection(at: details.start)
                try await builder.addMetadata([
                    HKMetadataKeySyncIdentifier: identifier,
                    HKMetadataKeySyncVersion: receipt.version,
                    HKMetadataKeyWasUserEntered: true
                ])
                try await builder.endCollection(at: details.end)
                _ = try await builder.finishWorkout()
            } catch {
                builder.discardWorkout()
                throw error
            }
        }

        receipt.completed = true
        guard record(receipt, for: workoutID, in: training) else { throw HealthFailure.localReceipt }
    }

    private func record(_ receipt: HealthShareReceipt, for id: UUID, in training: TrainingStore) -> Bool {
        guard let index = training.data.workouts.firstIndex(where: { $0.id == id }) else { return false }
        return training.save { $0.workouts[index].healthShare = receipt }
    }

    private func alreadyShared(_ identifier: String, version: Int) async -> Bool {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObjects(from: .default()),
            HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [identifier]),
            HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncVersion, allowedValues: [NSNumber(value: version)])
        ])
        let query = HKSampleQueryDescriptor(predicates: [.workout(predicate)], sortDescriptors: [], limit: 1)
        return (try? await query.result(for: healthStore).isEmpty) == false
    }
}

private extension SmartScaleMetric {
    var healthIdentifier: HKQuantityTypeIdentifier {
        switch self {
        case .weight: .bodyMass
        case .bodyFat: .bodyFatPercentage
        case .leanMass: .leanBodyMass
        case .bmi: .bodyMassIndex
        }
    }

    var healthUnit: HKUnit {
        switch self {
        case .weight, .leanMass: .gramUnit(with: .kilo)
        case .bodyFat: .percent()
        case .bmi: .count()
        }
    }
}

enum HealthFailure: LocalizedError {
    case unavailable, writePermission, busy, invalidWorkout, localSave, localReceipt

    var errorDescription: String? {
        switch self {
        case .unavailable: "Apple Health isn’t connected. Open Profile to connect it on a supported iPhone."
        case .writePermission: "Fit Cult needs permission to write Workouts. In Apple Health, open your profile, select Apps and Services, then Fit Cult."
        case .busy: "Another workout is being shared. Try again when it finishes."
        case .invalidWorkout: "Use a finish time on the logged day and a duration from 1 to 1,440 minutes."
        case .localSave: "Fit Cult couldn’t prepare the workout for sharing. Try again."
        case .localReceipt: "The workout was shared, but Fit Cult couldn’t save its confirmation. Retry with the same details to confirm it."
        }
    }
}

import SwiftUI

struct WorkoutReviewSheet: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.calendar) private var calendar
    let date: Date
    let athlete: Athlete
    @State private var period = WorkoutReviewPeriod.day
    @State private var insight: ReviewTakeaway?
    @State private var reviewing = false

    var body: some View {
        let interval = period.interval(containing: date, calendar: calendar)
        let summary = ActivitySummary(workouts: store.data.workouts.filter { workout in
            guard let interval else { return false }
            return workout.date >= interval.start && workout.date < interval.end
        })
        let review = WorkoutReview(summary.workouts)
        let energy = WorkoutEnergy(workouts: summary.workouts, athlete: athlete, measurements: store.data.measurements)
        Sheet {
            PageHeading(title: "Workout review", detail: periodLabel(interval))
            Picker("Review period", selection: $period) {
                ForEach(WorkoutReviewPeriod.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            energyCard(energy)
            Card {
                LabeledContent("Exercises logged", value: summary.workouts.count.formatted())
                if summary.minutes > 0 { LabeledContent("Logged time", value: "\(summary.minutes) min") }
                if summary.reps > 0 { LabeledContent("Total reps", value: summary.reps.formatted()) }
                if summary.volume > 0 {
                    let value = summary.volume.formatted(.number.precision(.fractionLength(0...1)))
                    LabeledContent("Lifting volume", value: "\(value) kg")
                    Text("Total reps × recorded load. Pounds are converted to kilograms before adding.")
                        .font(.caption).foregroundStyle(muted)
                }
            }
            Card {
                Text("Muscles trained").font(.headline)
                if review.areas.isEmpty {
                    Text(summary.workouts.isEmpty ? "No workouts logged for this period." : "Add muscle groups to custom exercises to see them here.")
                        .font(.subheadline).foregroundStyle(muted)
                } else {
                    HStack {
                        Spacer()
                        MuscleMap(primary: Set(review.primary), supporting: Set(review.supporting))
                            .frame(maxHeight: 240)
                        Spacer()
                    }
                    Text("Each count is a logged exercise that trained the area. An exercise can appear in more than one area.")
                        .font(.footnote).foregroundStyle(muted)
                    let maxCount = review.areas.first?.total ?? 1
                    ForEach(review.areas) { area in areaRow(area, maxCount: maxCount) }
                }
                if !review.unmapped.isEmpty {
                    Text("Muscle groups missing for: " + review.unmapped.joined(separator: ", "))
                        .font(.footnote).foregroundStyle(muted)
                }
            }
            if period == .day && !review.primary.isEmpty {
                Card {
                    Text("Possible muscle soreness").font(.headline)
                    Text(review.primary.map(\.rawValue).formatted(.list(type: .and)))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(lavender)
                    Text("These are muscles you worked. They may feel sore 1–3 days after a new or harder workout. A log can’t tell whether you’ll feel sore or where you’ll feel pain.")
                        .font(.subheadline).foregroundStyle(muted)
                    Text("If you feel sharp, severe, or worsening pain, stop the movement and seek medical advice.")
                        .font(.footnote).foregroundStyle(muted)
                }
            }
            if period == .day && (reviewing || insight != nil) {
                Card {
                    Label("On-device AI takeaway", systemImage: "sparkles").font(.headline)
                    if let insight {
                        Text(insight.text).font(.subheadline).foregroundStyle(muted)
                    } else {
                        ProgressView("Reviewing your workout…").font(.footnote)
                    }
                }
            }
        }
        .task {
            let daily = store.summary(for: date, calendar: calendar)
            let dailyReview = WorkoutReview(daily.workouts)
            guard athlete.age >= 18, FitnessCoach.available, !dailyReview.primary.isEmpty else { return }
            reviewing = true
            defer { reviewing = false }
            let result = await FitnessCoach.workoutTakeaway(summary: daily, review: dailyReview)
            if !Task.isCancelled { insight = result }
        }
    }

    private func energyCard(_ estimate: WorkoutEnergy) -> some View {
        Card {
            Label("Estimated active calories", systemImage: "flame").font(.headline).accessibilityAddTraits(.isHeader)
            if let label = estimate.calorieLabel {
                Text(label)
                    .font(.system(.title, design: .rounded, weight: .bold).monospacedDigit())
                    .foregroundStyle(lavender)
                Text("Whole-body estimate. Based on workout duration, activity type, and logged weight.")
                    .font(.footnote).foregroundStyle(muted)
                if estimate.timedEntries < estimate.totalEntries {
                    Text("\(estimate.timedEntries) of \(estimate.totalEntries) entries have a duration.")
                        .font(.caption.weight(.semibold)).foregroundStyle(muted)
                }
            } else if estimate.totalEntries == 0 {
                Text("Log a workout to see an estimate.").font(.subheadline).foregroundStyle(muted)
            } else if estimate.timedEntries == 0 {
                Text("Add a workout duration to see an estimate.").font(.subheadline).foregroundStyle(muted)
            } else {
                Text("This calorie model uses adult reference values for ages 19–59.")
                    .font(.subheadline).foregroundStyle(muted)
            }
            DisclosureGroup("How this is estimated") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("The range uses typical activity intensities and excludes resting energy. It uses the most recent weight logged before each exercise, or your profile weight when there’s no earlier measurement.")
                    Text("Workout logs can show which muscles were trained. Calories and fat burned in individual areas can’t be determined from these entries.")
                    Link("Adult Compendium of Physical Activities", destination: URL(string: "https://pacompendium.com/")!)
                }
                .font(.footnote).foregroundStyle(muted).padding(.top, 4)
            }
            .font(.subheadline)
        }
    }

    private func areaRow(_ entry: WorkoutReview.AreaActivity, maxCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(entry.area.rawValue).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(entry.primary) primary · \(entry.supporting) supporting")
                    .font(.caption.monospacedDigit()).foregroundStyle(muted)
            }
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    lavender.frame(width: proxy.size.width * CGFloat(entry.primary) / CGFloat(maxCount))
                    lavender.opacity(0.45).frame(width: proxy.size.width * CGFloat(entry.supporting) / CGFloat(maxCount))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.07))
                .clipShape(Capsule())
            }
            .frame(height: 5)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func periodLabel(_ interval: DateInterval?) -> String {
        switch period {
        case .day:
            date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        case .month:
            date.formatted(.dateTime.month(.wide).year())
        case .week:
            if let interval, let end = calendar.date(byAdding: .day, value: -1, to: interval.end) {
                (interval.start..<end).formatted(.interval.month(.abbreviated).day())
            } else {
                date.formatted(date: .abbreviated, time: .omitted)
            }
        }
    }
}


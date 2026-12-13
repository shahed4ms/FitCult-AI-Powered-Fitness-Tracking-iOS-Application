import SwiftUI

struct AppleHealthConnection: View {
    @Environment(AppleHealthStore.self) private var health
    @Environment(\.scenePhase) private var phase
    @State private var error: String?

    var body: some View {
        Card {
            Label("Apple Health & Fitness", systemImage: "heart.fill").font(.headline)
            if !health.isAvailable {
                Text("Apple Health is unavailable on this device.").font(.subheadline).foregroundStyle(muted)
            } else if health.isEnabled {
                Text("Read steps and workouts from Apple Health in Log. Share an individual workout from its detail screen.")
                    .font(.subheadline).foregroundStyle(muted)
                LabeledContent("Workout sharing", value: health.canSaveWorkouts ? "Allowed" : "Permission needed")
                    .font(.subheadline)
                Text("Change permissions in Health → your profile → Apps and Services → Fit Cult.")
                    .font(.footnote).foregroundStyle(muted)
                Button("Pause Health sync") { health.pause() }.font(.subheadline.weight(.semibold))
            } else {
                Text("See your steps and workouts from Apple Health, and share logged workouts with Apple Fitness.")
                    .font(.subheadline).foregroundStyle(muted)
                Button {
                    Task {
                        do { try await health.enable() }
                        catch { self.error = "Fit Cult couldn’t open Health permissions. Try again on an unlocked iPhone." }
                    }
                } label: {
                    if health.isRequesting { ProgressView().tint(.black) }
                    else { Text("Connect Apple Health") }
                }
                .buttonStyle(PrimaryButton())
                .disabled(health.isRequesting)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(muted) }
        }
        // Recompute the writing permission when returning from the Health app.
        .id(phase)
    }
}

struct AppleHealthDayCard: View {
    @Environment(AppleHealthStore.self) private var health
    @Environment(\.scenePhase) private var scenePhase
    @State private var result: AppleHealthDay?
    @State private var loading = true
    @State private var refresh = 0
    let date: Date

    var body: some View {
        Card {
            HStack {
                Label("From Apple Health", systemImage: "heart").font(.headline)
                Spacer()
                Button {
                    loading = true
                    refresh += 1
                } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh Apple Health")
                .disabled(loading)
            }
            if loading {
                ProgressView("Reading your activity…").font(.footnote)
            } else if let result {
                if let steps = result.steps {
                    LabeledContent("Steps", value: steps.formatted(.number.precision(.fractionLength(0))))
                        .font(.subheadline)
                }
                if result.unavailableMetrics {
                    Text("Workouts couldn’t load. Try again with your iPhone unlocked.")
                        .font(.footnote).foregroundStyle(muted)
                } else if result.workouts.isEmpty {
                    Text("No workouts from other apps or devices are available for this day.")
                        .font(.footnote).foregroundStyle(muted)
                }
                if result.steps == nil {
                    Text("No step total available. Check Fit Cult’s read permissions in Apple Health.")
                        .font(.footnote).foregroundStyle(muted)
                }
                ForEach(result.workouts) { workout in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.activity).font(.subheadline.weight(.semibold))
                        let minutes = (workout.duration / 60).formatted(.number.precision(.fractionLength(0...1)))
                        Text("\(minutes) min · \(workout.start.formatted(date: .omitted, time: .shortened)) · \(workout.source)")
                            .font(.caption).foregroundStyle(muted)
                    }
                }
            }
        }
        .task(id: ReadRequest(date: date, phase: scenePhase, refresh: refresh)) {
            guard scenePhase == .active else { return }
            await load()
        }
        .onChange(of: date) { result = nil; loading = true }
    }

    private func load() async {
        let loaded = await health.activity(on: date)
        guard !Task.isCancelled else { return }
        result = loaded
        loading = false
    }

    private struct ReadRequest: Equatable {
        let date: Date
        let phase: ScenePhase
        let refresh: Int
    }
}

struct ShareWorkoutWithHealth: View {
    @Environment(AppleHealthStore.self) private var health
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss
    let workout: Workout
    @State private var kind: HealthWorkoutKind
    @State private var finish: Date
    @State private var duration: String
    @State private var error: String?

    init(workout: Workout) {
        self.workout = workout
        let previous = workout.healthShare?.details
        _kind = State(initialValue: previous?.kind ?? HealthWorkoutKind.suggested(for: workout))
        let matchesDay = previous.map { Calendar.current.isDate($0.end, inSameDayAs: workout.date) } ?? false
        _finish = State(initialValue: matchesDay ? previous?.end ?? workout.date : workout.date)
        _duration = State(initialValue: previous.map { String($0.minutes) }
                          ?? (workout.minutes > 0 ? String(workout.minutes) : ""))
    }

    private var details: HealthWorkoutDetails {
        HealthWorkoutDetails(kind: kind, end: finish, minutes: Int(duration) ?? 0)
    }

    private var receipt: HealthShareReceipt? {
        training.data.workouts.first(where: { $0.id == workout.id })?.healthShare
    }

    private var alreadySaved: Bool { receipt?.completed == true && receipt?.details == details }
    private var isValid: Bool { details.isValid(for: workout) }

    var body: some View {
        Sheet {
            PageHeading(eyebrow: workout.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()),
                        title: "Share workout", detail: workout.name)
            Card {
                Picker("Activity", selection: $kind) {
                    ForEach(HealthWorkoutKind.allCases) { Text($0.rawValue).tag($0) }
                }
                DatePicker("Finish time", selection: $finish, in: finishTimeRange, displayedComponents: .hourAndMinute)
                Field(title: "Actual duration (minutes)", text: $duration, keyboard: .numberPad, hint: "Required")
                if isValid {
                    LabeledContent("Start", value: details.start.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                }
            }
            Text("Apple Health receives the activity, time, and duration. Sets, reps, load and notes stay in Fit Cult.")
                .font(.footnote).foregroundStyle(muted)
            if let error { Text(error).font(.subheadline).foregroundStyle(lavender) }
            if alreadySaved {
                Label("Saved to Apple Health", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(lavender)
            }
            Button {
                Task { await save() }
            } label: {
                if health.isSharing { ProgressView().tint(.black) }
                else { Text(receipt == nil ? "Save to Apple Health" : "Sync to Apple Health") }
            }
            .buttonStyle(PrimaryButton())
            .disabled(!isValid || alreadySaved || health.isSharing || !health.canSaveWorkouts)
            .opacity(!isValid || alreadySaved || !health.canSaveWorkouts ? 0.5 : 1)
            if !health.canSaveWorkouts {
                Text(HealthFailure.writePermission.localizedDescription).font(.footnote).foregroundStyle(muted)
            }
        }
        .interactiveDismissDisabled(health.isSharing)
    }

    private var finishTimeRange: ClosedRange<Date> {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: workout.date)
        let end = calendar.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-1) ?? workout.date
        return start...max(start, min(end, .now))
    }

    private func save() async {
        error = nil
        do {
            try await health.share(workoutID: workout.id, details: details, training: training)
            dismiss()
        } catch let error as HealthFailure {
            self.error = error.localizedDescription
        } catch {
            self.error = "Apple Health couldn’t save this workout. Check permission to write Workouts and try again with your iPhone unlocked."
        }
    }
}

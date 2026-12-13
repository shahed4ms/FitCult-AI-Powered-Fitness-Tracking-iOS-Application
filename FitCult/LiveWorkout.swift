import SwiftUI

struct LiveWorkoutRoute: Identifiable {
    let id = UUID()
    var exercise: Exercise?
    var title: String?
    var suggestions: [WorkoutSetSuggestion] = []
}

struct LiveWorkoutView: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var name: String
    @State private var category: Category
    @State private var custom: Bool
    @State private var stopwatch = WorkoutStopwatch()
    @State private var recording = false
    @State private var startedOn: Date?
    @State private var reps = 0
    @State private var completedSets: [Int] = []
    @State private var restUntil: Duration?
    @State private var restSeconds = 60
    @State private var load = ""
    @State private var unit: LoadUnit = .kg
    @State private var confirmDiscard = false
    @State private var saveFailed = false
    @State private var suggestionsOpen = false
    @State private var exerciseLibraryOpen = false
    @State private var suggestedArea: MuscleArea?
    @State private var planTitle: String?
    @State private var suggestions: [WorkoutSetSuggestion] = []
    @State private var suggestionIndex = 0
    private enum EntryField { case name, load }
    @FocusState private var entryField: EntryField?
    let onSaved: (Date) -> Void

    private let clock = ContinuousClock()

    init(
        exercise: Exercise?, title: String? = nil, plan: [WorkoutSetSuggestion] = [],
        onSaved: @escaping (Date) -> Void = { _ in }
    ) {
        let first = plan.first?.exercise ?? exercise ?? Exercise.catalog[0]
        _name = State(initialValue: first.name)
        _category = State(initialValue: first.category)
        _custom = State(initialValue: false)
        _planTitle = State(initialValue: title)
        _suggestions = State(initialValue: plan)
        self.onSaved = onSaved
    }

    private var canStart: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (category != .strength || load.isEmpty || decimal(load).map { (0...2000).contains($0) } == true)
    }

    private var currentSuggestion: WorkoutSetSuggestion? {
        suggestions.indices.contains(suggestionIndex) ? suggestions[suggestionIndex] : nil
    }

    private var hasNextSuggestion: Bool { suggestionIndex + 1 < suggestions.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    PageHeading(title: "Live workout")
                    Button {
                        if recording { confirmDiscard = true } else { dismiss() }
                    } label: {
                        Image(systemName: "xmark").font(.subheadline.bold())
                            .frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive(), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close live workout")
                }

                if !recording {
                    Button {
                        entryField = nil
                        suggestionsOpen = true
                    } label: {
                        Label("Suggested sets", systemImage: "scope")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                }
                if let target = currentSuggestion {
                    suggestionTarget(target)
                }
                if recording {
                    Text(name).font(.title3.weight(.semibold))
                } else {
                    setup
                }

                WorkoutTimerArtwork(name: name, icon: category.icon,
                                    moving: recording && stopwatch.started != nil && scenePhase == .active && !reduceMotion)
                    .overlay(alignment: .bottom) { timerDisplay.padding(17) }

                if recording {
                    if category == .strength { repetitionControls }
                    recordingControls
                } else {
                    Button {
                        entryField = nil
                        startedOn = .now
                        stopwatch.resume(at: clock.now)
                        recording = true
                    } label: { Label("Start timer", systemImage: "play.fill") }
                    .buttonStyle(PrimaryButton())
                    .disabled(!canStart).opacity(canStart ? 1 : 0.46)
                }
            }
            .padding(22)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ink.ignoresSafeArea())
        .interactiveDismissDisabled(recording)
        .sheet(isPresented: $exerciseLibraryOpen) {
            LiveExercisePicker { exercise in
                name = exercise.name
                category = exercise.category
                exerciseLibraryOpen = false
            }
        }
        .sheet(isPresented: $suggestionsOpen) {
            WorkoutSetPicker(initialArea: suggestedArea ?? store.data.athlete?.focusAreas?.first ?? .chest,
                             routineAction: "Use all exercises") { selection in
                planTitle = nil
                switch selection {
                case .exercise(let exercise):
                    suggestedArea = nil
                    suggestions = [exercise]
                case .routine(let area, let exercises):
                    suggestedArea = area
                    suggestions = exercises
                }
                suggestionIndex = 0
                loadCurrentSuggestion()
            }
        }
        .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
        }
        .alert("Couldn’t save workout", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your timer and sets are still here. Try saving again.")
        }
        .sensoryFeedback(.increase, trigger: completedSets.count) { old, new in new > old }
    }

    private var setup: some View {
        Card {
            if currentSuggestion == nil {
                exerciseSourcePicker
            }
            if category == .strength {
                HStack {
                    Field(title: "Load per rep", text: $load, keyboard: .decimalPad, hint: "Optional")
                        .focused($entryField, equals: .load)
                    Picker("Load unit", selection: $unit) {
                        ForEach(LoadUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .onChange(of: unit) { old, new in
                        if let value = decimal(load) { load = numberText(new.enteredValue(from: old.kilograms(value))) }
                    }
                }
                Picker("Rest between sets", selection: $restSeconds) {
                    Text("Off").tag(0)
                    ForEach([30, 60, 90, 120], id: \.self) { Text("\($0) sec").tag($0) }
                }
            }
        }
    }

    @ViewBuilder
    private var exerciseSourcePicker: some View {
        Picker("Exercise source", selection: $custom) {
            Text("Library").tag(false)
            Text("Custom").tag(true)
        }
        .pickerStyle(.segmented)
        .onChange(of: custom) { _, isCustom in
            if isCustom {
                name = ""
            } else if let firstExercise = Exercise.catalog.first {
                name = firstExercise.name
                category = firstExercise.category
            }
        }
        if custom {
            TextField("Exercise name", text: $name)
                .focused($entryField, equals: .name)
                .padding(12)
                .background(.white.opacity(0.06), in: .rect(cornerRadius: 12))
            Picker("Category", selection: $category) {
                ForEach(Category.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
        } else {
            Button {
                entryField = nil
                exerciseLibraryOpen = true
            } label: {
                HStack {
                    Text(name).font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "magnifyingglass")
                }
                .foregroundStyle(lavender)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Search the exercise library")
        }
    }

    private func suggestionTarget(_ target: WorkoutSetSuggestion) -> some View {
        Card {
            if let title = planTitle ?? suggestedArea?.rawValue {
                Text("\(title) · Exercise \(suggestionIndex + 1) of \(suggestions.count)")
                    .font(.caption.weight(.semibold)).foregroundStyle(muted)
            }
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if !recording { Text(target.exercise.name).font(.headline) }
                    Text("Target: \(target.dose)").font(.subheadline.monospacedDigit()).foregroundStyle(lavender)
                }
                Spacer(minLength: 8)
                if !recording {
                    Menu {
                        if hasNextSuggestion {
                            Button("Skip exercise", systemImage: "forward.end") {
                                suggestionIndex += 1
                                loadCurrentSuggestion()
                            }
                        }
                        Button("Clear suggested sets", systemImage: "xmark") {
                            suggestedArea = nil
                            planTitle = nil
                            suggestions = []
                            suggestionIndex = 0
                        }
                    } label: {
                        Image(systemName: "ellipsis").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Options for suggested sets")
                }
            }
        }
    }

    private func loadCurrentSuggestion() {
        guard let target = currentSuggestion else { return }
        custom = false
        name = target.exercise.name
        category = target.exercise.category
        load = ""
    }

    private var timerDisplay: some View {
        TimelineView(.animation(minimumInterval: 1, paused: stopwatch.started == nil || scenePhase != .active)) { _ in
            let elapsed = stopwatch.elapsed(at: clock.now)
            let resting = restUntil.map { $0 > elapsed } ?? false
            let shown = resting ? max(.zero, (restUntil ?? elapsed) - elapsed) : elapsed
            let seconds = resting ? Int(ceil(Double(shown.components.seconds) + Double(shown.components.attoseconds) / 1e18)) : Int(shown.components.seconds)
            VStack(alignment: .leading, spacing: 5) {
                Text(resting ? "Rest timer" : stopwatch.started != nil ? "Elapsed time" : recording ? "Paused" : "Workout timer")
                    .font(.subheadline.weight(.medium)).foregroundStyle(lavender)
                Text(Duration.seconds(seconds).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond)))
                    .font(.system(size: 60, weight: .light, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.5).lineLimit(1)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: resting))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.19), value: seconds)
                    .accessibilityLabel(Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide)))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottomTrailing) {
                if resting {
                    Button("Skip rest") { restUntil = nil }
                        .font(.caption.weight(.semibold)).padding(8)
                        .background(.black.opacity(0.55), in: Capsule())
                }
            }
        }
    }

    private var repetitionControls: some View {
        Card {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Set \(completedSets.count + 1)").font(.headline)
                    Text("\(completedSets.count) completed").font(.caption).foregroundStyle(muted)
                }
                Spacer()
                Button { reps -= 1 } label: { countButton("minus") }
                    .disabled(reps == 0)
                    .accessibilityLabel("Remove one rep")
                Text("\(reps)").font(.title2.monospacedDigit().bold())
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: reps)
                    .accessibilityLabel("\(reps) reps")
                Button { reps += 1 } label: { countButton("plus") }
                    .disabled(reps >= 999)
                    .accessibilityLabel("Add one rep")
            }
            Button {
                completedSets.append(reps)
                reps = 0
                restUntil = restSeconds > 0 ? stopwatch.elapsed(at: clock.now) + .seconds(restSeconds) : nil
            } label: {
                Label("Complete set", systemImage: "checkmark")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(lavender.opacity(0.15), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(reps == 0).opacity(reps == 0 ? 0.46 : 1)
        }
        .buttonStyle(.plain)
    }

    private func countButton(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.subheadline.bold())
            .frame(width: 44, height: 44)
            .background(lavender.opacity(0.14), in: Circle())
    }

    private var recordingControls: some View {
        HStack(spacing: 10) {
            let running = stopwatch.started != nil
            Button {
                if running { stopwatch.pause(at: clock.now) } else { stopwatch.resume(at: clock.now) }
            } label: {
                Image(systemName: running ? "pause.fill" : "play.fill")
                    .frame(width: 54, height: 54).background(panel, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(running ? "Pause timer" : "Resume timer")

            Button(action: save) {
                Label(hasNextSuggestion ? "Save & next exercise" : "Save workout", systemImage: "checkmark")
            }
            .buttonStyle(PrimaryButton())
        }
    }

    private func save() {
        let elapsed = stopwatch.elapsed(at: clock.now)
        let seconds = Int(elapsed.components.seconds) + (elapsed.components.attoseconds > 0 ? 1 : 0)
        let sets = completedSets + (reps > 0 ? [reps] : [])
        guard seconds > 0 || !sets.isEmpty else { return }
        let date = startedOn ?? .now
        let exerciseName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let minutes = seconds > 0 ? max(1, Int((Double(seconds) / 60).rounded())) : 0
        let groups = sets.reduce(into: [Int: Int]()) { $0[$1, default: 0] += 1 }
        let counts: [Int?] = groups.isEmpty ? [nil] : groups.keys.sorted().map(Optional.some)
        let workouts = counts.enumerated().map { index, count in
            Workout(name: exerciseName, date: date, category: category, minutes: index == 0 ? minutes : 0,
                    sets: count.flatMap { groups[$0] }, reps: count, load: category == .strength ? decimal(load) : nil,
                    notes: "", loadUnit: category == .strength ? unit : nil,
                    elapsedSeconds: index == 0 && seconds > 0 ? seconds : nil)
        }
        if store.save({ $0.workouts.append(contentsOf: workouts) }) {
            onSaved(date)
            if hasNextSuggestion {
                suggestionIndex += 1
                recording = false
                stopwatch = WorkoutStopwatch()
                startedOn = nil
                completedSets = []
                reps = 0
                restUntil = nil
                loadCurrentSuggestion()
            } else {
                dismiss()
            }
        } else {
            saveFailed = true
        }
    }
}

private struct LiveExercisePicker: View {
    @State private var query = ""
    let select: (Exercise) -> Void

    var body: some View {
        let exercises = Exercise.search(query)
        NavigationStack {
            List {
                ForEach(exercises) { exercise in
                    Button {
                        select(exercise)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(exercise.name).foregroundStyle(.white)
                            Text(exercise.equipmentLabel).font(.caption).foregroundStyle(muted)
                        }
                    }
                }
            }
            .overlay {
                if exercises.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, prompt: "Exercise or equipment")
            .navigationTitle("Choose exercise")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct WorkoutTimerArtwork: View {
    let name: String
    let icon: String
    let moving: Bool
    @State private var across = false

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.09, green: 0.08, blue: 0.16)
            Circle()
                .fill(Color(red: 0.48, green: 0.40, blue: 0.95).opacity(0.77))
                .frame(width: 210)
                .blur(radius: 47)
                .offset(x: across ? 73 : -57, y: across ? -35 : -72)
            Circle()
                .fill(Color(red: 0.90, green: 0.82, blue: 0.57).opacity(0.59))
                .frame(width: 126)
                .blur(radius: 44)
                .offset(x: across ? -76 : 81, y: 89)
            ExerciseArtwork(name: name, fallback: icon)
                .frame(height: 172)
                .padding(.top, 13)
            LinearGradient(colors: [.clear, .black.opacity(0.88)], startPoint: .center, endPoint: .bottom)
        }
        .frame(height: 250)
        .clipShape(.rect(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.15)))
        .accessibilityHidden(true)
        .task(id: moving) {
            if moving {
                across = false
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { across = true }
            } else {
                withTransaction(Transaction(animation: nil)) { across = false }
            }
        }
    }
}

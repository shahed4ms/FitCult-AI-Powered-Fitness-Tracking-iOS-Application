import SwiftUI
import Charts
import UIKit

let lavender = Color(red: 0.72, green: 0.70, blue: 1)
let muted = Color(red: 0.70, green: 0.69, blue: 0.76)
let ink = Color.black
let panel = Color(white: 0.085)

@main
struct FitCultApp: App {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var store: TrainingStore?
    @State private var health = AppleHealthStore()
    @State private var gemini = GeminiSettings()

    var body: some Scene {
        WindowGroup {
            ZStack {
                if let store {
                    RootView().environment(store).environment(health).environment(gemini)
                } else {
                    FitCultLaunchView()
                        .transition(.opacity)
                        .task { await launch() }
                }
            }
            .tint(lavender)
            .preferredColorScheme(.dark)
        }
    }

    private func launch() async {
        guard store == nil else { return }
        let clock = ContinuousClock()
        let earliestReveal = clock.now.advanced(by: .milliseconds(500))
        let file = LocalProfile.trainingFile()
        let loaded = await Task.detached(priority: .userInitiated) { TrainingStore.read(file: file) }.value
        try? await clock.sleep(until: earliestReveal)
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.20)) {
            store = TrainingStore(file: file, loaded: loaded)
        }
    }
}

private struct FitCultLaunchView: View {
    var body: some View {
        GeometryReader { layout in
            let markSize = min(238, layout.size.width * 0.46)
            VStack(spacing: -15) {
                Image("LaunchMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: markSize, height: markSize)
                    .accessibilityHidden(true)
                Text("Fit Cult")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
            }
            .position(x: layout.size.width / 2, y: layout.size.height * 0.35)
        }
        .background { Color.black.ignoresSafeArea() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Fit Cult, loading")
    }
}

private enum Destination: String, CaseIterable {
    case today = "Log", workouts = "Workouts", coach = "Coach", planner = "Planner", profile = "Profile"
    var icon: String {
        switch self {
        case .today: "list.clipboard"
        case .workouts: "dumbbell"
        case .coach: "sparkles"
        case .planner: "calendar"
        case .profile: "person.crop.circle"
        }
    }
}

private struct RootView: View {
    @Environment(TrainingStore.self) private var store
    @State private var selection: Destination = .today
    @State private var keyboardVisible = false

    var body: some View {
        ZStack {
            ink.ignoresSafeArea()
            if let athlete = store.data.athlete {
                ZStack(alignment: .bottom) {
                    Group {
                        switch selection {
                        case .today: TodayView(athlete: athlete) { selection = $0 }
                        case .workouts: WorkoutLibrary()
                        case .coach: CoachView()
                        case .planner: PlannerView(existing: store.data.plan, athlete: athlete)
                        case .profile: ProfileView(athlete: athlete)
                        }
                    }
                    .frame(maxWidth: 560, maxHeight: .infinity, alignment: .top)
                    VStack {
                        Spacer(minLength: 0)
                        FitCultTabBar(selection: $selection)
                            .frame(maxWidth: 460)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 5)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
                    .opacity(keyboardVisible ? 0 : 1)
                    .allowsHitTesting(!keyboardVisible)
                    .accessibilityHidden(keyboardVisible)
                }
                .frame(maxWidth: .infinity)
            } else {
                AthleteOnboarding()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
            keyboardVisible = false
        }
        .alert("Storage issue", isPresented: Binding(
            get: { store.storageError != nil }, set: { if !$0 { store.storageError = nil } }
        )) {
            Button("OK") { store.storageError = nil }
        } message: {
            Text(store.storageError ?? "")
        }
    }
}

private struct FitCultTabBar: View {
    @Binding var selection: Destination
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.layoutDirection) private var direction
    @State private var iconTriggers: [Destination: Int] = [:]
    @GestureState private var dragPosition: CGFloat?
    @Namespace private var railSpace

    private let height: CGFloat = 65
    private var tabs: [Destination] { Destination.allCases }
    private var physicalTabs: [Destination] { direction == .rightToLeft ? Array(tabs.reversed()) : tabs }
    private var selectionIndex: Int { physicalTabs.firstIndex(of: selection) ?? 0 }

    var body: some View {
        GeometryReader { geometry in
            let rail = TabRailGeometry(width: geometry.size.width, count: tabs.count)
            let active = dragPosition != nil
            let center = dragPosition ?? rail.center(for: selectionIndex)
            ZStack {
                track
                    .allowsHitTesting(false)
                HStack(spacing: 0) {
                    ForEach(tabs, id: \.self) { tab in
                        tabButton(tab, previewing: active && physicalTabs[rail.nearest(to: center)] == tab)
                            .frame(width: rail.slotWidth)
                    }
                }
                .zIndex(1)
                lens(width: rail.slotWidth, dragging: active)
                    .position(x: center, y: height / 2)
                    .animation(active || reduceMotion ? nil : .spring(response: 0.31, dampingFraction: 0.83), value: center)
                    .animation(active || reduceMotion ? nil : .snappy(duration: 0.24), value: active)
                    .zIndex(active && !reduceTransparency ? 2 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .contentShape(Capsule())
            .coordinateSpace(name: railSpace)
            .highPriorityGesture(scrub(rail))
        }
        .frame(height: height)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Main navigation")
        .onChange(of: selection) { _, tab in
            if !reduceMotion { iconTriggers[tab, default: 0] += 1 }
        }
    }

    @ViewBuilder
    private var track: some View {
        if reduceTransparency {
            Capsule().fill(Color(white: 0.15))
                .overlay(Capsule().strokeBorder(.white.opacity(0.20)))
        } else {
            Color.clear.glassEffect(.regular.tint(Color(white: 0.16).opacity(0.22)), in: Capsule())
        }
    }

    @ViewBuilder
    private func lens(width: CGFloat, dragging: Bool) -> some View {
        if dragging && !reduceTransparency {
            Color.clear
                .frame(width: width * 1.46, height: height + 6)
                .glassEffect(.clear, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(
                        AngularGradient(
                            colors: [.clear, .cyan.opacity(0.52), lavender.opacity(0.8), .clear,
                                     .yellow.opacity(0.53), .pink.opacity(0.63), .cyan.opacity(0.48), .clear],
                            center: .center, angle: .degrees(25)
                        ),
                        lineWidth: 1.4
                    )
                }
        } else {
            Capsule()
                .fill(dragging ? lavender.opacity(0.24) : .black.opacity(reduceTransparency ? 0.88 : 0.58))
                .overlay(Capsule().strokeBorder(lavender.opacity(dragging ? 0.9 : 0.37)))
                .frame(width: max(0, width - 4), height: height - 10)
        }
    }

    private func tabButton(_ tab: Destination, previewing: Bool) -> some View {
        let selected = selection == tab
        return Button {
            selection = tab
        } label: {
            Image(systemName: tab.icon)
                .symbolVariant(selected || previewing ? .fill : .none)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(selected || previewing ? lavender : .white.opacity(0.89))
                .symbolEffect(.bounce, value: iconTriggers[tab, default: 0])
                .frame(maxWidth: .infinity)
                .frame(height: height - 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.rawValue)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func scrub(_ rail: TabRailGeometry) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .named(railSpace))
            .updating($dragPosition) { value, position, transaction in
                guard position != nil || abs(value.translation.width) > abs(value.translation.height) else { return }
                transaction.animation = nil
                position = rail.centerForDrag(start: value.startLocation.x, position: value.location.x, selected: selectionIndex)
            }
            .onEnded { value in
                guard dragPosition != nil || abs(value.translation.width) > abs(value.translation.height) else { return }
                let center = rail.centerForDrag(start: value.startLocation.x, position: value.location.x, selected: selectionIndex)
                selection = physicalTabs[rail.nearest(to: center)]
            }
    }
}

struct Page<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) { content }
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 94)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }
}

struct PageHeading: View {
    var eyebrow: String?
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let eyebrow {
                Text(eyebrow.uppercased())
                    .font(.caption2.weight(.bold)).tracking(2.4).foregroundStyle(lavender)
            }
            Text(title).font(.system(.largeTitle, design: .default, weight: .bold))
                .tracking(-1.5).accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail).font(.subheadline).foregroundStyle(muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 13) { content }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(panel, in: .rect(cornerRadius: 25))
            .overlay(RoundedRectangle(cornerRadius: 25).strokeBorder(.white.opacity(0.075)))
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: 49)
            .foregroundStyle(ink)
            .background(lavender.opacity(configuration.isPressed ? 0.78 : 1), in: .capsule)
    }
}

private struct TodayView: View {
    @Environment(TrainingStore.self) private var store
    @Environment(AppleHealthStore.self) private var health
    let athlete: Athlete
    var navigate: (Destination) -> Void
    @State private var route: LogRoute?
    @State private var summaryOpen = false
    @State private var routinesOpen = false
    @State private var liveOpen = false
    @State private var setSuggestionsOpen = false
    @State private var suggestedEntry: LogRoute?
    @State private var suggestedRoutine: WorkoutRoutine?
    @State private var routineToLog: WorkoutRoutine?
    @State private var selectedDate: Date?

    private var calendar: Calendar { .current }

    var body: some View {
        TimelineView(.everyMinute) { clock in
            let date = selectedDate ?? clock.date
            let summary = store.summary(for: date)
            let week = store.week(ending: clock.date)
            let future = calendar.compare(date, to: clock.date, toGranularity: .day) == .orderedDescending
            ScrollViewReader { scroll in
                Page {
                    PageHeading(eyebrow: "Training journal", title: "Workout log", detail: "Welcome, \(athlete.name).")
                    HStack(spacing: 9) {
                        Button { liveOpen = true } label: { Label("Live workout", systemImage: "play.fill") }
                            .buttonStyle(PrimaryButton())
                        if !future {
                            Button { routinesOpen = true } label: {
                                Image(systemName: "list.bullet.rectangle")
                                    .frame(width: 53, height: 53).background(panel, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Workout routines")
                        }
                    }
                    if !future {
                        Button { setSuggestionsOpen = true } label: {
                            IconRow(icon: "scope", title: "Suggested sets", detail: "Pick a body part and load a workout")
                        }
                        .buttonStyle(.plain)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Daily workouts").font(.headline).accessibilityAddTraits(.isHeader)
                        WorkoutDayTiles(
                            date: date, now: clock.date, workouts: summary.workouts.sorted { $0.date > $1.date },
                            onSelectDay: selectDay,
                            onEdit: { route = LogRoute(workout: $0) },
                            onLogPlan: { route = LogRoute(scheduled: $0) },
                            onAdd: { route = LogRoute(date: date) }
                        )
                        if !future {
                            let energy = WorkoutEnergy(workouts: summary.workouts, athlete: athlete,
                                                       measurements: store.data.measurements)
                            Button { summaryOpen = true } label: {
                                IconRow(icon: "chart.bar.xaxis", title: "Workout review",
                                        detail: energy.calorieLabel.map { "\($0) estimated · Day, week, month" }
                                            ?? "Muscles trained · Day, week, month")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .id("workout-day")
                    if health.isEnabled && !future {
                        let day = calendar.startOfDay(for: date)
                        AppleHealthDayCard(date: day).id(day)
                    }
                    WorkoutActivityDashboard(days: week, now: clock.date, selected: date, goal: athlete.weeklyGoal) { day in
                        selectDay(day)
                        scroll.scrollTo("workout-day", anchor: .top)
                    }
                    if let next = store.data.plan?.days.first(where: {
                        !$0.complete && $0.date >= calendar.startOfDay(for: clock.date)
                    }) {
                        Button { navigate(.planner) } label: {
                            IconRow(icon: "calendar", title: next.title, detail: "Next in your plan · \(next.date.formatted(.dateTime.month(.abbreviated).day()))")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .fullScreenCover(isPresented: $liveOpen) {
                LiveWorkoutView(exercise: nil, onSaved: selectDay)
            }
            .sheet(item: $route) { entry in
                LogForm(route: entry) { savedDate in
                    selectedDate = calendar.isDateInToday(savedDate) ? nil : savedDate
                }
            }
            .sheet(isPresented: $setSuggestionsOpen, onDismiss: {
                if let entry = suggestedEntry { route = entry }
                if let routine = suggestedRoutine { routineToLog = routine }
                suggestedEntry = nil
                suggestedRoutine = nil
            }) {
                WorkoutSetPicker(initialArea: athlete.focusAreas?.first ?? .chest,
                                 routineAction: "Load all exercises") { selection in
                    switch selection {
                    case .exercise(let exercise):
                        suggestedEntry = LogRoute(date: date, suggestion: exercise)
                    case .routine(let area, let exercises):
                        suggestedRoutine = WorkoutRoutine(name: "\(area.rawValue) workout",
                                                          exercises: exercises.map(\.routineExercise))
                    }
                }
            }
            .sheet(item: $routineToLog) { routine in
                RoutineEditor(logging: routine, date: date, onLogged: selectDay)
            }
            .sheet(isPresented: $summaryOpen) {
                WorkoutReviewSheet(date: date, athlete: athlete)
            }
            .sheet(isPresented: $routinesOpen) {
                RoutineLibrary(date: date, dayWorkouts: summary.workouts) { savedDate in
                    selectedDate = calendar.isDateInToday(savedDate) ? nil : savedDate
                }
            }
        }
    }

    private func selectDay(_ day: Date) {
        selectedDate = calendar.isDateInToday(day) ? nil : day
    }
}

private struct IconRow: View {
    var icon: String
    var title: String
    var detail: String

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(lavender)
                .frame(width: 42, height: 42).background(lavender.opacity(0.12), in: .rect(cornerRadius: 14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.bold()).foregroundStyle(.white)
                Text(detail).font(.caption).foregroundStyle(muted)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(muted)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(panel, in: .rect(cornerRadius: 19))
        .contentShape(.rect(cornerRadius: 19))
        .accessibilityElement(children: .combine)
    }
}

struct Sheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.subheadline.bold()).frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive(), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                content
            }
            .padding(22)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ink.ignoresSafeArea())
    }
}

struct LogRoute: Identifiable {
    var id = UUID()
    var exercise: Exercise?
    var workout: Workout?
    var scheduled: ScheduledExercise?
    var date: Date = .now
    var suggestion: WorkoutSetSuggestion?
}

struct Field: View {
    let title: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var hint: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(muted)
            TextField(title, text: $text, prompt: Text(hint))
                .keyboardType(keyboard)
                .padding(12)
                .background(.white.opacity(0.055), in: .rect(cornerRadius: 12))
        }
    }
}

struct LogForm: View {
    @Environment(TrainingStore.self) private var store
    @Environment(AppleHealthStore.self) private var health
    @Environment(\.dismiss) private var dismiss
    let route: LogRoute
    var onSaved: (Date) -> Void
    @State private var date: Date
    @State private var draft: ExerciseDraft
    @State private var confirmingDelete = false
    @State private var shareOpen = false
    @State private var setSuggestionsOpen = false
    @State private var suggestionTask: Task<Void, Never>?
    @State private var suggestion: Set<MuscleArea>?

    init(route: LogRoute, onSaved: @escaping (Date) -> Void = { _ in }) {
        self.route = route
        self.onSaved = onSaved
        let workout = route.workout
        let source = workout ?? route.scheduled?.workout
        _date = State(initialValue: source?.date ?? route.date)
        var initial = source.map(ExerciseDraft.init(workout:)) ?? ExerciseDraft()
        if workout == nil, let exercise = route.exercise {
            initial.name = exercise.name
            initial.category = exercise.category
        }
        if let suggestion = route.suggestion {
            initial = ExerciseDraft(exercise: suggestion.routineExercise)
        }
        _draft = State(initialValue: initial)
    }

    private var valid: Bool {
        Calendar.current.compare(date, to: .now, toGranularity: .day) != .orderedDescending
            && draft.exercise(requiresResults: true) != nil
    }

    var body: some View {
        Sheet {
            PageHeading(title: route.workout == nil ? "Log workout" : "Edit workout")
            if route.workout == nil && route.scheduled == nil {
                Button {
                    setSuggestionsOpen = true
                } label: {
                    Label("Suggested sets", systemImage: "scope")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .sheet(isPresented: $setSuggestionsOpen) {
                    WorkoutSetPicker(initialArea: store.data.athlete?.focusAreas?.first ?? .chest) { selection in
                        if case .exercise(let exercise) = selection {
                            draft = ExerciseDraft(exercise: exercise.routineExercise)
                        }
                    }
                }
            }
            Card {
                DatePicker("Workout date", selection: $date, in: ...Date.now, displayedComponents: .date)
                ExerciseInputs(draft: $draft)
            }
            Card {
                let guessed = MuscleTargets.forExercise(draft.name)?.primary.map(\.rawValue).joined(separator: ", ")
                DisclosureGroup("Muscle groups") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(guessed.map { "Suggested: \($0). Select any groups to override." }
                             ?? "Choose the main muscles if this is a custom exercise.")
                            .font(.footnote).foregroundStyle(muted)
                        MuscleChoices(selected: $draft.areas)
                        if guessed == nil, !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                           (store.data.athlete?.age ?? 0) >= 18, FitnessCoach.available {
                            Button {
                                suggestMuscleGroups()
                            } label: {
                                Label(suggestionTask == nil ? "Ask AI for muscle groups" : "Checking exercise…", systemImage: "sparkles")
                            }
                            .font(.subheadline.weight(.semibold)).disabled(suggestionTask != nil)
                            if let suggestion {
                                if suggestion.isEmpty {
                                    Text("AI couldn’t identify this exercise. Select groups manually.")
                                        .font(.footnote).foregroundStyle(muted)
                                } else {
                                    let names = MuscleArea.allCases.filter(suggestion.contains).map(\.rawValue)
                                    Button("Use AI suggestion: " + names.joined(separator: ", ")) {
                                        draft.areas = suggestion
                                        self.suggestion = nil
                                    }
                                    .font(.footnote.weight(.medium))
                                }
                            }
                        }
                    }
                    .padding(.top, 9)
                }
                if !draft.areas.isEmpty {
                    Text(MuscleArea.allCases.filter(draft.areas.contains).map(\.rawValue).joined(separator: ", "))
                        .font(.caption).foregroundStyle(muted)
                } else if let guessed {
                    Text(guessed).font(.caption).foregroundStyle(muted)
                }
            }
            Button("Save workout", action: save).buttonStyle(PrimaryButton())
                .disabled(!valid).opacity(valid ? 1 : 0.45)
            if let saved = route.workout {
                if health.isEnabled {
                    Button {
                        shareOpen = true
                    } label: {
                        Label("Share saved workout with Apple Health", systemImage: "heart")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                Button("Delete workout", role: .destructive) { confirmingDelete = true }
                    .frame(maxWidth: .infinity)
                if store.data.workouts.first(where: { $0.id == saved.id })?.healthShare?.completed == true {
                    Text("Shared with Apple Health").font(.footnote).foregroundStyle(muted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .confirmationDialog("Delete this workout?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete workout", role: .destructive) {
                if store.save({ data in data.workouts.removeAll { $0.id == route.workout?.id } }) { dismiss() }
            }
        } message: {
            Text("This removes the entry from Fit Cult. If it was shared, you can manage that workout in Apple Health.")
        }
        .sheet(isPresented: $shareOpen) {
            if let current = store.data.workouts.first(where: { $0.id == route.workout?.id }) {
                ShareWorkoutWithHealth(workout: current)
            }
        }
        .onChange(of: draft.name) {
            suggestionTask?.cancel()
            suggestionTask = nil
            suggestion = nil
        }
        .onDisappear { suggestionTask?.cancel() }
    }

    private func suggestMuscleGroups() {
        let exercise = draft.name
        suggestionTask = Task {
            let result = await FitnessCoach.suggestMuscles(for: exercise)
            guard !Task.isCancelled else { return }
            suggestion = result
            suggestionTask = nil
        }
    }

    private func save() {
        guard valid, let exercise = draft.exercise(requiresResults: true) else { return }
        var workout = exercise.workout(at: WorkoutDay.editedDate(date, original: route.workout?.date))
        workout.id = route.workout?.id ?? workout.id
        if store.save({ data in
            if let index = data.workouts.firstIndex(where: { $0.id == workout.id }) {
                workout.healthShare = data.workouts[index].healthShare
                if workout.minutes == data.workouts[index].minutes {
                    workout.elapsedSeconds = data.workouts[index].elapsedSeconds
                }
                data.workouts[index] = workout
            } else {
                data.workouts.append(workout)
            }
            if let id = route.scheduled?.id {
                data.schedule.removeAll { $0.id == id }
            }
        }) {
            onSaved(workout.date)
            dismiss()
        }
    }
}

struct ProfileForm: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let existing: Athlete
    @State private var name: String
    @State private var age: String
    @State private var height: String
    @State private var weight: String
    @State private var fat: String
    @State private var goal: Int
    @State private var gender: ProfileGender?
    @State private var frame: BodyBuild?
    @State private var trainingGoal: TrainingGoal?
    @State private var targetFat: String
    @State private var focus: Set<MuscleArea>
    @State private var duration: Int?

    init(existing: Athlete) {
        self.existing = existing
        _name = State(initialValue: existing.name)
        _age = State(initialValue: String(existing.age))
        _height = State(initialValue: numberText(existing.height))
        _weight = State(initialValue: numberText(existing.weight))
        _fat = State(initialValue: existing.bodyFat.map(numberText) ?? "")
        _goal = State(initialValue: existing.weeklyGoal)
        _gender = State(initialValue: existing.gender)
        _frame = State(initialValue: existing.build)
        _trainingGoal = State(initialValue: existing.trainingGoal)
        _targetFat = State(initialValue: existing.targetBodyFat.map(numberText) ?? "")
        _focus = State(initialValue: Set(existing.focusAreas ?? []))
        _duration = State(initialValue: existing.preferredMinutes)
    }

    private var athlete: Athlete? {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let bodyFat = decimal(fat)
        let target = decimal(targetFat)
        guard !cleanName.isEmpty, cleanName.count <= 80, let years = Int(age), (13...120).contains(years),
              let cm = decimal(height), (75...260).contains(cm),
              let kg = decimal(weight), (20...500).contains(kg),
              fat.isEmpty || (bodyFat.map { (1...80).contains($0) } ?? false),
              years < 18 || targetFat.isEmpty || (target.map { (1...80).contains($0) } ?? false)
        else { return nil }
        var updated = existing
        updated.name = cleanName
        updated.age = years
        updated.height = cm
        updated.weight = kg
        updated.bodyFat = bodyFat
        updated.weeklyGoal = goal
        updated.gender = gender
        updated.build = frame
        updated.targetBodyFat = years >= 18 ? target : nil
        updated.trainingGoal = trainingGoal
        updated.focusAreas = focus.isEmpty ? nil : MuscleArea.allCases.filter(focus.contains)
        updated.preferredMinutes = duration
        return updated
    }

    var body: some View {
        Sheet {
            PageHeading(title: "Edit profile")
            fields
        }
    }

    private var fields: some View {
        Group {
            Card {
                Field(title: "Name", text: $name, hint: "Your name")
                HStack {
                    Field(title: "Age", text: $age, keyboard: .numberPad, hint: "Years")
                    Field(title: "Height", text: $height, keyboard: .decimalPad, hint: "cm")
                }
                HStack {
                    Field(title: "Weight", text: $weight, keyboard: .decimalPad, hint: "kg")
                    Field(title: "Body fat %", text: $fat, keyboard: .decimalPad, hint: "Optional")
                }
                if (Int(age) ?? 0) >= 18 {
                    Field(title: "Body fat goal %", text: $targetFat, keyboard: .decimalPad, hint: "Optional")
                }
                Stepper("Weekly goal: \(goal) \(goal == 1 ? "day" : "days")", value: $goal, in: 1...7)
                    .font(.subheadline)
            }
            Card {
                Picker("Gender", selection: $gender) {
                    Text("Not set").tag(nil as ProfileGender?)
                    ForEach(ProfileGender.allCases) { Text($0.rawValue).tag(Optional($0)) }
                }
                Picker("Frame", selection: $frame) {
                    Text("Not set").tag(nil as BodyBuild?)
                    ForEach(BodyBuild.allCases) {
                        Text($0.rawValue).tag(Optional($0))
                    }
                }
                Picker("Training goal", selection: $trainingGoal) {
                    Text("Not set").tag(nil as TrainingGoal?)
                    ForEach(TrainingGoal.allCases) { Text($0.rawValue).tag(Optional($0)) }
                }
                Picker("Typical workout", selection: $duration) {
                    Text("Not set").tag(nil as Int?)
                    ForEach([15, 30, 60], id: \.self) { Text("\($0) min").tag(Optional($0)) }
                }
                DisclosureGroup("Focus areas") {
                    MuscleChoices(selected: $focus).padding(.top, 8)
                }
            }
            Button("Save profile", action: save)
                .buttonStyle(PrimaryButton()).disabled(athlete == nil).opacity(athlete == nil ? 0.45 : 1)
        }
    }

    private func save() {
        guard let athlete else { return }
        let measurementsChanged = abs(existing.weight - athlete.weight) > 0.000_001 ||
            abs((existing.bodyFat ?? 0) - (athlete.bodyFat ?? 0)) > 0.000_001
        if store.save({ data in
            data.athlete = athlete
            if measurementsChanged {
                data.measurements.append(Measurement(date: .now, weight: athlete.weight, bodyFat: athlete.bodyFat))
            }
        }) { dismiss() }
    }
}

struct BrandMark: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = CGAffineTransform(scaleX: rect.width / 100, y: rect.height / 120)
        var trail = Path()
        trail.move(to: CGPoint(x: 14, y: 55))
        trail.addLines([CGPoint(x: 37, y: 32), CGPoint(x: 72, y: 48), CGPoint(x: 92, y: 32)])
        trail.move(to: CGPoint(x: 37, y: 59))
        trail.addLines([CGPoint(x: 66, y: 70), CGPoint(x: 44, y: 98)])
        trail.move(to: CGPoint(x: 33, y: 76))
        trail.addLine(to: CGPoint(x: 8, y: 111))
        var mark = trail.strokedPath(StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
        var flame = Path()
        flame.move(to: CGPoint(x: 62, y: 12))
        flame.addLine(to: CGPoint(x: 77, y: 1))
        flame.addQuadCurve(to: CGPoint(x: 72, y: 29), control: CGPoint(x: 87, y: 26))
        flame.addQuadCurve(to: CGPoint(x: 60, y: 6), control: CGPoint(x: 51, y: 31))
        flame.closeSubpath()
        mark.addPath(flame)
        return mark.applying(scale)
    }
}

private struct PlannerView: View {
    @Environment(TrainingStore.self) private var store
    @State private var focus: Focus
    @State private var weeks: Int
    @State private var meals: Bool
    @State private var replacePlan = false

    init(existing: TrainingPlan?, athlete: Athlete) {
        let preferences = Set(athlete.focusAreas?.map(\.planFocus) ?? [])
        _focus = State(initialValue: existing?.focus ?? (preferences.count == 1 ? preferences.first ?? .full : .full))
        _weeks = State(initialValue: existing?.weeks ?? 1)
        _meals = State(initialValue: existing?.meals ?? false)
    }

    var body: some View {
        Page {
            PageHeading(title: "Planner", detail: "Choose a focus and build your training schedule.")
            Card {
                Text("Training focus").font(.headline)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Focus.allCases) { option in
                        Button { focus = option } label: {
                            Label(option.rawValue, systemImage: option.icon).font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 47)
                                .foregroundStyle(focus == option ? lavender : .white)
                                .background(lavender.opacity(focus == option ? 0.19 : 0.05), in: .rect(cornerRadius: 13))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(focus == option ? [.isSelected] : [])
                    }
                }
                Picker("Plan length", selection: $weeks) {
                    Text("1 week").tag(1)
                    Text("4 weeks").tag(4)
                }
                .pickerStyle(.segmented)
                Toggle("Include meal ideas", isOn: $meals).tint(lavender)
            }
            Button(store.data.plan == nil ? "Create plan" : "Create new plan") {
                if store.data.plan == nil { generate() } else { replacePlan = true }
            }
            .buttonStyle(PrimaryButton())
            if let plan = store.data.plan {
                Card {
                    Text(plan.focus.rawValue).font(.title3.bold())
                    ProgressView(value: Double(plan.days.filter(\.complete).count), total: Double(max(1, plan.days.count)))
                        .accessibilityLabel("Plan completion")
                    Text("\(plan.days.filter(\.complete).count) of \(plan.days.count) days complete")
                        .font(.caption).foregroundStyle(muted)
                }
                ForEach(0..<plan.weeks, id: \.self) { week in
                    Card {
                        Text("Week \(week + 1)").font(.headline)
                        ForEach(Array(plan.days.dropFirst(week * 7).prefix(7).enumerated()), id: \.element.id) { offset, day in
                            planRow(day)
                            if plan.meals {
                                let menu = MealMenu.forDay(week * 7 + offset)
                                DisclosureGroup("Meal ideas") {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Label(menu.breakfast, systemImage: "sunrise").accessibilityLabel("Breakfast, \(menu.breakfast)")
                                        Label(menu.lunch, systemImage: "sun.max").accessibilityLabel("Lunch, \(menu.lunch)")
                                        Label(menu.dinner, systemImage: "moon").accessibilityLabel("Dinner, \(menu.dinner)")
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 8)
                                }
                                .font(.caption)
                                .padding(.leading, 30)
                            }
                        }
                    }
                }
            }
        }
        .confirmationDialog("Replace your current plan?", isPresented: $replacePlan, titleVisibility: .visible) {
            Button("Replace plan", role: .destructive, action: generate)
        } message: {
            Text("This resets the completion history for your current plan.")
        }
    }

    private func generate() {
        store.save { $0.plan = TrainingPlan.make(focus: focus, weeks: weeks, meals: meals) }
    }

    private func planRow(_ day: PlanDay) -> some View {
        Button {
            store.save { data in
                guard let index = data.plan?.days.firstIndex(where: { $0.id == day.id }) else { return }
                data.plan?.days[index].complete.toggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: day.complete ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(lavender).font(.title3)
                VStack(alignment: .leading, spacing: 4) {
                    Text(day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                        .font(.caption.weight(.semibold)).foregroundStyle(lavender)
                    Text(day.title).font(.subheadline.bold()).foregroundStyle(.white)
                    Text(day.detail).font(.caption).foregroundStyle(muted)
                }
                Spacer()
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(day.complete ? "Complete" : "Incomplete")
    }
}

private struct CoachView: View {
    @Environment(TrainingStore.self) private var store
    @Environment(GeminiSettings.self) private var gemini
    @State private var prompt = ""
    @State private var geminiSettingsOpen = false
    @State private var providerNotice: String?
    @FocusState private var typing: Bool
    private var pending: Bool { store.coachPending }
    private var canUseGemini: Bool { (store.data.athlete?.age ?? 0) >= 18 }
    private var usingGemini: Bool { canUseGemini && gemini.isConfigured }
    private var deviceProvider: String { FitnessCoach.available ? "On-device AI · Apple Intelligence" : "Built-in guidance" }

    var body: some View {
        ScrollViewReader { scroll in
            Page {
                HStack(alignment: .top) {
                    PageHeading(title: "Coach", detail: usingGemini ? "Gemini · General fitness questions" : deviceProvider)
                    if canUseGemini {
                        Button { geminiSettingsOpen = true } label: {
                            Label(gemini.isConfigured ? "Gemini" : "Connect Gemini", systemImage: "key")
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(panel, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                if store.data.messages.isEmpty {
                    Card {
                        Image(systemName: "sparkles").font(.title).foregroundStyle(lavender)
                        Text("What do you want to work on?").font(.headline)
                        ForEach(["How can I lose fat around my hips and belly?", "Review today’s training", "Suggest a weekly routine"], id: \.self) { question in
                            Button {
                                send(question)
                            } label: {
                                HStack {
                                    Text(question).multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                }
                                .font(.subheadline)
                                .padding(12)
                                .background(lavender.opacity(0.10), in: .rect(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .disabled(pending)
                        }
                    }
                }
                ForEach(store.data.messages) { message in
                    VStack(alignment: .leading, spacing: 7) {
                        Text(message.user ? "YOU" : (message.source ?? "COACH").uppercased())
                            .font(.caption2.bold()).tracking(1.1).foregroundStyle(lavender)
                        Text(message.text).font(.subheadline).textSelection(.enabled)
                    }
                    .padding(14)
                    .frame(maxWidth: 440, alignment: .leading)
                    .background(message.user ? lavender.opacity(0.17) : panel, in: .rect(cornerRadius: 16))
                    .frame(maxWidth: .infinity, alignment: message.user ? .trailing : .leading)
                    .id(message.id)
                }
                if pending {
                    HStack { ProgressView(); Text("Preparing a reply…").font(.footnote).foregroundStyle(muted) }
                }
                if let providerNotice {
                    Text(providerNotice).font(.footnote).foregroundStyle(muted)
                }
                VStack(alignment: .leading, spacing: 7) {
                    if usingGemini {
                        Text("Gemini is for general questions. Keep personal and medical details out of prompts sent to Google.")
                            .font(.caption).foregroundStyle(muted)
                    }
                    HStack(spacing: 8) {
                        TextField("Ask Coach", text: $prompt, axis: .vertical)
                            .lineLimit(1...3)
                            .focused($typing)
                        Button { send(prompt) } label: {
                            Image(systemName: "arrow.up.circle.fill").font(.system(size: 30))
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Send message")
                        .disabled(pending || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.leading, 14)
                    .padding(.trailing, 4)
                    .background(panel, in: .rect(cornerRadius: 18))
                }
                .id("composer")
            }
            .onChange(of: store.data.messages.count) { scroll.scrollTo("composer", anchor: .bottom) }
            .onChange(of: typing) { _, focused in if focused { scroll.scrollTo("composer", anchor: .bottom) } }
        }
        .sheet(isPresented: $geminiSettingsOpen) { GeminiSettingsView() }
        .onAppear { gemini.refresh() }
    }

    private func send(_ raw: String) {
        let question = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        guard !pending, !question.isEmpty else { return }
        guard store.save({ $0.messages.append(ChatMessage(user: true, text: question)) }) else { return }
        prompt = ""
        typing = false
        store.coachPending = true
        let context = store.data
        let summary = store.summary()
        let useCloud = usingGemini && GeminiPrompt.canSend(question)
        providerNotice = usingGemini && !useCloud ? "Using the local coach for this question." : nil
        Task {
            defer { store.coachPending = false }
            if useCloud {
                do {
                    let answer = try await gemini.reply(to: question)
                    store.save { $0.messages.append(ChatMessage(user: false, text: answer, source: "Gemini")) }
                    return
                } catch {
                    providerNotice = (error as? GeminiError ?? .unavailable).localizedDescription
                }
            }
            let reply = await FitnessCoach.reply(to: question, context: context, today: summary)
            store.save { $0.messages.append(reply) }
        }
    }
}

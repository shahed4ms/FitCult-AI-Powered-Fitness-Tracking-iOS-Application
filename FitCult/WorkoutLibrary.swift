import SwiftUI

struct WorkoutLibrary: View {
    private enum Section: String, CaseIterable, Identifiable {
        case exercises = "Exercises"
        case days = "Days"
        case home = "Home"
        case equipment = "Equipment"

        var id: Self { self }
        var icon: String {
            switch self {
            case .exercises: "figure.strengthtraining.functional"
            case .days: "calendar"
            case .home: "house"
            case .equipment: "dumbbell"
            }
        }
        var searchPrompt: String {
            switch self {
            case .exercises, .days: "Search exercises"
            case .home: "Search home exercises"
            case .equipment: "Search equipment"
            }
        }
    }

    @State private var section = Section.exercises
    @State private var exerciseQuery = ""
    @State private var homeQuery = ""
    @State private var equipmentQuery = ""
    @State private var category: Category?
    @State private var equipmentKind: WorkoutEquipment.Kind?
    @FocusState private var searchFocused: Bool
    @State private var guide: WorkoutGuideDestination?
    @State private var pendingLog: LogRoute?
    @State private var presentedLog: LogRoute?
    @State private var pendingLive: LiveWorkoutRoute?
    @State private var live: LiveWorkoutRoute?
    @State private var routine: WorkoutRoutine?

    private var exercises: [Exercise] {
        Exercise.search(section == .home ? homeQuery : exerciseQuery, category: category, noEquipment: section == .home)
    }

    private var equipment: [WorkoutEquipment] {
        WorkoutEquipment.catalog.filter { item in
            (equipmentKind == nil || equipmentKind == item.kind)
                && matches(equipmentQuery, fields: [item.name, item.use, item.targets, item.kind.rawValue]
                           + item.exerciseNames)
        }
    }

    var body: some View {
        Page {
            PageHeading(title: "Workouts", detail: "Explore exercises and learn how to set up gym equipment.")
            sectionPicker
            if section == .days {
                TrainingDaysView(
                    showExercise: { guide = .exercise($0) },
                    logRoutine: { routine = $0 },
                    startLive: { title, suggestions in
                        live = LiveWorkoutRoute(title: title, suggestions: suggestions)
                    }
                )
            } else {
                if section == .home {
                    Label("No equipment required", systemImage: "checkmark.circle")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(lavender)
                }
                searchField
                if section == .home && homeQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    homeRoutines
                }
                filters
                results
            }
        }
        .sheet(item: $guide, onDismiss: {
            presentedLog = pendingLog
            pendingLog = nil
            live = pendingLive
            pendingLive = nil
        }) { destination in
            WorkoutGuide(initial: destination) { exercise in
                pendingLog = LogRoute(exercise: exercise)
                guide = nil
            } onLive: { exercise in
                pendingLive = LiveWorkoutRoute(exercise: exercise)
                guide = nil
            }
        }
        .sheet(item: $routine) { RoutineEditor(logging: $0) }
        .sheet(item: $presentedLog) { route in LogForm(route: route) }
        .fullScreenCover(item: $live) { route in
            LiveWorkoutView(exercise: route.exercise, title: route.title, plan: route.suggestions)
        }
    }

    private var homeRoutines: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Home routines").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(WorkoutRoutine.homePresets) { routine in
                Button {
                    searchFocused = false
                    self.routine = routine
                } label: {
                    WorkoutLibraryRow(title: routine.name, subtitle: "Routine", icon: "list.bullet.rectangle",
                                      summary: routine.exercises.map(\.name).joined(separator: " · "),
                                      footer: nil)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the routine log")
            }
        }
    }

    private var sectionPicker: some View {
        HStack(spacing: 5) {
            ForEach(Section.allCases) { option in
                Button {
                    if section != option {
                        searchFocused = false
                        section = option
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: option.icon).accessibilityHidden(true)
                        Text(option.rawValue).lineLimit(1).minimumScaleFactor(0.78)
                    }
                        .font(.subheadline.weight(.semibold))
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(section == option ? Color.black : muted)
                        .background(section == option ? lavender : .clear, in: .rect(cornerRadius: 13))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option == .days ? "Training days" : option.rawValue)
                .accessibilityAddTraits(section == option ? .isSelected : [])
            }
        }
        .padding(4)
        .background(panel, in: .rect(cornerRadius: 17))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Workout library")
    }

    private var searchField: some View {
        let query = switch section {
        case .exercises, .days: $exerciseQuery
        case .home: $homeQuery
        case .equipment: $equipmentQuery
        }
        return HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(lavender)
                .accessibilityHidden(true)
            TextField(section.searchPrompt, text: query)
                .focused($searchFocused)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { searchFocused = false }
            if !query.wrappedValue.isEmpty {
                Button { query.wrappedValue = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(muted)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 15)
        .padding(.trailing, 5)
        .frame(minHeight: 54)
        .background(panel, in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(lavender.opacity(searchFocused ? 0.65 : 0.16)))
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 7) {
                if section != .equipment {
                    filter("All", selected: category == nil) { category = nil }
                    ForEach(Category.allCases, id: \.self) { option in
                        filter(option.rawValue, selected: category == option) { category = option }
                    }
                } else {
                    filter("All", selected: equipmentKind == nil) { equipmentKind = nil }
                    ForEach(WorkoutEquipment.Kind.allCases, id: \.self) { option in
                        filter(option.rawValue, selected: equipmentKind == option) { equipmentKind = option }
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .accessibilityLabel(section == .equipment ? "Equipment categories" : "Exercise categories")
    }

    private func filter(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(selected ? lavender : muted)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(selected ? lavender.opacity(0.16) : panel, in: Capsule())
                .overlay(Capsule().strokeBorder(selected ? lavender.opacity(0.42) : .white.opacity(0.08)))
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var results: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            switch section {
            case .days: EmptyView()
            case .exercises, .home:
                if exercises.isEmpty { emptyState("No matching exercises") }
                ForEach(exercises) { exercise in
                    row(.exercise(exercise), summary: exercise.muscles, footer: exercise.equipmentLabel)
                }
            case .equipment:
                if equipment.isEmpty { emptyState("No matching equipment") }
                ForEach(equipment) { item in
                    row(.equipment(item), summary: item.use, footer: nil)
                }
            }
        }
    }

    private func row(_ destination: WorkoutGuideDestination, summary: String, footer: String?) -> some View {
        Button {
            searchFocused = false
            guide = destination
        } label: {
            WorkoutLibraryRow(
                title: destination.title, subtitle: destination.subtitle,
                icon: destination.icon, summary: summary, footer: footer
            )
        }
        .buttonStyle(.plain)
    }

    private func emptyState(_ title: String) -> some View {
        Card {
            Label(title, systemImage: "magnifyingglass").font(.headline)
            Text("Try a different search or filter.").font(.subheadline).foregroundStyle(muted)
        }
    }

    private func matches(_ query: String, fields: [String]) -> Bool {
        let keys = fields.map(ExerciseSuggestion.key)
        return ExerciseSuggestion.key(query).split(separator: " ").allSatisfy { word in
            keys.contains { $0.contains(word) }
        }
    }
}

private enum WorkoutGuideDestination: Identifiable {
    case exercise(Exercise)
    case equipment(WorkoutEquipment)

    var id: String {
        switch self {
        case .exercise(let exercise): "exercise/\(exercise.id)"
        case .equipment(let item): "equipment/\(item.id)"
        }
    }

    var title: String {
        switch self {
        case .exercise(let exercise): exercise.name
        case .equipment(let item): item.name
        }
    }

    var subtitle: String {
        switch self {
        case .exercise(let exercise): exercise.category.rawValue
        case .equipment(let item): item.kind.rawValue
        }
    }

    var icon: String {
        switch self {
        case .exercise(let exercise): exercise.category == .strength ? exercise.focus.icon : exercise.category.icon
        case .equipment(let item): item.icon
        }
    }
}

private struct WorkoutLibraryRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let summary: String
    let footer: String?

    var body: some View {
        HStack(alignment: .center, spacing: 13) {
            if footer != nil {
                ExerciseArtwork(name: title, fallback: icon)
                    .frame(width: 57, height: 49)
                    .background(lavender.opacity(0.10), in: .rect(cornerRadius: 12))
            } else {
                WorkoutGlyph(icon: icon, size: 48)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(subtitle)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(lavender)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(muted)
                if let footer {
                    Label(footer, systemImage: "gym.bag")
                        .font(.caption)
                        .foregroundStyle(muted)
                        .padding(.top, 3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(muted)
                .accessibilityHidden(true)
        }
        .padding(13)
        .background(panel, in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.09)))
        .contentShape(.rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

private struct WorkoutGlyph: View {
    let icon: String
    let size: CGFloat

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(lavender)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [lavender.opacity(0.25), lavender.opacity(0.08)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .rect(cornerRadius: size * 0.29)
            )
            .accessibilityHidden(true)
    }
}

private struct WorkoutGuide: View {
    @State private var trail: [WorkoutGuideDestination]
    let onLog: (Exercise) -> Void
    let onLive: (Exercise) -> Void

    init(initial: WorkoutGuideDestination, onLog: @escaping (Exercise) -> Void, onLive: @escaping (Exercise) -> Void) {
        _trail = State(initialValue: [initial])
        self.onLog = onLog
        self.onLive = onLive
    }

    var body: some View {
        if let destination = trail.last {
            Sheet {
                if trail.count > 1 {
                    Button {
                        trail.removeLast()
                    } label: {
                        Label("Back to \(trail[trail.count - 2].title)", systemImage: "chevron.backward")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(lavender)
                }

                if case .exercise(let exercise) = destination {
                    ExerciseArtwork(name: exercise.name, fallback: destination.icon)
                        .frame(height: 150)
                        .background(lavender.opacity(0.10), in: .rect(cornerRadius: 22))
                } else {
                    WorkoutGlyph(icon: destination.icon, size: 62)
                }
                PageHeading(eyebrow: destination.subtitle, title: destination.title)
                switch destination {
                case .exercise(let exercise):
                    exerciseDetails(exercise)
                case .equipment(let item):
                    equipmentDetails(item)
                }
            }
            .id(destination.id)
        }
    }

    @ViewBuilder
    private func exerciseDetails(_ exercise: Exercise) -> some View {
        overview(use: exercise.benefit, targets: exercise.muscles, equipment: exercise.equipmentLabel)
        steps("How to do it", exercise.steps)
        let equipment = WorkoutEquipment.forExercise(exercise)
        if !equipment.isEmpty {
            links("Equipment guides", equipment.map(WorkoutGuideDestination.equipment))
        }
        Button { onLive(exercise) } label: { Label("Start live workout", systemImage: "play.fill") }
            .buttonStyle(PrimaryButton())
        Button { onLog(exercise) } label: {
            Label("Log manually", systemImage: "plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
        .foregroundStyle(lavender)
    }

    @ViewBuilder
    private func equipmentDetails(_ item: WorkoutEquipment) -> some View {
        overview(use: item.use, targets: item.targets)
        steps("How to use it", item.steps)
        links("Exercises to try", item.exercises.map(WorkoutGuideDestination.exercise))
    }

    private func overview(use: String, targets: String, equipment: String? = nil) -> some View {
        Card {
            Text("What it’s for").font(.headline).accessibilityAddTraits(.isHeader)
            Text(use).font(.subheadline).foregroundStyle(muted)
            Divider()
            Label(targets, systemImage: "scope")
                .accessibilityLabel("Target areas. \(targets)")
                .font(.subheadline)
            if let equipment {
                Label(equipment, systemImage: "gym.bag").font(.subheadline).foregroundStyle(muted)
            }
        }
    }

    private func steps(_ title: String, _ instructions: [String]) -> some View {
        Card {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(Array(instructions.enumerated()), id: \.offset) { index, instruction in
                HStack(alignment: .top, spacing: 11) {
                    Text("\(index + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(lavender)
                        .frame(width: 24, height: 24)
                        .background(lavender.opacity(0.16), in: Circle())
                    Text(instruction)
                        .font(.subheadline)
                        .foregroundStyle(muted)
                        .padding(.top, 2)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func links(_ title: String, _ destinations: [WorkoutGuideDestination]) -> some View {
        Card {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(destinations) { destination in
                Button {
                    if let index = trail.firstIndex(where: { $0.id == destination.id }) {
                        trail = Array(trail.prefix(through: index))
                    } else {
                        trail.append(destination)
                    }
                } label: {
                    HStack {
                        Label(destination.title, systemImage: destination.icon)
                        Spacer()
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(lavender)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

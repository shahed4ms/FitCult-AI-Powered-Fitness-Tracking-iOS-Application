import SwiftUI

struct RoutineLibrary: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    let dayWorkouts: [Workout]
    var onLogged: (Date) -> Void
    @State private var route: RoutineRoute?
    @State private var deleting: WorkoutRoutine?
    @State private var loggedDate: Date?

    var body: some View {
        Sheet {
            PageHeading(eyebrow: date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()),
                        title: "Workout routines", detail: "Save the exercises you repeat, then adjust the numbers when you log them.")
            Button {
                route = .create([])
            } label: {
                Label("Build a routine", systemImage: "plus")
            }
            .buttonStyle(PrimaryButton())
            if !dayWorkouts.isEmpty {
                Button {
                    route = .create(dayWorkouts)
                } label: {
                    Label("Save this day as a routine", systemImage: "square.on.square")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .font(.subheadline.weight(.semibold))
            }
            if store.data.routines.isEmpty {
                Card {
                    Label("No saved routines yet", systemImage: "list.bullet.rectangle")
                        .font(.subheadline).foregroundStyle(muted)
                }
            }
            ForEach(store.data.routines) { routine in
                Card {
                    Text(routine.name).font(.headline)
                    Text(routine.exercises.map(\.name).formatted(.list(type: .and)))
                        .lineLimit(2).font(.subheadline).foregroundStyle(muted)
                    HStack {
                        Button {
                            route = .log(routine)
                        } label: {
                            Label("Log routine", systemImage: "arrow.right.circle")
                                .frame(minHeight: 44)
                        }
                        Spacer()
                        Menu {
                            Button("Edit routine", systemImage: "pencil") { route = .edit(routine) }
                            Button("Delete routine", systemImage: "trash", role: .destructive) { deleting = routine }
                        } label: {
                            Image(systemName: "ellipsis").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Options for \(routine.name)")
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
        .sheet(item: $route, onDismiss: {
            if let loggedDate {
                onLogged(loggedDate)
                dismiss()
            }
        }) { route in
            RoutineEditor(route: route, date: date) { logged in
                loggedDate = logged
            }
        }
        .confirmationDialog("Delete this routine?", isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }
        ), titleVisibility: .visible, presenting: deleting) { routine in
            Button("Delete routine", role: .destructive) {
                store.save { $0.routines.removeAll { $0.id == routine.id } }
            }
        } message: { routine in
            Text(routine.name)
        }
    }
}

private enum RoutineRoute: Identifiable {
    case create([Workout])
    case edit(WorkoutRoutine)
    case log(WorkoutRoutine)

    var id: String {
        switch self {
        case .create: "create"
        case .edit(let routine): "edit-\(routine.id)"
        case .log(let routine): "log-\(routine.id)"
        }
    }

    var logsWorkout: Bool {
        if case .log = self { return true }
        return false
    }
}

struct RoutineEditor: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let route: RoutineRoute
    var onLogged: (Date) -> Void
    @State private var date: Date
    @State private var name: String
    @State private var exercises: [ExerciseDraft]
    @State private var expanded: Set<UUID>
    @State private var error: String?
    @State private var didSave = false

    init(logging routine: WorkoutRoutine, date: Date = .now, onLogged: @escaping (Date) -> Void = { _ in }) {
        self.init(route: .log(routine), date: date, onLogged: onLogged)
    }

    fileprivate init(route: RoutineRoute, date: Date, onLogged: @escaping (Date) -> Void) {
        self.route = route
        self.onLogged = onLogged
        _date = State(initialValue: date)
        let rows: [ExerciseDraft]
        switch route {
        case .create(let fromDay):
            _name = State(initialValue: "")
            rows = fromDay.isEmpty ? [ExerciseDraft()] : fromDay.map(ExerciseDraft.init(workout:))
        case .edit(let routine), .log(let routine):
            _name = State(initialValue: routine.name)
            rows = routine.exercises.map(ExerciseDraft.init(exercise:))
        }
        _exercises = State(initialValue: rows)
        let initialOpen = rows.count == 1 ? Set(rows.prefix(1).map(\.id)) : []
        _expanded = State(initialValue: initialOpen)
    }

    private var logging: Bool { route.logsWorkout }
    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var active: [ExerciseDraft] { logging ? exercises.filter(\.included) : exercises }
    private var valid: Bool {
        !didSave && !active.isEmpty
            && (logging || (!cleanName.isEmpty && cleanName.count <= 70))
            && (!logging || Calendar.current.compare(date, to: .now, toGranularity: .day) != .orderedDescending)
            && active.allSatisfy { $0.exercise(requiresResults: logging) != nil }
    }

    var body: some View {
        Sheet {
            PageHeading(eyebrow: logging ? "Log routine" : nil,
                        title: logging ? name : "Build routine",
                        detail: logging
                        ? "Adjust the actual sets, reps and weights, and skip exercises you didn’t do."
                        : "Name your routine and add your exercises. Sets, reps, load and duration can be filled in later.")
            Card {
                if logging {
                    DatePicker("Workout date", selection: $date, in: ...Date.now, displayedComponents: .date)
                } else {
                    Field(title: "Routine name", text: $name, hint: "e.g. Push day")
                }
            }
            ForEach($exercises) { $exercise in
                exerciseCard($exercise)
            }
            Button {
                let new = ExerciseDraft()
                exercises.append(new)
                expanded.insert(new.id)
            } label: {
                Label("Add exercise", systemImage: "plus.circle").frame(maxWidth: .infinity, minHeight: 44)
            }
            .font(.subheadline.weight(.semibold))
            if logging {
                Text("\(active.count) of \(exercises.count) exercises selected")
                    .font(.footnote).foregroundStyle(muted)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(lavender) }
            Button(logging ? "Log selected exercises" : "Save routine", action: save)
                .buttonStyle(PrimaryButton())
                .disabled(!valid)
                .opacity(valid ? 1 : 0.48)
        }
    }

    private func exerciseCard(_ draft: Binding<ExerciseDraft>) -> some View {
        let item = draft.wrappedValue
        let label = item.name.isEmpty ? "New exercise" : item.name
        let detail = item.exercise(requiresResults: false)?.workout(at: date).logDetail ?? item.category.rawValue
        let invalid = item.included && item.exercise(requiresResults: logging) == nil
        return Card {
            if logging {
                Toggle("Include \(label)", isOn: draft.included)
                    .labelsHidden()
                    .overlay(alignment: .leading) {
                        Text(item.included ? "Included in this log" : "Skipped")
                            .font(.caption.weight(.medium)).foregroundStyle(muted)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .accessibilityLabel("Include \(label)")
            }
            DisclosureGroup(isExpanded: Binding(
                get: { expanded.contains(item.id) },
                set: { open in if open { expanded.insert(item.id) } else { expanded.remove(item.id) } }
            )) {
                VStack(alignment: .leading, spacing: 12) {
                    ExerciseInputs(draft: draft, template: !logging)
                    DisclosureGroup("Muscle groups") {
                        MuscleChoices(selected: draft.areas).padding(.top, 8)
                    }
                    if !logging {
                        Button("Remove exercise", systemImage: "minus.circle", role: .destructive) {
                            exercises.removeAll { $0.id == item.id }
                            expanded.remove(item.id)
                        }
                        .font(.footnote.weight(.semibold)).padding(.top, 4)
                    }
                }
                .padding(.top, 12)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(label).font(.headline).foregroundStyle(.white)
                    Text(logging && invalid ? "Enter or correct workout details" : detail)
                        .font(.caption).foregroundStyle(logging && invalid ? lavender : muted)
                }
            }
        }
    }

    private func save() {
        guard valid else { return }
        let items = active.compactMap { $0.exercise(requiresResults: logging) }
        let success: Bool
        switch route {
        case .create:
            success = store.save { $0.routines.append(WorkoutRoutine(name: cleanName, exercises: items)) }
        case .edit(let routine):
            guard let index = store.data.routines.firstIndex(where: { $0.id == routine.id }) else {
                error = "This routine is no longer available."
                return
            }
            success = store.save { $0.routines[index] = WorkoutRoutine(id: routine.id, name: cleanName, exercises: items) }
        case .log:
            let logDate = WorkoutDay.editedDate(date, original: nil)
            let workouts = items.map { $0.workout(at: logDate) }
            success = store.save { $0.workouts.append(contentsOf: workouts) }
            if success { onLogged(logDate) }
        }
        if success {
            didSave = true
            dismiss()
        }
        else { error = "Fit Cult couldn’t save these changes. Try again." }
    }
}

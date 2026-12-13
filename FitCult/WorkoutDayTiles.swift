import SwiftUI

struct WorkoutDayTiles: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let date: Date
    let now: Date
    let workouts: [Workout]
    let onSelectDay: (Date) -> Void
    let onEdit: (Workout) -> Void
    let onLogPlan: (ScheduledExercise) -> Void
    let onAdd: () -> Void
    @State private var calendarOpen = false
    @State private var dropTarget: Int?
    @State private var copies = 0

    private var future: Bool { calendar.compare(date, to: now, toGranularity: .day) == .orderedDescending }
    private var today: Bool { calendar.isDate(date, inSameDayAs: now) }

    var body: some View {
        let planned = store.scheduledExercises(on: date, calendar: calendar)
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                arrow(-1)
                Button {
                    calendarOpen = true
                } label: {
                    Text(today ? "Today" : date.formatted(.dateTime.month(.abbreviated).day().year()))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(today ? "Today, choose date" : "Choose date, \(date.formatted(date: .complete, time: .omitted))")
                .popover(isPresented: $calendarOpen) {
                    DatePicker("Workout day", selection: Binding(get: { date }, set: {
                        select($0)
                        calendarOpen = false
                    }), displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(14)
                    .presentationCompactAdaptation(.popover)
                }
                arrow(1)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 77), spacing: 8)], spacing: 8) {
                ForEach(workouts) { workout in
                    tile(workout) { onEdit(workout) }
                }
                ForEach(planned) { item in
                    tile(item.workout, scheduled: item) { if !future { onLogPlan(item) } }

                }
                if !future {
                    Button(action: onAdd) {
                        VStack(spacing: 6) {
                            Image(systemName: "plus").font(.headline)
                            Text("Log workout").font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(lavender)
                        .frame(maxWidth: .infinity, minHeight: 99)
                        .background(panel, in: .rect(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(lavender.opacity(0.22), style: .init(dash: [4, 4])))
                    }
                    .buttonStyle(.plain)
                }
            }

            if planned.isEmpty && workouts.isEmpty && future {
                Text("Drag an exercise onto a day arrow to plan it for that day.")
                    .font(.caption).foregroundStyle(muted).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .sensoryFeedback(.success, trigger: copies)
    }

    private func tile(_ workout: Workout, scheduled: ScheduledExercise? = nil, open: @escaping () -> Void) -> some View {
        let planned = scheduled != nil
        return Button(action: open) {
            VStack(spacing: 4) {
                Text(workout.name).font(.caption.weight(.semibold))
                    .lineLimit(2).minimumScaleFactor(0.78)
                    .frame(minHeight: 26)
                ExerciseArtwork(name: workout.name, fallback: workout.category.icon)
                    .frame(height: 34)
                Text(planned ? "Planned" : workout.logDetail)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(planned ? lavender : muted)
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
            .padding(.horizontal, 5).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 99)
            .background(LinearGradient(colors: [.white.opacity(0.15), panel],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: .rect(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(.white.opacity(0.14)))
            .contentShape(.rect(cornerRadius: 17))
        }
        .buttonStyle(.plain)
        .draggable(workout.id.uuidString)
        .accessibilityLabel(workout.name)
        .accessibilityValue(planned ? "Planned, \(workout.logDetail)" : workout.logDetail)
        .accessibilityAction(named: "Copy to next day") { copy(workout.id, offset: 1) }
        .contextMenu {
            if !planned || !future {
                Button(planned ? "Log workout" : "Edit workout", systemImage: planned ? "checkmark" : "pencil", action: open)
            }
            Button("Copy to next day", systemImage: "document.on.document") { copy(workout.id, offset: 1) }
            if let scheduled {
                Button("Remove planned exercise", systemImage: "trash", role: .destructive) {
                    store.save { $0.schedule.removeAll { $0.id == scheduled.id } }
                }
            }
        }
    }

    private func arrow(_ offset: Int) -> some View {
        let next = offset > 0
        return Button {
            if let day = calendar.date(byAdding: .day, value: offset, to: date) { select(day) }
        } label: {
            Image(systemName: next ? "chevron.right" : "chevron.left")
                .font(.footnote.bold())
                .frame(width: 44, height: 44)
                .foregroundStyle(dropTarget == offset ? Color.black : .white)
                .background(dropTarget == offset ? lavender : .white.opacity(0.10), in: Circle())
                .scaleEffect(dropTarget == offset && !reduceMotion ? 1.1 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(next ? "Next day" : "Previous day")
        .accessibilityHint("Drop an exercise here to copy it")
        .dropDestination(for: String.self) { payload, _ in
            var copied = false
            for id in payload.compactMap(UUID.init(uuidString:)) {
                copied = copy(id, offset: offset) || copied
            }
            return copied
        } isTargeted: { targeted in
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.23)) {
                if targeted { dropTarget = offset }
                else if dropTarget == offset { dropTarget = nil }
            }
        }
    }

    @discardableResult
    private func copy(_ id: UUID, offset: Int) -> Bool {
        guard let day = calendar.date(byAdding: .day, value: offset, to: date),
              store.copyWorkout(id, to: day, calendar: calendar) else { return false }
        copies += 1
        select(day)
        return true
    }

    private func select(_ day: Date) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { onSelectDay(day) }
    }
}

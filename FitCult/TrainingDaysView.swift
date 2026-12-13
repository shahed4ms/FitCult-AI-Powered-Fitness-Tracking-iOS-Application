import SwiftUI

struct TrainingDaysView: View {
    @State private var day = TrainingDay.legs
    @State private var homeOnly = false
    @State private var swaps: [TrainingDayTarget: String] = [:]

    private struct Group {
        let target: TrainingDayTarget
        let options: [WorkoutSetSuggestion]
    }

    let showExercise: (Exercise) -> Void
    let logRoutine: (WorkoutRoutine) -> Void
    let startLive: (String, [WorkoutSetSuggestion]) -> Void

    var body: some View {
        let groups = day.targets.map { Group(target: $0, options: $0.exercises(homeOnly: homeOnly)) }
        let picks = groups.compactMap { selected(for: $0.target, options: $0.options) }
        VStack(alignment: .leading, spacing: 14) {
            Card {
                Text("Training days").font(.headline).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 8)], spacing: 8) {
                    ForEach(TrainingDay.allCases) { option in
                        Button { day = option } label: {
                            Text(option.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 7)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(day == option ? lavender : .white.opacity(0.08), in: .rect(cornerRadius: 12))
                                .foregroundStyle(day == option ? .black : .white)
                                .contentShape(.rect(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(day == option ? .isSelected : [])
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Training day")
                Picker("Equipment", selection: $homeOnly) {
                    Text("Gym").tag(false)
                    Text("No equipment").tag(true)
                }
                .pickerStyle(.segmented)
            }
            Text(day.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            ForEach(groups, id: \.target) { group in
                if let pick = selected(for: group.target, options: group.options) {
                    let alternatives = group.options.filter { option in
                        option.id == pick.id || !picks.contains { $0.id == option.id }
                    }
                    groupCard(group.target, pick: pick, options: alternatives)
                }
            }
            Button {
                startLive(day.title, picks)
            } label: {
                Label("Start live workout", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButton())
            .disabled(picks.isEmpty)

            Button {
                logRoutine(WorkoutRoutine(name: day.title, exercises: picks.map(\.routineExercise)))
            } label: {
                Label("Open in Log", systemImage: "list.clipboard")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(lavender)
            .disabled(picks.isEmpty)
        }
        .onChange(of: day) { swaps.removeAll() }
        .onChange(of: homeOnly) { swaps.removeAll() }
    }

    private func selected(for target: TrainingDayTarget, options: [WorkoutSetSuggestion]) -> WorkoutSetSuggestion? {
        options.first { $0.id == swaps[target] } ?? options.first
    }

    private func groupCard(_ target: TrainingDayTarget, pick: WorkoutSetSuggestion, options: [WorkoutSetSuggestion]) -> some View {
        Card {
            HStack {
                Text(target.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(lavender)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 6)
                if options.count > 1 {
                    Menu {
                        ForEach(options) { option in
                            Button {
                                swaps[target] = option.id
                            } label: {
                                if option.id == pick.id {
                                    Label(option.exercise.name, systemImage: "checkmark")
                                } else {
                                    Text(option.exercise.name)
                                }
                            }
                        }
                    } label: {
                        Label("Swap", systemImage: "arrow.left.arrow.right")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 4)
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel("Swap \(target.rawValue) exercise")
                }
            }
            Button {
                showExercise(pick.exercise)
            } label: {
                HStack(spacing: 12) {
                    ExerciseArtwork(name: pick.exercise.name, fallback: pick.exercise.category.icon)
                        .frame(width: 57, height: 48)
                        .background(lavender.opacity(0.12), in: .rect(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pick.exercise.name).font(.headline)
                        Text(pick.dose).font(.subheadline.monospacedDigit()).foregroundStyle(muted)
                        Text(pick.exercise.equipmentLabel).font(.caption).foregroundStyle(muted)
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(muted)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

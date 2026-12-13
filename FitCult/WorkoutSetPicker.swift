import SwiftUI

struct WorkoutSetPicker: View {
    enum Selection {
        case exercise(WorkoutSetSuggestion)
        case routine(MuscleArea, [WorkoutSetSuggestion])
    }

    @Environment(\.dismiss) private var dismiss
    @State private var area: MuscleArea
    @State private var homeOnly = false
    let routineAction: String?
    let onSelect: (Selection) -> Void

    init(initialArea: MuscleArea = .chest, routineAction: String? = nil,
         onSelect: @escaping (Selection) -> Void) {
        _area = State(initialValue: initialArea)
        self.routineAction = routineAction
        self.onSelect = onSelect
    }

    var body: some View {
        let suggestions = WorkoutSetSuggestion.exercises(for: area, homeOnly: homeOnly)
        Sheet {
            PageHeading(title: "Suggested sets", detail: "Choose the body part you want to train.")
            Card {
                Picker("Body part", selection: $area) {
                    ForEach(MuscleArea.allCases) { Text($0.rawValue).tag($0) }
                }
                Toggle("No equipment", isOn: $homeOnly).tint(lavender)
            }
            ForEach(suggestions) { suggestion in
                Button {
                    select(.exercise(suggestion))
                } label: {
                    HStack(spacing: 12) {
                        ExerciseArtwork(name: suggestion.exercise.name, fallback: suggestion.exercise.category.icon)
                            .frame(width: 62, height: 49)
                            .background(lavender.opacity(0.12), in: .rect(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(suggestion.exercise.name).font(.headline)
                            Text(suggestion.dose).font(.subheadline.monospacedDigit()).foregroundStyle(lavender)
                            Text(suggestion.exercise.equipmentLabel).font(.caption).foregroundStyle(muted)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(muted)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(panel, in: .rect(cornerRadius: 18))
                    .contentShape(.rect(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            }
            if let routineAction, suggestions.count > 1 {
                Button(routineAction) { select(.routine(area, suggestions)) }
                    .buttonStyle(PrimaryButton())
            }
        }
    }

    private func select(_ selection: Selection) {
        onSelect(selection)
        dismiss()
    }
}

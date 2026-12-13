import SwiftUI

struct ExerciseInputs: View {
    @Binding var draft: ExerciseDraft
    var template = false

    var body: some View {
        ExerciseDropdown(text: $draft.name) { selected in
            if ExerciseSuggestion.key(draft.name) != selected.id { draft.areas = [] }
            draft.name = selected.name
            draft.category = selected.category
        }
        Picker("Category", selection: $draft.category) {
            ForEach(Category.allCases, id: \.self) { Text($0.rawValue) }
        }
        .pickerStyle(.segmented)
        if draft.category == .strength {
            HStack {
                Field(title: "Sets", text: $draft.sets, keyboard: .numberPad, hint: "Optional")
                Field(title: "Reps per set", text: $draft.reps, keyboard: .numberPad, hint: "Optional")
            }
            Picker("Load unit", selection: $draft.unit) {
                ForEach(LoadUnit.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .onChange(of: draft.unit) { old, new in
                if let value = decimal(draft.load) { draft.load = numberText(new.enteredValue(from: old.kilograms(value))) }
            }
            Field(title: "Load per rep (\(draft.unit.rawValue))", text: $draft.load, keyboard: .decimalPad, hint: "Optional")
        }
        Field(title: "Duration (minutes)", text: $draft.minutes, keyboard: .numberPad,
              hint: durationHint)
        Field(title: "Notes", text: $draft.notes, hint: "Optional")
    }

    private var durationHint: String {
        if template { return "Optional default" }
        return draft.category == .strength ? "Optional if you log reps or sets" : "1–1440"
    }
}

private struct ExerciseDropdown: View {
    @Environment(TrainingStore.self) private var training
    @Binding var text: String
    var select: (ExerciseSuggestion) -> Void
    @FocusState private var focused: Bool

    private var suggestions: [ExerciseSuggestion] {
        ExerciseSuggestion.matches(text, workouts: training.data.workouts, routines: training.data.routines)
    }

    var body: some View {
        let matches = focused ? suggestions : []
        VStack(alignment: .leading, spacing: 7) {
            Text("Exercise name").font(.caption.weight(.semibold)).foregroundStyle(muted)
            HStack {
                TextField("Exercise name", text: $text, prompt: Text("e.g. Bench press"))
                    .autocorrectionDisabled()
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit { focused = false }
                if focused && !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").font(.footnote).foregroundStyle(muted)
                            .frame(width: 38, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear exercise name")
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 5)
            .frame(minHeight: 46)
            .background(.white.opacity(0.055), in: .rect(cornerRadius: 12))
            if !matches.isEmpty {
                VStack(spacing: 0) {
                    ForEach(matches) { item in
                        Button {
                            select(item)
                            focused = false
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: item.category.icon).foregroundStyle(lavender)
                                Text(item.name).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "arrow.up.left").font(.caption2).foregroundStyle(muted)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(item.category.rawValue)
                        if item.id != matches.last?.id { Divider().padding(.leading, 12) }
                    }
                }
                .background(.white.opacity(0.055), in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(lavender.opacity(0.22)))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Exercise suggestions")
            }
        }
    }
}

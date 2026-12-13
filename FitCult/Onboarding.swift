import SwiftUI

struct AthleteOnboarding: View {
    @Environment(TrainingStore.self) private var store
    @FocusState private var editing: Bool
    private let steps = Step.allCases
    @State private var step = Step.name
    @State private var name = ""
    @State private var gender: ProfileGender?
    @State private var age = ""
    @State private var height = ""
    @State private var feet = ""
    @State private var inches = ""
    @State private var imperialHeight = false
    @State private var weight = ""
    @State private var weightUnit = LoadUnit.kg
    @State private var bodyBuild: BodyBuild?
    @State private var bodyFat = ""
    @State private var targetFat = ""
    @State private var goal: TrainingGoal?
    @State private var focus: Set<MuscleArea> = []
    @State private var duration = 30
    @State private var frequency = 3

    private enum Step: Int, CaseIterable {
        case name, gender, age, height, weight, build, goal, focus, routine
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                Button {
                    editing = false
                    if let previous = Step(rawValue: step.rawValue - 1) { step = previous }
                } label: {
                    Image(systemName: "chevron.left").font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(panel, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
                .disabled(step == .name)
                .opacity(step == .name ? 0 : 1)
                .accessibilityHidden(step == .name)
                ProgressView(value: Double(step.rawValue + 1), total: Double(steps.count))
                    .accessibilityLabel("Profile setup")
                    .accessibilityValue("Step \(step.rawValue + 1) of \(steps.count)")
                Text("\(step.rawValue + 1) / \(steps.count)")
                    .font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(muted)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 23)
            ScrollView {
                VStack(alignment: .leading, spacing: 21) {
                    if step == .name {
                        BrandMark().fill(lavender.gradient).frame(width: 47, height: 56)
                            .accessibilityHidden(true)
                    }
                    PageHeading(eyebrow: "Your profile", title: title, detail: detail)
                    content
                }
                .padding(.horizontal, 23)
                .padding(.top, 16)
                .padding(.bottom, 12)
                .id(step)
            }
            .scrollDismissesKeyboard(.interactively)
            .defaultScrollAnchor(.top)
            Button(step == .routine ? "Start training" : "Continue", action: next)
                .buttonStyle(PrimaryButton())
                .disabled(!valid)
                .opacity(valid ? 1 : 0.48)
                .padding(.horizontal, 23)
                .padding(.bottom, 9)
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }

    private var title: String {
        switch step {
        case .name: "What should we call you?"
        case .gender: "How do you identify?"
        case .age: "How old are you?"
        case .height: "What’s your height?"
        case .weight: "What’s your current weight?"
        case .build: "What’s your starting build?"
        case .goal: "What are you training for?"
        case .focus: "Where do you want to focus?"
        case .routine: "What fits your routine?"
        }
    }

    private var detail: String? {
        switch step {
        case .name: "You can change your name later."
        case .gender: "Choose what fits you, or skip this detail."
        case .build: "Choose a frame as a visual reference. Enter body fat only if you know your measurement."
        case .focus: "Select the muscle groups you want to train."
        default: nil
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .name:
            Card { Field(title: "Name", text: $name, hint: "Your name").textContentType(.name).focused($editing) }
        case .gender:
            ForEach(ProfileGender.allCases) { option in
                choice(option.rawValue, icon: option == .undisclosed ? "minus.circle" : "person", selected: gender == option) { gender = option }
            }
        case .age:
            bigInput("Age in years", text: $age, unit: "years", keyboard: .numberPad)
        case .height:
            Picker("Height unit", selection: $imperialHeight) {
                Text("cm").tag(false)
                Text("ft / in").tag(true)
            }
            .pickerStyle(.segmented)
            if imperialHeight {
                HStack {
                    bigInput("Feet", text: $feet, unit: "ft", keyboard: .numberPad)
                    bigInput("Inches", text: $inches, unit: "in", keyboard: .decimalPad)
                }
            } else {
                bigInput("Height in centimeters", text: $height, unit: "cm", keyboard: .decimalPad)
            }
            measureTicks
        case .weight:
            Picker("Weight unit", selection: $weightUnit) {
                ForEach(LoadUnit.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .onChange(of: weightUnit) { old, new in
                if let value = decimal(weight) { weight = numberText(new.enteredValue(from: old.kilograms(value))) }
            }
            bigInput("Current weight", text: $weight, unit: weightUnit.rawValue, keyboard: .decimalPad)
            measureTicks
        case .build:
            HStack(spacing: 7) {
                ForEach(BodyBuild.allCases.filter { $0 != .undisclosed }) { option in
                    Button { bodyBuild = option } label: {
                        VStack(spacing: 9) {
                            BodyFigure(primary: bodyBuild == option ? Set(MuscleArea.allCases) : [], build: option)
                                .aspectRatio(0.58, contentMode: .fit)
                                .frame(height: 103)
                            Text(option.rawValue).font(.caption2.weight(.semibold)).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(panel, in: .rect(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(bodyBuild == option ? lavender : .clear))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(bodyBuild == option ? [.isSelected] : [])
                }
            }
            Button(bodyBuild == .undisclosed ? "Frame skipped" : "Skip frame") { bodyBuild = .undisclosed }
                .font(.footnote.weight(.semibold))
            Card {
                Field(title: "Current body fat %", text: $bodyFat, keyboard: .decimalPad, hint: "Optional")
                if (Int(age) ?? 0) >= 18 {
                    Field(title: "Body fat goal %", text: $targetFat, keyboard: .decimalPad, hint: "Optional")
                }
            }
        case .goal:
            ForEach(TrainingGoal.allCases) { option in
                choice(option.rawValue, icon: option.icon, selected: goal == option) { goal = option }
            }
        case .focus:
            MuscleChoices(selected: $focus)
            Button(focus.count == MuscleArea.allCases.count ? "Clear full-body selection" : "Select full body") {
                focus = focus.count == MuscleArea.allCases.count ? [] : Set(MuscleArea.allCases)
            }
            .font(.footnote.weight(.semibold))
            HStack {
                Spacer()
                MuscleMap(primary: focus).frame(maxHeight: 246)
                Spacer()
            }
        case .routine:
            Card {
                Text("Typical workout").font(.headline)
                Picker("Typical workout", selection: $duration) {
                    ForEach([15, 30, 60], id: \.self) { Text("\($0) min").tag($0) }
                }
                .pickerStyle(.segmented)
                Divider()
                Stepper("Weekly goal: \(frequency) \(frequency == 1 ? "day" : "days")", value: $frequency, in: 1...7)
            }
        }
    }

    private func choice(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon).foregroundStyle(lavender).frame(width: 25)
                Text(title).font(.headline)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? lavender : muted)
            }
            .padding(16)
            .background(panel, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? lavender : .white.opacity(0.08)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func bigInput(_ label: String, text: Binding<String>, unit: String, keyboard: UIKeyboardType) -> some View {
        VStack(spacing: 4) {
            TextField(label, text: text, prompt: Text("—"))
                .multilineTextAlignment(.center)
                .font(.system(.largeTitle, weight: .bold).monospacedDigit())
                .keyboardType(keyboard)
            Text(unit).font(.footnote).foregroundStyle(muted)
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(panel, in: .rect(cornerRadius: 19))
    }

    private var measureTicks: some View {
        HStack(spacing: 0) {
            ForEach(0..<31) { index in
                Rectangle().fill(index == 15 ? lavender : .white.opacity(index.isMultiple(of: 5) ? 0.36 : 0.14))
                    .frame(width: index == 15 ? 2 : 1, height: index == 15 ? 34 : index.isMultiple(of: 5) ? 23 : 12)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 35, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var centimeters: Double? {
        guard imperialHeight else { return decimal(height) }
        guard let ft = Int(feet), (2...9).contains(ft),
              let inch = inches.isEmpty ? 0 : decimal(inches), inch >= 0 && inch < 12 else { return nil }
        return (Double(ft) * 12 + inch) * 2.54
    }

    private var kilograms: Double? { decimal(weight).map(weightUnit.kilograms) }

    private func validPercent(_ value: String) -> Bool {
        value.isEmpty || (decimal(value).map { (1...80).contains($0) } ?? false)
    }

    private var valid: Bool {
        switch step {
        case .name: !cleanName.isEmpty && cleanName.count <= 80
        case .gender: gender != nil
        case .age: (13...120).contains(Int(age) ?? 0)
        case .height: (75...260).contains(centimeters ?? 0)
        case .weight: (20...500).contains(kilograms ?? 0)
        case .build: bodyBuild != nil && validPercent(bodyFat) && ((Int(age) ?? 0) < 18 || validPercent(targetFat))
        case .goal: goal != nil
        case .focus: !focus.isEmpty
        case .routine: true
        }
    }

    private func next() {
        guard valid else { return }
        editing = false
        if let next = Step(rawValue: step.rawValue + 1) {
            step = next
            return
        }
        guard let years = Int(age), let cm = centimeters, let kg = kilograms else { return }
        let athlete = Athlete(name: cleanName, age: years, height: cm, weight: kg,
                              bodyFat: decimal(bodyFat), weeklyGoal: frequency, gender: gender,
                              build: bodyBuild ?? .undisclosed, targetBodyFat: years >= 18 ? decimal(targetFat) : nil,
                              trainingGoal: goal, focusAreas: MuscleArea.allCases.filter(focus.contains),
                              preferredMinutes: duration)
        store.save {
            $0.athlete = athlete
            $0.measurements.append(Measurement(date: .now, weight: kg, bodyFat: athlete.bodyFat))
        }
    }
}

import Charts
import SwiftUI

struct ProfileView: View {
    @Environment(TrainingStore.self) private var store
    let athlete: Athlete
    @State private var edit = false
    @State private var metric = Metric.weight

    private enum Metric: String, CaseIterable {
        case weight = "Weight", fat = "Body fat"
        var unit: String { self == .weight ? "kg" : "%" }
    }

    var body: some View {
        Page {
            PageHeading(title: "Profile")
            profileHeader
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 133), spacing: 8)], spacing: 8) {
                measurement("Weight", reading(athlete.weight, unit: "kg"), icon: "scalemass")
                measurement("Height", reading(athlete.height, unit: "cm"), icon: "ruler")
                measurement("Body fat", athlete.bodyFat.map { reading($0, unit: "%") } ?? "Not recorded", icon: "figure.stand")
                measurement("Age", "\(athlete.age) years", icon: "calendar")
            }
            SmartScaleConnection()
            progress
            preferences
            AppleHealthConnection()
        }
        .sheet(isPresented: $edit) { ProfileForm(existing: athlete) }
    }

    private var profileHeader: some View {
        HStack(spacing: 14) {
            Text(athlete.name.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first)
                .map(String.init).joined().uppercased())
                .font(.title2.weight(.semibold))
                .foregroundStyle(lavender)
                .frame(width: 58, height: 58)
                .background(lavender.opacity(0.16), in: Circle())
                .overlay(Circle().strokeBorder(lavender.opacity(0.34)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(athlete.name).font(.title2.weight(.bold)).accessibilityAddTraits(.isHeader)
                if let goal = athlete.trainingGoal {
                    Label(goal.rawValue, systemImage: goal.icon).font(.subheadline).foregroundStyle(muted)
                }
            }
            Spacer(minLength: 7)
            Button {
                edit = true
            } label: {
                Image(systemName: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit profile")
        }
        .padding(16)
        .background(LinearGradient(colors: [lavender.opacity(0.22), panel], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: .rect(cornerRadius: 23))
        .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(lavender.opacity(0.22)))
    }

    private func measurement(_ label: String, _ value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: icon).font(.caption.weight(.semibold)).foregroundStyle(lavender)
            Text(value).font(.headline.monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(panel, in: .rect(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(.white.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }

    private var progress: some View {
        let readings: [(sample: Measurement, value: Double)] = store.data.measurements
            .sorted { $0.date < $1.date }.compactMap { sample in
                let value = metric == .weight ? sample.weight : sample.bodyFat
                return value.map { (sample, $0) }
            }
        return Card {
            Text("Measurement trends").font(.headline).accessibilityAddTraits(.isHeader)
            Picker("Measurement chart", selection: $metric) {
                ForEach(Metric.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            if let last = readings.last {
                Text(reading(last.value, unit: metric.unit))
                    .font(.title2.bold().monospacedDigit()).foregroundStyle(lavender)
                    .accessibilityLabel("Latest logged \(metric.rawValue), \(reading(last.value, unit: metric.unit))")
                Chart {
                    ForEach(readings, id: \.sample.id) { reading in
                        LineMark(x: .value("Date", reading.sample.date), y: .value(metric.rawValue, reading.value))
                            .foregroundStyle(lavender)
                        PointMark(x: .value("Date", reading.sample.date), y: .value(metric.rawValue, reading.value))
                            .foregroundStyle(lavender)
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
                .frame(height: 130)
                if readings.count == 1 {
                    Text("Add another measurement to see your trend.").font(.footnote).foregroundStyle(muted)
                }
            } else {
                Text(metric == .weight ? "Add a weight measurement to see your trend." : "Add a body fat measurement to see your trend.")
                    .font(.footnote).foregroundStyle(muted)
            }
        }
    }

    private var preferences: some View {
        Card {
            Label("Training preferences", systemImage: "scope").font(.headline).accessibilityAddTraits(.isHeader)
            LabeledContent("Weekly goal", value: athlete.weeklyGoal == 1 ? "1 day" : "\(athlete.weeklyGoal) days")
            if let duration = athlete.preferredMinutes { LabeledContent("Typical workout", value: "\(duration) min") }
            if let target = athlete.targetBodyFat { LabeledContent("Body fat goal", value: reading(target, unit: "%")) }
            if let build = athlete.build, build != .undisclosed { LabeledContent("Frame", value: build.rawValue) }
            if let gender = athlete.gender, gender != .undisclosed { LabeledContent("Gender", value: gender.rawValue) }
            if let areas = athlete.focusAreas, !areas.isEmpty {
                Text(areas.map(\.rawValue).formatted(.list(type: .and)))
                    .font(.footnote.weight(.medium)).foregroundStyle(lavender)
                    .accessibilityLabel("Focus areas, \(areas.map(\.rawValue).joined(separator: ", "))")
            }
        }
    }

    private func reading(_ value: Double, unit: String) -> String {
        value.formatted(.number.precision(.fractionLength(0...1))) + (unit == "%" ? "%" : " " + unit)
    }
}

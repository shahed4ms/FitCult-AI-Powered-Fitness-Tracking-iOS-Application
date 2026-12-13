import SwiftUI

struct WorkoutActivityDashboard: View {
    private enum Period: String, CaseIterable {
        case weekly = "Weekly", monthly = "Monthly"
    }

    private enum Series: String, CaseIterable {
        case all = "All workouts", strength = "Strength", cardio = "Cardio", mobility = "Mobility"

        var category: Category? {
            switch self {
            case .all: nil
            case .strength: .strength
            case .cardio: .cardio
            case .mobility: .mobility
            }
        }

        var color: Color {
            switch self {
            case .all: lavender
            case .strength: Color(red: 0.70, green: 0.61, blue: 1)
            case .cardio: Color(red: 0.96, green: 0.66, blue: 0.85)
            case .mobility: Color(red: 0.57, green: 0.86, blue: 0.80)
            }
        }
    }

    @Environment(TrainingStore.self) private var store
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let days: [DayActivity]
    let now: Date
    let selected: Date
    let goal: Int
    let onSelect: (Date) -> Void
    @State private var period = Period.weekly
    @State private var series: Series? = .all
    @State private var displayedMonth: Date?

    var body: some View {
        let interval = activityInterval()
        let workouts = store.data.workouts.filter { $0.date >= interval.start && $0.date < interval.end }
        let activeSeries = series ?? .all
        let total = workouts.reduce(0) { $0 + $1.minutes }
        let visible = matching(workouts, series: activeSeries)
        let minutes = visible.reduce(0) { $0 + $1.minutes }
        let fill = total > 0
            ? Double(minutes) / Double(total)
            : workouts.isEmpty ? 0 : Double(visible.count) / Double(workouts.count)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Activity").font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
                Spacer()
                Picker("Activity period", selection: $period) {
                    ForEach(Period.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 190)
            }

            Card {
                ActivityDotRing(fill: fill, color: activeSeries.color)
                    .frame(width: 178, height: 178)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: fill)
                    .overlay {
                        VStack(spacing: 4) {
                            Text("\(minutes) min")
                                .font(.system(.title2, design: .rounded, weight: .bold).monospacedDigit())
                                .contentTransition(reduceMotion ? .identity : .numericText())
                            Text(activeSeries.rawValue).font(.caption).foregroundStyle(muted)
                        }
                        .accessibilityElement(children: .combine)
                        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: minutes)
                    }
                    .frame(maxWidth: .infinity)

                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Series.allCases, id: \.self) { option in
                            let subset = matching(workouts, series: option)
                            let optionMinutes = subset.reduce(0) { $0 + $1.minutes }
                            Button {
                                withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) { series = option }
                            } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    Label(option.rawValue, systemImage: option.category?.icon ?? "chart.line.uptrend.xyaxis")
                                        .font(.caption.weight(.semibold)).lineLimit(1)
                                    Text("\(optionMinutes) min").font(.headline.monospacedDigit())
                                    Text("\(subset.count) logged").font(.caption2).foregroundStyle(muted)
                                }
                                .frame(minWidth: 115, alignment: .leading)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(11)
                                .background(
                                    LinearGradient(colors: [panel, option.color.opacity(series == option ? 0.34 : 0.12)],
                                                   startPoint: .top, endPoint: .bottom),
                                    in: .rect(cornerRadius: 14)
                                )
                                .overlay(RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(option.color.opacity(series == option ? 0.64 : 0.15)))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activeSeries == option ? [.isSelected] : [])
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.trailing, 95, for: .scrollContent)
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
                .scrollPosition(id: $series, anchor: .leading)
            }

            switch period {
            case .weekly:
                WeeklyActivityCard(days: days, selected: selected, goal: goal, onSelect: onSelect)
            case .monthly:
                MonthlyActivityCard(now: now, selected: selected, onSelect: onSelect, displayedMonth: $displayedMonth)
            }
        }
        .onChange(of: calendar.startOfDay(for: selected)) { displayedMonth = nil }
    }

    private func matching(_ workouts: [Workout], series: Series) -> [Workout] {
        guard let category = series.category else { return workouts }
        return workouts.filter { $0.category == category }
    }

    private func activityInterval() -> DateInterval {
        switch period {
        case .weekly:
            let end = calendar.startOfDay(for: now)
            return DateInterval(start: days.first?.date ?? end, end: calendar.date(byAdding: .day, value: 1, to: end) ?? now)
        case .monthly:
            let month = displayedMonth ?? selected
            let currentMonth = calendar.dateInterval(of: .month, for: now)
            if month >= (currentMonth?.end ?? now), let currentMonth { return currentMonth }
            return calendar.dateInterval(of: .month, for: month) ?? DateInterval(start: now, duration: 0)
        }
    }
}

private struct ActivityDotRing: View, Animatable {
    var fill: Double
    let color: Color

    var animatableData: Double {
        get { fill }
        set { fill = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outer = min(size.width, size.height) / 2 - 5
            var glow = Path()
            var bright = Path()
            var dim = Path()
            for ring in 0..<4 {
                let radius = outer - 6 * Double(ring)
                let count = 57 - ring * 4
                for index in 0..<count {
                    let progress = (Double(index) + Double(ring % 2) * 0.45) / Double(count)
                    let angle = progress * 2 * Double.pi - Double.pi / 2
                    let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    let lit = progress < fill
                    let diameter = lit ? 3.1 : 1.75
                    let dot = CGRect(x: point.x - diameter / 2, y: point.y - diameter / 2,
                                     width: diameter, height: diameter)
                    if lit {
                        bright.addEllipse(in: dot)
                        glow.addEllipse(in: dot.insetBy(dx: -1, dy: -1))
                    } else {
                        dim.addEllipse(in: dot)
                    }
                }
            }
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 3.5))
                layer.fill(glow, with: .color(color.opacity(0.65)))
            }
            context.fill(dim, with: .color(lavender.opacity(0.31)))
            context.fill(bright, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}

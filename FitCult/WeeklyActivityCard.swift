import SwiftUI

struct WeeklyActivityCard: View {
    @Environment(\.calendar) private var calendar
    let days: [DayActivity]
    let selected: Date
    let goal: Int
    let onSelect: (Date) -> Void

    var body: some View {
        let active = days.filter { $0.workoutCount > 0 }.count
        let minutes = days.reduce(0) { $0 + $1.minutes }
        VStack(alignment: .leading, spacing: 10) {
            Text("Weekly activity").font(.headline).accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    metric("Training time", value: minutes, unit: "min", icon: "clock")
                    metric("Active days", value: active, unit: "of \(goal) goal", icon: "scope")
                }
                VStack(spacing: 8) {
                    metric("Training time", value: minutes, unit: "min", icon: "clock")
                    metric("Active days", value: active, unit: "of \(goal) goal", icon: "scope")
                }
            }

            Card {
                HStack {
                    Text("Daily minutes").font(.subheadline.weight(.semibold))
                    Spacer()
                    if let first = days.first, let last = days.last {
                        Text("\(first.date.formatted(.dateTime.month(.abbreviated).day()))–\(last.date.formatted(.dateTime.month(.abbreviated).day()))")
                            .font(.caption).foregroundStyle(muted)
                    }
                }
                columns
            }
        }
    }

    private func metric(_ title: String, value: Int, unit: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                .fixedSize(horizontal: true, vertical: false)
            HStack(alignment: .bottom, spacing: 6) {
                DotDigits(value: String(value)).frame(width: max(26, CGFloat(String(value).count) * 16), height: 28)
                Text(unit).font(.caption.weight(.medium)).foregroundStyle(muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(LinearGradient(colors: [lavender.opacity(0.145), panel], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: .rect(cornerRadius: 19))
        .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.09)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(value) \(unit)")
    }

    private var columns: some View {
        let maxMinutes = max(days.map(\.minutes).max() ?? 0, 1)
        return HStack(spacing: 5) {
            ForEach(days) { day in
                let marked = calendar.isDate(day.date, inSameDayAs: selected)
                let segments = day.minutes > 0 ? Int(ceil(Double(day.minutes) / Double(maxMinutes) * 10)) : 0
                Button {
                    onSelect(day.date)
                } label: {
                    VStack(spacing: 6) {
                        VStack(spacing: 3) {
                            ForEach((0..<10).reversed(), id: \.self) { index in
                                Capsule().fill(index < segments ? (marked ? .white : lavender) : lavender.opacity(0.12))
                                    .frame(height: 3)
                            }
                        }
                        Text(day.date.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2.weight(marked ? .bold : .regular))
                            .foregroundStyle(marked ? .white : muted)
                    }
                    .padding(4)
                    .frame(maxWidth: .infinity)
                    .background(marked ? lavender.opacity(0.12) : .clear, in: .rect(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).month().day()))
                .accessibilityValue("\(day.minutes) minutes, \(day.workoutCount) workouts")
                .accessibilityAddTraits(marked ? [.isSelected] : [])
            }
        }
    }
}

private struct DotDigits: View {
    let value: String

    private static let patterns = [
        "111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
        "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"
    ].map(Array.init)

    var body: some View {
        Canvas { context, size in
            let digits = value.compactMap(\.wholeNumberValue)
            let stride = min(size.height / 5, size.width / CGFloat(max(1, digits.count * 4 - 1)))
            let diameter = stride * 0.73
            let dy = (size.height - stride * 5) / 2
            for (i, digit) in digits.enumerated() {
                for (index, on) in Self.patterns[digit].enumerated() where on == "1" {
                    let x = CGFloat(i * 4 + index % 3) * stride
                    let y = dy + CGFloat(index / 3) * stride
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)), with: .color(lavender))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

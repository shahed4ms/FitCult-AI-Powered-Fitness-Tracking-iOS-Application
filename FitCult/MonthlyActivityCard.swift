import SwiftUI

struct MonthlyActivityCard: View {
    @Environment(TrainingStore.self) private var store
    @Environment(\.calendar) private var calendar
    let now: Date
    let selected: Date
    var onSelect: (Date) -> Void
    @Binding var displayedMonth: Date?



    var body: some View {
        let candidate = displayedMonth ?? selected
        let month = min(candidate, now)
        let activity = MonthlyActivity(month: month, workouts: store.data.workouts, calendar: calendar)
        let currentMonth = calendar.isDate(month, equalTo: now, toGranularity: .month)
        Card {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Monthly activity").font(.headline).accessibilityAddTraits(.isHeader)
                    Text(month.formatted(.dateTime.month(.wide).year()))
                        .font(.subheadline).foregroundStyle(muted)
                }
                Spacer(minLength: 8)
                monthButton("chevron.left", label: "Previous month") { changeMonth(from: month, by: -1) }
                monthButton("chevron.right", label: "Next month") { changeMonth(from: month, by: 1) }
                    .disabled(currentMonth)
                    .opacity(currentMonth ? 0.34 : 1)
            }
            let slots = Array(repeating: nil as MonthlyActivity.Day?, count: activity.leadingSpaces)
                + activity.days.map(Optional.some)
            let weeks = (slots.count + 6) / 7
            VStack(spacing: 5) {
                ForEach(0..<7, id: \.self) { row in
                    HStack(spacing: 5) {
                        Text(activity.weekdays[row])
                            .font(.caption2.weight(.semibold)).foregroundStyle(muted)
                            .frame(width: 17)
                            .accessibilityHidden(true)
                        ForEach(0..<weeks, id: \.self) { week in
                            let slot = week * 7 + row
                            if slot < slots.count, let day = slots[slot] {
                                dayTile(day)
                            } else {
                                Color.clear.frame(maxWidth: .infinity, minHeight: 29)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
            }
            HStack {
                Text("\(activity.activeDays) active days")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(muted)
                Spacer()
                HStack(spacing: 4) {
                    Text("Less")
                    ForEach(0...4, id: \.self) { intensity in
                        RoundedRectangle(cornerRadius: 3).fill(tileColor(intensity)).frame(width: 11, height: 11)
                    }
                    Text("More")
                }
                .font(.caption2).foregroundStyle(muted)
                .accessibilityLabel("Darker to brighter squares indicate more logged exercises")
            }
        }
    }

    private func dayTile(_ day: MonthlyActivity.Day) -> some View {
        let marked = calendar.isDate(day.date, inSameDayAs: selected)
        let future = calendar.compare(day.date, to: now, toGranularity: .day) == .orderedDescending
        return Button {
            onSelect(day.date)
        } label: {
            RoundedRectangle(cornerRadius: 7)
                .fill(future ? Color(white: 0.09) : tileColor(day.intensity))
                .frame(maxWidth: .infinity, minHeight: 29)
                .overlay {
                    Text(day.number.formatted())
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(future ? Color(white: 0.43) : day.intensity >= 2 ? .black : .white)
                        .allowsHitTesting(false)
                }
                .overlay {
                    if marked { RoundedRectangle(cornerRadius: 7).strokeBorder(.white, lineWidth: 1.5) }
                }
        }
        .buttonStyle(.plain)
        .disabled(future)
        .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
        .accessibilityValue("\(day.count) \(day.count == 1 ? "exercise" : "exercises") logged")
        .accessibilityAddTraits(marked ? [.isSelected] : [])
    }

    private func tileColor(_ intensity: Int) -> Color {
        switch intensity {
        case 1: Color(red: 0.28, green: 0.22, blue: 0.50)
        case 2: Color(red: 0.52, green: 0.45, blue: 0.82)
        case 3: Color(red: 0.60, green: 0.48, blue: 0.93)
        case 4: lavender
        default: Color(white: 0.15)
        }
    }

    private func monthButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.footnote.weight(.semibold)).foregroundStyle(lavender)
                .frame(width: 44, height: 44).background(.white.opacity(0.06), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func changeMonth(from date: Date, by offset: Int) {
        guard let start = calendar.dateInterval(of: .month, for: date)?.start,
              let next = calendar.date(byAdding: .month, value: offset, to: start),
              let thisMonth = calendar.dateInterval(of: .month, for: now)?.start,
              next <= thisMonth
        else { return }
        displayedMonth = next
    }
}

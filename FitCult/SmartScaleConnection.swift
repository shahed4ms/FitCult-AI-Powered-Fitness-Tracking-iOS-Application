import Charts
import SwiftUI

struct SmartScaleConnection: View {
    @Environment(AppleHealthStore.self) private var health
    @State private var showingScale = false

    var body: some View {
        Card {
            Label("Smart scale", systemImage: "scalemass").font(.headline).accessibilityAddTraits(.isHeader)
            Text("View body measurements shared with Apple Health by Healthify or another scale app.")
                .font(.subheadline).foregroundStyle(muted)
            Button {
                showingScale = true
            } label: {
                Label(health.isScaleEnabled ? "Scale readings" : "Connect a scale", systemImage: "arrow.right")
            }
            .buttonStyle(PrimaryButton())
        }
        .sheet(isPresented: $showingScale) { SmartScaleView() }
    }
}

private struct SmartScaleView: View {
    @Environment(AppleHealthStore.self) private var health
    @Environment(\.scenePhase) private var phase
    @State private var snapshot: SmartScaleSnapshot?
    @State private var sourceID = ""
    @State private var metric = SmartScaleMetric.weight
    @State private var refreshing = false
    @State private var refresh = 0
    @State private var error: String?

    private struct ReadRequest: Equatable {
        let enabled: Bool
        let phase: ScenePhase
        let refresh: Int
    }

    var body: some View {
        Sheet {
            PageHeading(title: "Smart scale")
            if !health.isAvailable {
                Card {
                    Text("Apple Health isn’t available on this device.").font(.subheadline).foregroundStyle(muted)
                }
            } else if health.isScaleEnabled {
                if let snapshot, !snapshot.sources.isEmpty {
                    results(snapshot)
                } else if !refreshing {
                    Card {
                        Text("No scale readings available").font(.headline)
                        Text("Check that a fresh weigh-in appears in Apple Health and that Fit Cult can read it.")
                            .font(.subheadline).foregroundStyle(muted)
                    }
                }
                if let snapshot, !snapshot.unavailable.isEmpty {
                    Text("Some measurements couldn’t be read. Unlock your iPhone and try refreshing.")
                        .font(.footnote).foregroundStyle(muted)
                }
                Button {
                    refresh += 1
                } label: {
                    Label("Refresh readings", systemImage: "arrow.clockwise")
                        .frame(minHeight: 44)
                }
                .font(.subheadline.weight(.semibold))
                .disabled(refreshing)
                if refreshing { ProgressView("Reading Apple Health…").font(.footnote) }
                Button("Stop reading scale data") {
                    health.pauseScale()
                    snapshot = nil
                    sourceID = ""
                }
                .font(.footnote.weight(.medium))
                .frame(minHeight: 44)
            } else {
                Button {
                    Task {
                        error = nil
                        do { try await health.enableScale() }
                        catch { self.error = "Couldn’t open Apple Health permissions. Try again on an unlocked iPhone." }
                    }
                } label: {
                    if health.isRequesting { ProgressView().tint(.black) }
                    else { Text("Enable Apple Health readings") }
                }
                .buttonStyle(PrimaryButton())
                .disabled(health.isRequesting)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(muted) }
            connectionHelp
        }
        .task(id: ReadRequest(enabled: health.isScaleEnabled, phase: phase, refresh: refresh)) {
            guard phase == .active, health.isScaleEnabled else { return }
            refreshing = true
            let updated = await health.scaleReadings()
            guard !Task.isCancelled, health.isScaleEnabled else { return }
            snapshot = updated
            let sources = updated?.sources ?? []
            if !sources.contains(where: { $0.id == sourceID }) {
                sourceID = sources.first?.id ?? ""
            }
            refreshing = false
        }
    }

    private var connectionHelp: some View {
        Card {
            Text("Connect Healthify").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Pair the Bluetooth scale in Healthify and take a reading. If Healthify offers Apple Health write access for measurements, enable it. Then refresh here.")
                .font(.subheadline).foregroundStyle(muted)
            Text("In Apple Health, look up Weight or Body Fat Percentage and check Data Sources & Access for Healthify. You can change Fit Cult’s permissions from your Health profile under Apps and Services.")
                .font(.footnote).foregroundStyle(muted)
            Text("Fit Cult can show weight, body fat, lean body mass, and BMI when shared. Skeletal muscle percentage and body protein percentage may still be available in Healthify.")
                .font(.footnote).foregroundStyle(muted)
        }
    }

    private func results(_ snapshot: SmartScaleSnapshot) -> some View {
        let sources = snapshot.sources
        let readings = snapshot.readings(for: metric, sourceID: sourceID)
        return Card {
            if sources.count > 1 {
                Picker("Source", selection: $sourceID) {
                    ForEach(sources) { Text($0.name).tag($0.id) }
                }
            } else if let source = sources.first {
                LabeledContent("Source", value: source.name).font(.subheadline)
            }

            ForEach(SmartScaleMetric.allCases) { type in
                if let latest = snapshot.readings(for: type, sourceID: sourceID).last {
                    LabeledContent {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(type.display(latest.value)).font(.subheadline.weight(.semibold).monospacedDigit())
                            Text(latest.date, format: .dateTime.month(.abbreviated).day().year())
                                .font(.caption2).foregroundStyle(muted)
                        }
                    } label: {
                        Text(type.rawValue).font(.subheadline)
                    }
                }
            }
            Divider()
            Picker("Chart measurement", selection: $metric) {
                ForEach(SmartScaleMetric.allCases) { Text($0.rawValue).tag($0) }
            }
            if readings.isEmpty {
                Text("This source has no \(metric.rawValue.lowercased()) readings available.")
                    .font(.footnote).foregroundStyle(muted)
            } else {
                Chart(readings) { reading in
                    LineMark(x: .value("Date", reading.date), y: .value(metric.rawValue, reading.value))
                        .foregroundStyle(lavender)
                    PointMark(x: .value("Date", reading.date), y: .value(metric.rawValue, reading.value))
                        .foregroundStyle(lavender)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
                .frame(height: 145)
            }
        }
    }
}

import SwiftUI
import WidgetKit

// MARK: - Small Widget: Deductible Donut Chart

struct DeductibleDonutWidget: Widget {
    let kind: String = "DeductibleDonutWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HealthPlanTimelineProvider()) { entry in
            DeductibleDonutView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Deductible Tracker")
        .description("Shows your individual deductible usage at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

struct DeductibleDonutView: View {
    let entry: HealthPlanTimelineEntry

    var body: some View {
        let data = entry.data
        let pct = data.individualDeductiblePct

        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.blue.opacity(0.2), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: pct)
                    .stroke(
                        pct < 0.5 ? Color.green : pct < 0.8 ? Color.orange : Color.red,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: pct)

                VStack(spacing: 2) {
                    Text("\(Int(pct * 100))%")
                        .font(.title3)
                        .fontWeight(.bold)
                    Text("used")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 80, height: 80)

            Text("Deductible")
                .font(.caption)
                .fontWeight(.semibold)

            Text(currency(data.individualDeductibleUsed) + " / " + currency(data.individualDeductibleLimit))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
    }

    private func currency(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "en_US")
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "$0"
    }
}

// MARK: - Medium Widget: Top Services with Copays

struct TopServicesWidget: Widget {
    let kind: String = "TopServicesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HealthPlanTimelineProvider()) { entry in
            TopServicesView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Top Services")
        .description("Quick view of your most common services and copays.")
        .supportedFamilies([.systemMedium])
    }
}

struct TopServicesView: View {
    let entry: HealthPlanTimelineEntry

    var body: some View {
        let data = entry.data

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "heart.text.clipboard")
                    .foregroundStyle(.blue)
                Text(data.planName)
                    .font(.caption)
                    .fontWeight(.bold)
                Spacer()
                Text("\(data.daysRemaining)d left")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Divider()

            ForEach(Array(data.topServices.prefix(3).enumerated()), id: \.offset) { _, service in
                HStack(spacing: 8) {
                    Image(systemName: service.icon)
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .frame(width: 20)

                    Text(service.name)
                        .font(.caption)
                        .lineLimit(1)

                    Spacer()

                    Text(service.copay)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(4)
    }
}

// MARK: - Large Widget: Full Financial Summary

struct FinancialSummaryWidget: Widget {
    let kind: String = "FinancialSummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HealthPlanTimelineProvider()) { entry in
            FinancialSummaryWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Financial Summary")
        .description("Complete overview of deductibles and out-of-pocket maximums.")
        .supportedFamilies([.systemLarge])
    }
}

struct FinancialSummaryWidgetView: View {
    let entry: HealthPlanTimelineEntry

    var body: some View {
        let data = entry.data

        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                Image(systemName: "heart.text.clipboard")
                    .foregroundStyle(.blue)
                VStack(alignment: .leading) {
                    Text(data.planName)
                        .font(.subheadline)
                        .fontWeight(.bold)
                    Text(data.memberName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("\(data.daysRemaining)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.blue)
                    Text("days left")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Text("Deductibles")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            gaugeRow(
                label: "Individual",
                used: data.individualDeductibleUsed,
                limit: data.individualDeductibleLimit,
                pct: data.individualDeductiblePct,
                color: .blue
            )

            gaugeRow(
                label: "Family",
                used: data.familyDeductibleUsed,
                limit: data.familyDeductibleLimit,
                pct: data.familyDeductiblePct,
                color: .purple
            )

            Divider()

            Text("Out-of-Pocket Max")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            gaugeRow(
                label: "Individual",
                used: data.individualOOPUsed,
                limit: data.individualOOPLimit,
                pct: data.individualOOPPct,
                color: .orange
            )

            gaugeRow(
                label: "Family",
                used: data.familyOOPUsed,
                limit: data.familyOOPLimit,
                pct: data.familyOOPPct,
                color: .red
            )
        }
        .padding(4)
    }

    @ViewBuilder
    private func gaugeRow(label: String, used: Double, limit: Double, pct: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                Spacer()
                Text("\(currency(used)) / \(currency(limit))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(0.15))

                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: max(0, geo.size.width * pct))
                }
            }
            .frame(height: 8)
        }
    }

    private func currency(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "en_US")
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "$0"
    }
}

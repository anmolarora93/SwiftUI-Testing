import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - Live Activity Widget (Lock Screen + Dynamic Island)

struct HealthPlanLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HealthPlanActivityAttributes.self) { context in
            // Lock Screen / Banner UI
            lockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Dynamic Island
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Individual", systemImage: "person")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.formattedIndividualUsed)
                            .font(.headline)
                            .fontWeight(.bold)
                        Text("of \(context.state.formattedIndividualLimit)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 4) {
                        Label("Family", systemImage: "person.3")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.formattedFamilyUsed)
                            .font(.headline)
                            .fontWeight(.bold)
                        Text("of \(context.state.formattedFamilyLimit)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.planName)
                        .font(.caption)
                        .fontWeight(.semibold)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        ProgressView(value: context.state.individualPercentage)
                            .tint(.blue)
                        Spacer(minLength: 12)
                        ProgressView(value: context.state.familyPercentage)
                            .tint(.purple)
                    }
                    .padding(.horizontal)

                    Text("\(context.state.daysRemainingInCoverage) days remaining in coverage")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: "heart.text.clipboard")
                    .foregroundStyle(.blue)
            } compactTrailing: {
                Text("\(context.state.daysRemainingInCoverage)d")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.blue)
            } minimal: {
                Image(systemName: "heart.text.clipboard")
                    .foregroundStyle(.blue)
            }
        }
    }

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<HealthPlanActivityAttributes>) -> some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "heart.text.clipboard")
                    .foregroundStyle(.blue)
                Text(context.attributes.planName)
                    .font(.headline)
                Spacer()
                Text("\(context.state.daysRemainingInCoverage) days left")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.blue.opacity(0.15))
                    .clipShape(Capsule())
            }

            HStack(spacing: 16) {
                deductibleColumn(
                    title: "Individual",
                    used: context.state.formattedIndividualUsed,
                    limit: context.state.formattedIndividualLimit,
                    percentage: context.state.individualPercentage,
                    color: .blue
                )

                Divider()
                    .frame(height: 50)

                deductibleColumn(
                    title: "Family",
                    used: context.state.formattedFamilyUsed,
                    limit: context.state.formattedFamilyLimit,
                    percentage: context.state.familyPercentage,
                    color: .purple
                )
            }
        }
        .padding()
        .activityBackgroundTint(.black.opacity(0.7))
    }

    @ViewBuilder
    private func deductibleColumn(title: String, used: String, limit: String, percentage: Double, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(used)
                .font(.subheadline)
                .fontWeight(.bold)
            ProgressView(value: percentage)
                .tint(color)
                .frame(maxWidth: .infinity)
            Text("of \(limit)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

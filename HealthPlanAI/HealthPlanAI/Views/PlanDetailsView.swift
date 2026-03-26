import SwiftUI

struct PlanDetailsView: View {
    @ObservedObject var viewModel: HealthPlanViewModel

    var body: some View {
        ScrollView {
            if viewModel.isLoading {
                ProgressView("Loading plan details...")
                    .frame(maxWidth: .infinity, minHeight: 300)
            } else if let plan = viewModel.healthPlan,
                      let member = viewModel.memberProfile,
                      let financial = viewModel.financialSummary {
                VStack(spacing: 20) {
                    memberCard(member: member)
                    planInformationCard(plan: plan)
                    financialBreakdownCard(financial: financial)
                    coverageFeaturesCard(plan: plan)
                    aiInsightsCard
                }
                .padding()
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Plan Details")
    }

    // MARK: - Member Card

    @ViewBuilder
    private func memberCard(member: MemberProfile) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)

            Text(member.fullName)
                .font(.title2)
                .fontWeight(.bold)

            HStack(spacing: 20) {
                infoChip(icon: "person.text.rectangle", text: member.memberId)
                infoChip(icon: "calendar", text: member.dateOfBirth)
            }

            Text(member.relationship.capitalized)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .foregroundStyle(.blue)
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func infoChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Plan Information

    @ViewBuilder
    private func planInformationCard(plan: HealthPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Plan Information", systemImage: "doc.text")
                .font(.headline)
                .foregroundStyle(.blue)

            Divider()

            infoRow(label: "Plan ID", value: plan.planId)
            infoRow(label: "Plan Name", value: plan.planLabel)
            infoRow(label: "Plan Type", value: plan.planType)
            infoRow(label: "Status", value: plan.enrollmentStatus.capitalized, highlight: plan.isActive)
            infoRow(label: "Group Number", value: plan.groupNumber)
            infoRow(label: "Group Name", value: plan.groupName)
            infoRow(label: "Network Tier", value: plan.networkTier.capitalized)
            infoRow(label: "Enrollment Type", value: plan.enrollmentType.capitalized)
            infoRow(label: "Self-Funded", value: plan.isSelfFundedPlan ? "Yes" : "No")

            Divider()

            Label("Coverage Period", systemImage: "calendar.badge.clock")
                .font(.subheadline)
                .fontWeight(.medium)

            infoRow(label: "Effective From", value: plan.formattedEffectiveFrom)
            infoRow(label: "Effective Through", value: plan.formattedEffectiveThrough)
            infoRow(label: "Renewal Date", value: plan.formattedRenewalDate)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func infoRow(label: String, value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            if highlight {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.green)
                    .clipShape(Capsule())
            } else {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
        }
    }

    // MARK: - Financial Breakdown

    @ViewBuilder
    private func financialBreakdownCard(financial: FinancialSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Financial Breakdown", systemImage: "chart.bar")
                .font(.headline)
                .foregroundStyle(.blue)

            Divider()

            financialGauge(title: "Individual Deductible", bucket: financial.individualDeductible, color: .blue)
            financialGauge(title: "Family Deductible", bucket: financial.familyDeductible, color: .purple)
            financialGauge(title: "Individual OOP Max", bucket: financial.individualOutOfPocketMax, color: .orange)
            financialGauge(title: "Family OOP Max", bucket: financial.familyOutOfPocketMax, color: .red)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func financialGauge(title: String, bucket: FinancialBucket, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text("\(Int(bucket.usagePercentage * 100))% used")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Gauge(value: bucket.usagePercentage) {
                EmptyView()
            }
            .gaugeStyle(.linearCapacity)
            .tint(color)

            HStack {
                VStack(alignment: .leading) {
                    Text("Used")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(bucket.formattedAmountUsed)
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                Spacer()
                VStack(alignment: .center) {
                    Text("Limit")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(bucket.formattedAnnualLimit)
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Remaining")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(bucket.formattedAmountRemaining)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(color)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Coverage Features

    @ViewBuilder
    private func coverageFeaturesCard(plan: HealthPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Coverage Features", systemImage: "checklist")
                .font(.headline)
                .foregroundStyle(.blue)

            Divider()

            featureRow(icon: "cross.case.fill", label: "Medical Coverage", included: true)
            featureRow(icon: "mouth.fill", label: "Dental Coverage", included: plan.includesDental)
            featureRow(icon: "eye.fill", label: "Vision Coverage", included: plan.includesVision)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func featureRow(icon: String, label: String, included: Bool) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(included ? .blue : .gray)
                .frame(width: 24)
            Text(label)
                .font(.subheadline)
            Spacer()
            Image(systemName: included ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(included ? .green : .gray)
        }
    }

    // MARK: - AI Insights

    private var aiInsightsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("AI Plan Insights", systemImage: "apple.intelligence")
                .font(.headline)
                .foregroundStyle(.purple)

            Divider()

            Text(viewModel.planSummaryText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding()
                .background(Color.purple.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            Text("💡 You can ask Siri about your plan details, copays, and coverage dates using the shortcuts configured in this app.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

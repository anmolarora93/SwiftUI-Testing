import ActivityKit
import Foundation

// MARK: - Live Activity Attributes

/// Defines the Live Activity for showing deductible & coverage tracking on the Lock Screen and Dynamic Island.
struct HealthPlanActivityAttributes: ActivityAttributes {
    /// Static data that doesn't change during the activity's lifetime.
    struct ContentState: Codable, Hashable {
        var individualDeductibleUsed: Double
        var individualDeductibleLimit: Double
        var familyDeductibleUsed: Double
        var familyDeductibleLimit: Double
        var daysRemainingInCoverage: Int
        var lastUpdated: Date

        var individualPercentage: Double {
            guard individualDeductibleLimit > 0 else { return 0 }
            return individualDeductibleUsed / individualDeductibleLimit
        }

        var familyPercentage: Double {
            guard familyDeductibleLimit > 0 else { return 0 }
            return familyDeductibleUsed / familyDeductibleLimit
        }

        var formattedIndividualUsed: String {
            Self.fmt.string(from: NSNumber(value: individualDeductibleUsed)) ?? "$0"
        }

        var formattedIndividualLimit: String {
            Self.fmt.string(from: NSNumber(value: individualDeductibleLimit)) ?? "$0"
        }

        var formattedFamilyUsed: String {
            Self.fmt.string(from: NSNumber(value: familyDeductibleUsed)) ?? "$0"
        }

        var formattedFamilyLimit: String {
            Self.fmt.string(from: NSNumber(value: familyDeductibleLimit)) ?? "$0"
        }

        private static let fmt: NumberFormatter = {
            let f = NumberFormatter()
            f.numberStyle = .currency
            f.locale = Locale(identifier: "en_US")
            f.maximumFractionDigits = 0
            return f
        }()
    }

    // Fixed attributes
    var planName: String
    var memberName: String
}

// MARK: - Live Activity Manager

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var isActivityActive = false

    private var currentActivity: Activity<HealthPlanActivityAttributes>?

    func startActivity(planResponse: HealthPlanResponse) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("Live Activities are not enabled.")
            return
        }

        let plan = planResponse.healthPlan
        let fin = planResponse.financialSummary
        let member = planResponse.memberProfile

        let attributes = HealthPlanActivityAttributes(
            planName: plan.planLabel,
            memberName: member.fullName
        )

        let daysRemaining = Self.daysUntil(dateString: plan.effectiveThrough)

        let state = HealthPlanActivityAttributes.ContentState(
            individualDeductibleUsed: fin.individualDeductible.amountUsed,
            individualDeductibleLimit: fin.individualDeductible.annualLimit,
            familyDeductibleUsed: fin.familyDeductible.amountUsed,
            familyDeductibleLimit: fin.familyDeductible.annualLimit,
            daysRemainingInCoverage: daysRemaining,
            lastUpdated: Date()
        )

        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 1, to: Date()))

        do {
            currentActivity = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            isActivityActive = true
        } catch {
            print("Failed to start Live Activity: \(error.localizedDescription)")
        }
    }

    func updateActivity(planResponse: HealthPlanResponse) async {
        guard let activity = currentActivity else { return }

        let fin = planResponse.financialSummary
        let plan = planResponse.healthPlan
        let daysRemaining = Self.daysUntil(dateString: plan.effectiveThrough)

        let updatedState = HealthPlanActivityAttributes.ContentState(
            individualDeductibleUsed: fin.individualDeductible.amountUsed,
            individualDeductibleLimit: fin.individualDeductible.annualLimit,
            familyDeductibleUsed: fin.familyDeductible.amountUsed,
            familyDeductibleLimit: fin.familyDeductible.annualLimit,
            daysRemainingInCoverage: daysRemaining,
            lastUpdated: Date()
        )

        let content = ActivityContent(state: updatedState, staleDate: Calendar.current.date(byAdding: .hour, value: 1, to: Date()))

        await activity.update(content)
    }

    func stopActivity() async {
        guard let activity = currentActivity else { return }

        let finalState = activity.content.state

        await activity.end(
            ActivityContent(state: finalState, staleDate: nil),
            dismissalPolicy: .immediate
        )

        currentActivity = nil
        isActivityActive = false
    }

    private static func daysUntil(dateString: String) -> Int {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let endDate = formatter.date(from: dateString) else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0
        return max(0, days)
    }
}

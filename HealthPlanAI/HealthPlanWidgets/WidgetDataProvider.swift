import Foundation
import WidgetKit

// MARK: - Shared Widget Data

/// Lightweight data model used by widgets. Loaded from the app bundle JSON.
struct WidgetHealthPlanData {
    let planName: String
    let planType: String
    let memberName: String
    let individualDeductibleUsed: Double
    let individualDeductibleLimit: Double
    let familyDeductibleUsed: Double
    let familyDeductibleLimit: Double
    let individualOOPUsed: Double
    let individualOOPLimit: Double
    let familyOOPUsed: Double
    let familyOOPLimit: Double
    let topServices: [(name: String, category: String, copay: String, icon: String)]
    let daysRemaining: Int

    var individualDeductiblePct: Double {
        guard individualDeductibleLimit > 0 else { return 0 }
        return individualDeductibleUsed / individualDeductibleLimit
    }

    var familyDeductiblePct: Double {
        guard familyDeductibleLimit > 0 else { return 0 }
        return familyDeductibleUsed / familyDeductibleLimit
    }

    var individualOOPPct: Double {
        guard individualOOPLimit > 0 else { return 0 }
        return individualOOPUsed / individualOOPLimit
    }

    var familyOOPPct: Double {
        guard familyOOPLimit > 0 else { return 0 }
        return familyOOPUsed / familyOOPLimit
    }

    static func load() -> WidgetHealthPlanData {
        guard let url = Bundle.main.url(forResource: "HealthPlanData", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let response = try? JSONDecoder().decode(HealthPlanResponse.self, from: data) else {
            return .placeholder
        }

        let fin = response.financialSummary
        let plan = response.healthPlan
        let topSvcs = response.coveredServices.prefix(5).map {
            (name: $0.serviceName, category: $0.category,
             copay: $0.formattedInNetworkCopay, icon: $0.categoryIcon)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let days: Int
        if let endDate = formatter.date(from: plan.effectiveThrough) {
            days = max(0, Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0)
        } else {
            days = 0
        }

        return WidgetHealthPlanData(
            planName: plan.planLabel,
            planType: plan.planType,
            memberName: response.memberProfile.fullName,
            individualDeductibleUsed: fin.individualDeductible.amountUsed,
            individualDeductibleLimit: fin.individualDeductible.annualLimit,
            familyDeductibleUsed: fin.familyDeductible.amountUsed,
            familyDeductibleLimit: fin.familyDeductible.annualLimit,
            individualOOPUsed: fin.individualOutOfPocketMax.amountUsed,
            individualOOPLimit: fin.individualOutOfPocketMax.annualLimit,
            familyOOPUsed: fin.familyOutOfPocketMax.amountUsed,
            familyOOPLimit: fin.familyOutOfPocketMax.annualLimit,
            topServices: topSvcs,
            daysRemaining: days
        )
    }

    static let placeholder = WidgetHealthPlanData(
        planName: "PPO Select 500",
        planType: "PPO",
        memberName: "Jane Cooper",
        individualDeductibleUsed: 125,
        individualDeductibleLimit: 500,
        familyDeductibleUsed: 300,
        familyDeductibleLimit: 1500,
        individualOOPUsed: 450,
        individualOOPLimit: 4000,
        familyOOPUsed: 900,
        familyOOPLimit: 8500,
        topServices: [
            (name: "Preventive Care", category: "Preventive", copay: "$0 (No Cost)", icon: "heart.text.clipboard"),
            (name: "Primary Care", category: "Primary Care", copay: "$25.00", icon: "stethoscope"),
            (name: "Urgent Care", category: "Urgent Care", copay: "$75.00", icon: "cross.case")
        ],
        daysRemaining: 280
    )
}

// MARK: - Timeline Provider

struct HealthPlanTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> HealthPlanTimelineEntry {
        HealthPlanTimelineEntry(date: Date(), data: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (HealthPlanTimelineEntry) -> Void) {
        let entry = HealthPlanTimelineEntry(date: Date(), data: .load())
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HealthPlanTimelineEntry>) -> Void) {
        let entry = HealthPlanTimelineEntry(date: Date(), data: .load())
        // Refresh every 4 hours
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

struct HealthPlanTimelineEntry: TimelineEntry {
    let date: Date
    let data: WidgetHealthPlanData
}

import SwiftUI
import WidgetKit

@main
struct HealthPlanWidgetBundle: WidgetBundle {
    var body: some Widget {
        DeductibleDonutWidget()
        TopServicesWidget()
        FinancialSummaryWidget()
        HealthPlanLiveActivity()
    }
}

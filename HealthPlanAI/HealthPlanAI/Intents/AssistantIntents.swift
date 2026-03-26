import AppIntents
import Foundation

// MARK: - Assistant Intents (iOS 18.4+)
// These use @AssistantIntent to make the app's data available to Apple Intelligence
// for conversational follow-up queries and proactive on-device suggestions.

// MARK: - 1. Show Plan Details (AssistantSchema)

@AssistantIntent(schema: .system.search)
struct SearchHealthBenefitsIntent: AppIntent {
    static var title: LocalizedStringResource = "Search Health Benefits"
    static var description: IntentDescription = "Search for healthcare services and benefits covered by your plan."

    @Parameter(title: "Search Query")
    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[CoveredServiceEntity]> {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        let searchText = criteria.term

        let matches: [CoveredService]
        if searchText.isEmpty {
            matches = data.coveredServices
        } else {
            matches = data.coveredServices.filter {
                $0.serviceName.localizedCaseInsensitiveContains(searchText) ||
                $0.category.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }

        return .result(value: matches.map { CoveredServiceEntity(from: $0) })
    }
}

// MARK: - 2. Get Service Details (AssistantSchema)

@AssistantIntent(schema: .system.search)
struct LookupServiceDetailIntent: AppIntent {
    static var title: LocalizedStringResource = "Look Up Service Detail"
    static var description: IntentDescription = "Get detailed information about a specific healthcare service including copays and requirements."

    @Parameter(title: "Service to look up")
    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        let searchText = criteria.term

        guard let service = data.coveredServices.first(where: {
            $0.serviceName.localizedCaseInsensitiveContains(searchText) ||
            $0.category.localizedCaseInsensitiveContains(searchText)
        }) else {
            let available = data.coveredServices.map(\.serviceName).joined(separator: ", ")
            return .result(dialog: "I couldn't find a service matching '\(searchText)'. Available services: \(available)")
        }

        var details = "\(service.serviceName) (\(service.category))"
        details += "\n• In-network copay: \(service.formattedInNetworkCopay)"
        details += "\n• Out-of-network copay: \(service.formattedOutNetworkCopay)"
        if service.coinsurancePercentage > 0 {
            details += "\n• Coinsurance: \(service.coinsurancePercentage)%"
        }
        details += "\n• Deductible applies: \(service.deductibleApplies ? "Yes" : "No")"
        details += "\n• Pre-auth required: \(service.preAuthorizationRequired ? "Yes" : "No")"
        if let limit = service.annualVisitLimit {
            details += "\n• Annual visit limit: \(limit)"
        }
        details += "\n\n\(service.description)"

        return .result(dialog: "\(details)")
    }
}

// MARK: - 3. Financial Status (AssistantSchema)

@AssistantIntent(schema: .system.search)
struct GetFinancialStatusIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Financial Status"
    static var description: IntentDescription = "Get your complete financial status including deductibles, out-of-pocket max, and spending progress."

    @Parameter(title: "Financial area to check")
    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        let fin = data.financialSummary
        let query = criteria.term.lowercased()

        if query.contains("deductible") || query.isEmpty {
            let response = """
            📊 Deductible Status:
            • Individual: \(fin.individualDeductible.formattedAmountUsed) of \(fin.individualDeductible.formattedAnnualLimit) used (\(Int(fin.individualDeductible.usagePercentage * 100))%)
            • Family: \(fin.familyDeductible.formattedAmountUsed) of \(fin.familyDeductible.formattedAnnualLimit) used (\(Int(fin.familyDeductible.usagePercentage * 100))%)
            """
            return .result(dialog: "\(response)")
        } else if query.contains("out") || query.contains("pocket") || query.contains("oop") {
            let response = """
            📊 Out-of-Pocket Maximum:
            • Individual: \(fin.individualOutOfPocketMax.formattedAmountUsed) of \(fin.individualOutOfPocketMax.formattedAnnualLimit) used (\(Int(fin.individualOutOfPocketMax.usagePercentage * 100))%)
            • Family: \(fin.familyOutOfPocketMax.formattedAmountUsed) of \(fin.familyOutOfPocketMax.formattedAnnualLimit) used (\(Int(fin.familyOutOfPocketMax.usagePercentage * 100))%)
            """
            return .result(dialog: "\(response)")
        } else {
            let response = """
            📊 Complete Financial Summary:
            
            Deductibles:
            • Individual: \(fin.individualDeductible.formattedAmountUsed) / \(fin.individualDeductible.formattedAnnualLimit) (\(fin.individualDeductible.formattedAmountRemaining) remaining)
            • Family: \(fin.familyDeductible.formattedAmountUsed) / \(fin.familyDeductible.formattedAnnualLimit) (\(fin.familyDeductible.formattedAmountRemaining) remaining)
            
            Out-of-Pocket Max:
            • Individual: \(fin.individualOutOfPocketMax.formattedAmountUsed) / \(fin.individualOutOfPocketMax.formattedAnnualLimit) (\(fin.individualOutOfPocketMax.formattedAmountRemaining) remaining)
            • Family: \(fin.familyOutOfPocketMax.formattedAmountUsed) / \(fin.familyOutOfPocketMax.formattedAnnualLimit) (\(fin.familyOutOfPocketMax.formattedAmountRemaining) remaining)
            """
            return .result(dialog: "\(response)")
        }
    }
}

// MARK: - 4. Plan Comparison Helper (AssistantSchema)

@AssistantIntent(schema: .system.search)
struct CompareCopaysIntent: AppIntent {
    static var title: LocalizedStringResource = "Compare Service Copays"
    static var description: IntentDescription = "Compare in-network vs out-of-network copays for services, helping you understand cost differences."

    @Parameter(title: "Services to compare")
    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        let query = criteria.term
        let services: [CoveredService]

        if query.isEmpty {
            services = Array(data.coveredServices)
        } else {
            services = data.coveredServices.filter {
                $0.serviceName.localizedCaseInsensitiveContains(query) ||
                $0.category.localizedCaseInsensitiveContains(query)
            }
        }

        guard !services.isEmpty else {
            return .result(dialog: "No services found matching '\(query)'.")
        }

        let comparison = services.map { svc in
            "\(svc.serviceName): In-network \(svc.formattedInNetworkCopay) vs Out-of-network \(svc.formattedOutNetworkCopay)"
        }.joined(separator: "\n")

        return .result(dialog: "Copay Comparison:\n\(comparison)")
    }
}

// MARK: - 5. Coverage Check (AssistantSchema)

@AssistantIntent(schema: .system.search)
struct CheckCoverageIntent: AppIntent {
    static var title: LocalizedStringResource = "Check If Service Is Covered"
    static var description: IntentDescription = "Check if a specific healthcare service is covered by your plan and get coverage details."

    @Parameter(title: "Service to check coverage for")
    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        let query = criteria.term

        let matching = data.coveredServices.filter {
            $0.serviceName.localizedCaseInsensitiveContains(query) ||
            $0.category.localizedCaseInsensitiveContains(query) ||
            $0.description.localizedCaseInsensitiveContains(query)
        }

        if matching.isEmpty {
            let categories = Set(data.coveredServices.map(\.category)).sorted()
            return .result(dialog: """
            '\(query)' was not found in your covered services. \
            Your plan covers services in these categories: \(categories.joined(separator: ", ")). \
            Try searching by category or a specific service name.
            """)
        }

        let results = matching.map { svc in
            "✅ \(svc.serviceName) — \(svc.formattedInNetworkCopay) copay" +
            (svc.preAuthorizationRequired ? " (pre-auth required)" : "") +
            (svc.deductibleApplies ? " (deductible applies)" : "")
        }.joined(separator: "\n")

        return .result(dialog: "Coverage results for '\(query)':\n\(results)")
    }
}

import AppIntents
import CoreSpotlight
import Foundation

// MARK: - CoveredService App Entity

/// Makes CoveredService discoverable via Spotlight and available to App Intents / Apple Intelligence.
struct CoveredServiceEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Healthcare Service"

    static var defaultQuery = CoveredServiceEntityQuery()

    var id: String
    var serviceName: String
    var category: String
    var inNetworkCopay: Double?
    var outNetworkCopay: Double?
    var coinsurancePercentage: Int
    var deductibleApplies: Bool
    var preAuthorizationRequired: Bool
    var serviceDescription: String

    var displayRepresentation: DisplayRepresentation {
        let copayText: String
        if let copay = inNetworkCopay {
            copayText = copay == 0 ? "No Cost" : String(format: "$%.0f copay", copay)
        } else {
            copayText = "N/A"
        }
        return DisplayRepresentation(
            title: "\(serviceName)",
            subtitle: "\(category) · In-Network: \(copayText)"
        )
    }

    init(from service: CoveredService) {
        self.id = service.serviceId
        self.serviceName = service.serviceName
        self.category = service.category
        self.inNetworkCopay = service.inNetworkCopay
        self.outNetworkCopay = service.outNetworkCopay
        self.coinsurancePercentage = service.coinsurancePercentage
        self.deductibleApplies = service.deductibleApplies
        self.preAuthorizationRequired = service.preAuthorizationRequired
        self.serviceDescription = service.description
    }
}

// MARK: - CoveredService Entity Query

struct CoveredServiceEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [CoveredServiceEntity] {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        return data.coveredServices
            .filter { identifiers.contains($0.serviceId) }
            .map { CoveredServiceEntity(from: $0) }
    }

    func suggestedEntities() async throws -> [CoveredServiceEntity] {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        return data.coveredServices.map { CoveredServiceEntity(from: $0) }
    }
}

extension CoveredServiceEntityQuery: EntityStringQuery {
    func entities(matching string: String) async throws -> [CoveredServiceEntity] {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        return data.coveredServices
            .filter {
                $0.serviceName.localizedCaseInsensitiveContains(string) ||
                $0.category.localizedCaseInsensitiveContains(string)
            }
            .map { CoveredServiceEntity(from: $0) }
    }
}

// MARK: - HealthPlan App Entity

struct HealthPlanEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Health Plan"

    static var defaultQuery = HealthPlanEntityQuery()

    var id: String
    var planLabel: String
    var planType: String
    var enrollmentStatus: String
    var effectiveFrom: String
    var effectiveThrough: String
    var groupName: String
    var includesDental: Bool
    var includesVision: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(planLabel)",
            subtitle: "\(planType) · \(enrollmentStatus.capitalized) · \(groupName)"
        )
    }

    init(from plan: HealthPlan) {
        self.id = plan.planId
        self.planLabel = plan.planLabel
        self.planType = plan.planType
        self.enrollmentStatus = plan.enrollmentStatus
        self.effectiveFrom = plan.effectiveFrom
        self.effectiveThrough = plan.effectiveThrough
        self.groupName = plan.groupName
        self.includesDental = plan.includesDental
        self.includesVision = plan.includesVision
    }
}

struct HealthPlanEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [HealthPlanEntity] {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        if identifiers.contains(data.healthPlan.planId) {
            return [HealthPlanEntity(from: data.healthPlan)]
        }
        return []
    }

    func suggestedEntities() async throws -> [HealthPlanEntity] {
        let data = try await IntentDataProvider.shared.getHealthPlanData()
        return [HealthPlanEntity(from: data.healthPlan)]
    }
}

// MARK: - Spotlight Indexing Manager

final class SpotlightIndexer {
    static let shared = SpotlightIndexer()
    private let domainIdentifier = "com.healthplanai.services"

    func indexHealthPlanData(_ response: HealthPlanResponse) {
        var searchableItems: [CSSearchableItem] = []

        // Index the health plan itself
        let planAttributes = CSSearchableItemAttributeSet(contentType: .content)
        planAttributes.title = response.healthPlan.planLabel
        planAttributes.contentDescription = """
        \(response.healthPlan.planType) plan via \(response.healthPlan.groupName). \
        Coverage: \(response.healthPlan.effectiveFrom) to \(response.healthPlan.effectiveThrough). \
        Status: \(response.healthPlan.enrollmentStatus).
        """
        planAttributes.keywords = ["health plan", "insurance", response.healthPlan.planType,
                                    response.healthPlan.planLabel, response.healthPlan.groupName]

        let planItem = CSSearchableItem(
            uniqueIdentifier: "plan-\(response.healthPlan.planId)",
            domainIdentifier: domainIdentifier,
            attributeSet: planAttributes
        )
        searchableItems.append(planItem)

        // Index each covered service
        for service in response.coveredServices {
            let attributes = CSSearchableItemAttributeSet(contentType: .content)
            attributes.title = service.serviceName
            attributes.contentDescription = service.description

            var keywords = [service.serviceName, service.category, "copay", "benefits", "coverage"]
            if service.deductibleApplies { keywords.append("deductible") }
            if service.preAuthorizationRequired { keywords.append("pre-authorization") }
            attributes.keywords = keywords

            let item = CSSearchableItem(
                uniqueIdentifier: "service-\(service.serviceId)",
                domainIdentifier: domainIdentifier,
                attributeSet: attributes
            )
            searchableItems.append(item)
        }

        // Index deductible info
        let finAttributes = CSSearchableItemAttributeSet(contentType: .content)
        finAttributes.title = "Deductible & Out-of-Pocket Summary"
        finAttributes.contentDescription = """
        Individual Deductible: \(response.financialSummary.individualDeductible.formattedAmountUsed) \
        of \(response.financialSummary.individualDeductible.formattedAnnualLimit). \
        Family Deductible: \(response.financialSummary.familyDeductible.formattedAmountUsed) \
        of \(response.financialSummary.familyDeductible.formattedAnnualLimit).
        """
        finAttributes.keywords = ["deductible", "out of pocket", "financial", "copay", "insurance"]

        let finItem = CSSearchableItem(
            uniqueIdentifier: "financial-summary",
            domainIdentifier: domainIdentifier,
            attributeSet: finAttributes
        )
        searchableItems.append(finItem)

        CSSearchableIndex.default().indexSearchableItems(searchableItems) { error in
            if let error {
                print("Spotlight indexing error: \(error.localizedDescription)")
            }
        }
    }

    func deindexAll() {
        CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [domainIdentifier]) { error in
            if let error {
                print("Spotlight deindexing error: \(error.localizedDescription)")
            }
        }
    }
}

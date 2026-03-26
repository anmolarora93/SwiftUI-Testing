import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = HealthPlanViewModel()

    var body: some View {
        TabView {
            NavigationStack {
                DashboardView(viewModel: viewModel)
            }
            .tabItem {
                Label("Dashboard", systemImage: "heart.text.clipboard")
            }

            NavigationStack {
                BenefitsListView(viewModel: viewModel)
            }
            .tabItem {
                Label("Benefits", systemImage: "list.bullet.clipboard")
            }

            NavigationStack {
                HealthPlanAdvisorView(viewModel: viewModel)
            }
            .tabItem {
                Label("Advisor", systemImage: "apple.intelligence")
            }

            NavigationStack {
                PlanDetailsView(viewModel: viewModel)
            }
            .tabItem {
                Label("Plan", systemImage: "person.text.rectangle")
            }
        }
        .task {
            await viewModel.loadData()
        }
    }
}

#Preview {
    ContentView()
}

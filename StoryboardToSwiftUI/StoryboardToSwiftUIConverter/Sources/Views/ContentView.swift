import SwiftUI

struct ContentView: View {
    enum ConversionMode: String, CaseIterable {
        case manual = "Select Files"
        case batch = "Batch Scan Project"
    }
    
    @State private var selectedMode: ConversionMode = .manual
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Mode selector
            Picker("Conversion Mode", selection: $selectedMode) {
                ForEach(ConversionMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            
            // Content based on mode
            switch selectedMode {
            case .manual:
                ManualConversionView()
            case .batch:
                BatchConversionView()
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
    
    private var headerView: some View {
        HStack {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.title)
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading) {
                Text("Storyboard to SwiftUI Converter")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Convert your UIKit Storyboard and XIB files to SwiftUI views")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
        .frame(width: 900, height: 650)
}

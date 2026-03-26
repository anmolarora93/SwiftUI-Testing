import SwiftUI

struct ResultsView: View {
    let results: [ConversionResult]
    let onDismiss: () -> Void
    
    @State private var selectedResult: ConversionResult?
    @State private var showCode = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.green)
                
                VStack(alignment: .leading) {
                    Text("Conversion Complete")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("\(successCount) of \(results.count) files converted successfully")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                overallConfidence
            }
            .padding()
            
            Divider()
            
            // Results list
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(results) { result in
                        resultRow(result)
                    }
                }
                .padding()
            }
            
            Divider()
            
            // Footer
            HStack {
                Button("Open Output Folder") {
                    if let first = results.first {
                        NSWorkspace.shared.selectFile(
                            first.outputURL.path,
                            inFileViewerRootedAtPath: first.outputURL.deletingLastPathComponent().path
                        )
                    }
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button("Done") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 800, height: 550)
        .sheet(isPresented: $showCode) {
            if let result = selectedResult {
                CodePreviewView(result: result, onDismiss: { showCode = false })
            }
        }
    }
    
    private var successCount: Int {
        results.filter { $0.success }.count
    }
    
    private var averageConfidence: Double {
        let successful = results.filter { $0.success }
        guard !successful.isEmpty else { return 0 }
        return successful.map { $0.confidenceLevel }.reduce(0, +) / Double(successful.count)
    }
    
    private var overallConfidence: some View {
        VStack {
            Text("Overall Confidence")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(String(format: "%.0f%%", averageConfidence * 100))
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(confidenceColor(averageConfidence))
        }
        .padding(.horizontal)
    }
    
    private func resultRow(_ result: ConversionResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Status icon
                Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundColor(result.success ? .green : .red)
                
                VStack(alignment: .leading) {
                    Text(result.sourceFile)
                        .font(.headline)
                    Text("→ \(result.outputFile)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Confidence badge
                if result.success {
                    confidenceBadge(result.confidenceLevel)
                }
                
                // View code button
                Button("View Code") {
                    selectedResult = result
                    showCode = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            
            // Warnings
            if !result.warnings.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(result.warnings.prefix(3), id: \.self) { warning in
                        HStack(alignment: .top, spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2)
                                .foregroundColor(.yellow)
                            Text(warning)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    if result.warnings.count > 3 {
                        Text("+ \(result.warnings.count - 3) more warnings")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.leading, 24)
            }
            
            // Missed elements
            if !result.missedElements.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Missed Elements:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                    ForEach(result.missedElements.prefix(3), id: \.self) { missed in
                        HStack(alignment: .top, spacing: 4) {
                            Image(systemName: "minus.circle")
                                .font(.caption2)
                                .foregroundColor(.orange)
                            Text(missed)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    if result.missedElements.count > 3 {
                        Text("+ \(result.missedElements.count - 3) more missed")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.leading, 24)
            }
            
            // Errors
            if !result.errors.isEmpty {
                ForEach(result.errors, id: \.self) { error in
                    HStack(alignment: .top, spacing: 4) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption2)
                            .foregroundColor(.red)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    .padding(.leading, 24)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.primary.opacity(0.03))
        )
    }
    
    private func confidenceBadge(_ level: Double) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(confidenceColor(level))
                .frame(width: 8, height: 8)
            Text(String(format: "%.0f%%", level * 100))
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(confidenceColor(level).opacity(0.15))
        )
    }
    
    private func confidenceColor(_ level: Double) -> Color {
        switch level {
        case 0.8...1.0: return .green
        case 0.5..<0.8: return .yellow
        default: return .red
        }
    }
}

// MARK: - Code Preview

struct CodePreviewView: View {
    let result: ConversionResult
    let onDismiss: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text(result.outputFile)
                        .font(.headline)
                    
                    HStack {
                        Text("Confidence:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(result.confidencePercentage)
                            .font(.caption)
                            .fontWeight(.bold)
                    }
                }
                
                Spacer()
                
                Button("Copy to Clipboard") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(result.generatedCode, forType: .string)
                }
                .buttonStyle(.bordered)
                
                Button("Close") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            Divider()
            
            ScrollView([.horizontal, .vertical]) {
                Text(result.generatedCode)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(nsColor: .textBackgroundColor))
        }
        .frame(width: 700, height: 500)
    }
}

#Preview {
    ResultsView(results: [
        ConversionResult(
            sourceFile: "Main.storyboard",
            outputFile: "MainView.swift",
            outputURL: URL(fileURLWithPath: "/tmp/MainView.swift"),
            success: true,
            confidenceLevel: 0.85,
            generatedCode: "struct MainView: View {\n    var body: some View {\n        Text(\"Hello\")\n    }\n}",
            warnings: ["Multiple scenes detected"],
            errors: [],
            missedElements: ["Container View"]
        ),
        ConversionResult(
            sourceFile: "Login.xib",
            outputFile: "LoginView.swift",
            outputURL: URL(fileURLWithPath: "/tmp/LoginView.swift"),
            success: true,
            confidenceLevel: 0.72,
            generatedCode: "struct LoginView: View { ... }",
            warnings: [],
            errors: [],
            missedElements: []
        )
    ], onDismiss: {})
}

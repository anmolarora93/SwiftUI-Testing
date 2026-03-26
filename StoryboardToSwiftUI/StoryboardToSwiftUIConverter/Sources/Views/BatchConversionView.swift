import SwiftUI

struct BatchConversionView: View {
    @StateObject private var engine = ConversionEngine()
    @State private var projectURL: URL?
    @State private var scannedFiles: [ConversionFile] = []
    @State private var results: [ConversionResult] = []
    @State private var isScanning = false
    @State private var isConverting = false
    @State private var showResults = false
    @State private var selectAll = true
    @State private var selectedFileIds: Set<UUID> = []
    
    var body: some View {
        VStack(spacing: 16) {
            // Project folder selection
            projectSelectionSection
            
            // Scanned files
            if !scannedFiles.isEmpty {
                scannedFilesSection
            } else if projectURL != nil && !isScanning {
                noFilesFound
            }
            
            Spacer()
            
            // Status and Convert button
            bottomBar
        }
        .padding()
        .sheet(isPresented: $showResults) {
            ResultsView(results: results, onDismiss: {
                showResults = false
            })
        }
    }
    
    // MARK: - Project Selection
    
    private var projectSelectionSection: some View {
        GroupBox {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "folder.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                    
                    VStack(alignment: .leading) {
                        Text("Project Folder")
                            .font(.headline)
                        
                        if let url = projectURL {
                            Text(url.path)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .truncationMode(.head)
                        } else {
                            Text("Select your Xcode project folder to scan for storyboard and xib files")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    if isScanning {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                    
                    Button("Select Project...") {
                        selectProject()
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                if projectURL == nil {
                    HStack(spacing: 16) {
                        InfoCard(
                            icon: "magnifyingglass",
                            title: "Auto-Scan",
                            description: "Automatically finds all .storyboard and .xib files"
                        )
                        InfoCard(
                            icon: "folder.badge.gearshape",
                            title: "In-Place",
                            description: "Converted files are saved alongside originals"
                        )
                        InfoCard(
                            icon: "checkmark.shield",
                            title: "Confidence",
                            description: "Each file shows conversion accuracy level"
                        )
                    }
                }
            }
            .padding(8)
        }
    }
    
    // MARK: - Scanned Files
    
    private var scannedFilesSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Found Files (\(scannedFiles.count))")
                        .font(.headline)
                    
                    Spacer()
                    
                    Button(selectAll ? "Deselect All" : "Select All") {
                        if selectAll {
                            selectedFileIds.removeAll()
                        } else {
                            selectedFileIds = Set(scannedFiles.map { $0.id })
                        }
                        selectAll.toggle()
                    }
                    .buttonStyle(.borderless)
                }
                
                Divider()
                
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(scannedFiles) { file in
                            batchFileRow(file: file)
                        }
                    }
                }
                .frame(maxHeight: 300)
            }
            .padding(8)
        }
    }
    
    private func batchFileRow(file: ConversionFile) -> some View {
        HStack {
            Toggle("", isOn: Binding(
                get: { selectedFileIds.contains(file.id) },
                set: { isSelected in
                    if isSelected {
                        selectedFileIds.insert(file.id)
                    } else {
                        selectedFileIds.remove(file.id)
                    }
                }
            ))
            .toggleStyle(.checkbox)
            
            Image(systemName: file.fileType == .storyboard ? "rectangle.3.group" : "doc.richtext")
                .foregroundColor(file.fileType == .storyboard ? .blue : .orange)
            
            VStack(alignment: .leading) {
                Text(file.fileName)
                    .font(.body)
                Text(file.sourceURL.deletingLastPathComponent().path)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            
            Spacer()
            
            Text(file.fileType.rawValue)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(file.fileType == .storyboard ? Color.blue.opacity(0.15) : Color.orange.opacity(0.15))
                )
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(selectedFileIds.contains(file.id) ? Color.accentColor.opacity(0.05) : Color.clear)
        )
    }
    
    private var noFilesFound: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.questionmark")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("No storyboard or xib files found")
                .font(.headline)
                .foregroundColor(.secondary)
            Text("Try selecting a different project folder")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
    
    // MARK: - Bottom Bar
    
    private var bottomBar: some View {
        HStack {
            if !scannedFiles.isEmpty {
                Text("\(selectedFileIds.count) of \(scannedFiles.count) files selected")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if isConverting {
                ProgressView()
                    .scaleEffect(0.8)
                    .padding(.trailing, 8)
                Text("Converting...")
            }
            
            Button(action: performBatchConversion) {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("Convert All Selected")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selectedFileIds.isEmpty || isConverting)
        }
    }
    
    // MARK: - Actions
    
    private func selectProject() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Select your Xcode project folder"
        
        if panel.runModal() == .OK, let url = panel.url {
            projectURL = url
            scanProject(at: url)
        }
    }
    
    private func scanProject(at url: URL) {
        isScanning = true
        scannedFiles.removeAll()
        selectedFileIds.removeAll()
        
        DispatchQueue.global(qos: .userInitiated).async {
            let files = engine.scanDirectory(at: url)
            
            DispatchQueue.main.async {
                scannedFiles = files
                selectedFileIds = Set(files.map { $0.id })
                selectAll = true
                isScanning = false
            }
        }
    }
    
    private func performBatchConversion() {
        isConverting = true
        
        let filesToConvert = scannedFiles.filter { selectedFileIds.contains($0.id) }
        
        DispatchQueue.global(qos: .userInitiated).async {
            let conversionResults = engine.convertAll(files: filesToConvert)
            
            DispatchQueue.main.async {
                results = conversionResults
                isConverting = false
                showResults = true
            }
        }
    }
}

// MARK: - Info Card

struct InfoCard: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.accentColor.opacity(0.05))
        )
    }
}

#Preview {
    BatchConversionView()
        .frame(width: 800, height: 600)
}

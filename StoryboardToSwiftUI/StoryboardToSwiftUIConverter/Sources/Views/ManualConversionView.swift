import SwiftUI
import UniformTypeIdentifiers

struct ManualConversionView: View {
    @StateObject private var engine = ConversionEngine()
    @State private var selectedFiles: [ConversionFile] = []
    @State private var destinationURL: URL?
    @State private var results: [ConversionResult] = []
    @State private var isConverting = false
    @State private var showResults = false
    @State private var editingFileId: UUID?
    @State private var editName: String = ""
    
    var body: some View {
        VStack(spacing: 16) {
            // File selection area
            fileSelectionSection
            
            // Destination selection
            destinationSection
            
            // Selected files list
            if !selectedFiles.isEmpty {
                fileListSection
            }
            
            Spacer()
            
            // Convert button
            convertButton
        }
        .padding()
        .sheet(isPresented: $showResults) {
            ResultsView(results: results, onDismiss: {
                showResults = false
            })
        }
    }
    
    // MARK: - File Selection
    
    private var fileSelectionSection: some View {
        GroupBox {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "doc.badge.plus")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                    
                    VStack(alignment: .leading) {
                        Text("Source Files")
                            .font(.headline)
                        Text("Select .storyboard or .xib files to convert")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button("Add Files...") {
                        selectFiles()
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                if selectedFiles.isEmpty {
                    dropZoneView
                }
            }
            .padding(8)
        }
    }
    
    private var dropZoneView: some View {
        RoundedRectangle(cornerRadius: 12)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
            .foregroundColor(.secondary.opacity(0.3))
            .frame(height: 80)
            .overlay {
                VStack(spacing: 4) {
                    Image(systemName: "arrow.down.doc")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Click 'Add Files' to select storyboard/xib files")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
    }
    
    // MARK: - Destination
    
    private var destinationSection: some View {
        GroupBox {
            HStack {
                Image(systemName: "folder.badge.gearshape")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                
                VStack(alignment: .leading) {
                    Text("Output Destination")
                        .font(.headline)
                    
                    if let url = destinationURL {
                        Text(url.path)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .truncationMode(.head)
                    } else {
                        Text("Select where converted files will be saved")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Button("Choose...") {
                    selectDestination()
                }
                .buttonStyle(.bordered)
            }
            .padding(8)
        }
    }
    
    // MARK: - File List
    
    private var fileListSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Files to Convert (\(selectedFiles.count))")
                        .font(.headline)
                    Spacer()
                    Button("Clear All") {
                        selectedFiles.removeAll()
                    }
                    .buttonStyle(.borderless)
                    .foregroundColor(.red)
                }
                
                Divider()
                
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(Array(selectedFiles.enumerated()), id: \.element.id) { index, file in
                            fileRow(file: file, index: index)
                        }
                    }
                }
                .frame(maxHeight: 200)
            }
            .padding(8)
        }
    }
    
    private func fileRow(file: ConversionFile, index: Int) -> some View {
        HStack {
            Image(systemName: file.fileType == .storyboard ? "rectangle.3.group" : "doc.richtext")
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading) {
                Text(file.fileName)
                    .font(.body)
                Text(file.fileType.rawValue)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Rename field
            if editingFileId == file.id {
                HStack {
                    TextField("Output name", text: $editName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 200)
                    
                    Button("Save") {
                        selectedFiles[index].customName = editName.isEmpty ? nil : editName
                        editingFileId = nil
                    }
                    .buttonStyle(.borderless)
                    
                    Button("Cancel") {
                        editingFileId = nil
                    }
                    .buttonStyle(.borderless)
                }
            } else {
                if let customName = file.customName {
                    Text("→ \(customName)")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                
                Button {
                    editingFileId = file.id
                    editName = file.customName ?? file.displayName
                } label: {
                    Image(systemName: "pencil")
                }
                .buttonStyle(.borderless)
                .help("Rename output file")
            }
            
            Button {
                selectedFiles.removeAll { $0.id == file.id }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.borderless)
            .help("Remove file")
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.primary.opacity(0.03))
        )
    }
    
    // MARK: - Convert Button
    
    private var convertButton: some View {
        HStack {
            Spacer()
            
            if isConverting {
                ProgressView()
                    .scaleEffect(0.8)
                    .padding(.trailing, 8)
                Text("Converting...")
            }
            
            Button(action: performConversion) {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("Convert to SwiftUI")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selectedFiles.isEmpty || destinationURL == nil || isConverting)
        }
    }
    
    // MARK: - Actions
    
    private func selectFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [
            UTType(filenameExtension: "storyboard") ?? .xml,
            UTType(filenameExtension: "xib") ?? .xml
        ]
        panel.message = "Select Storyboard or XIB files to convert"
        
        if panel.runModal() == .OK {
            let newFiles = panel.urls.map { url in
                ConversionFile(
                    sourceURL: url,
                    destinationURL: destinationURL ?? url.deletingLastPathComponent()
                )
            }
            selectedFiles.append(contentsOf: newFiles)
        }
    }
    
    private func selectDestination() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.message = "Choose destination folder for converted SwiftUI files"
        
        if panel.runModal() == .OK, let url = panel.url {
            destinationURL = url
            // Update all files' destination
            for i in selectedFiles.indices {
                selectedFiles[i].destinationURL = url
            }
        }
    }
    
    private func performConversion() {
        isConverting = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let conversionResults = engine.convertAll(files: selectedFiles)
            
            DispatchQueue.main.async {
                results = conversionResults
                isConverting = false
                showResults = true
            }
        }
    }
}

#Preview {
    ManualConversionView()
        .frame(width: 800, height: 600)
}

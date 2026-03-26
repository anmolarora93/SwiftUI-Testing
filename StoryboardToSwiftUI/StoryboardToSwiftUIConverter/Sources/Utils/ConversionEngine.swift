import Foundation

/// Orchestrates the conversion process from storyboard/xib to SwiftUI.
final class ConversionEngine: ObservableObject {
    
    private let parser = StoryboardParser()
    private let generator = SwiftUIGenerator()
    
    /// Convert a single file
    func convert(file: ConversionFile) -> ConversionResult {
        do {
            let document = try parser.parse(fileURL: file.sourceURL)
            let viewName = file.displayName
            let result = generator.generate(from: document, viewName: viewName)
            
            // Write the generated code to the destination
            let outputURL = file.destinationURL.appendingPathComponent(file.outputFileName)
            try result.generatedCode.write(to: outputURL, atomically: true, encoding: .utf8)
            
            return ConversionResult(
                sourceFile: file.fileName,
                outputFile: file.outputFileName,
                outputURL: outputURL,
                success: true,
                confidenceLevel: result.confidenceLevel,
                generatedCode: result.generatedCode,
                warnings: result.warnings,
                errors: result.errors,
                missedElements: result.missedElements
            )
        } catch {
            return ConversionResult(
                sourceFile: file.fileName,
                outputFile: file.outputFileName,
                outputURL: file.destinationURL.appendingPathComponent(file.outputFileName),
                success: false,
                confidenceLevel: 0,
                generatedCode: "",
                warnings: [],
                errors: [error.localizedDescription],
                missedElements: []
            )
        }
    }
    
    /// Convert multiple files
    func convertAll(files: [ConversionFile]) -> [ConversionResult] {
        return files.map { convert(file: $0) }
    }
    
    /// Scan a directory for all storyboard and xib files
    func scanDirectory(at url: URL) -> [ConversionFile] {
        var files: [ConversionFile] = []
        let fileManager = FileManager.default
        
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return files
        }
        
        while let fileURL = enumerator.nextObject() as? URL {
            let ext = fileURL.pathExtension.lowercased()
            if ext == "storyboard" || ext == "xib" {
                let file = ConversionFile(
                    sourceURL: fileURL,
                    destinationURL: fileURL.deletingLastPathComponent()
                )
                files.append(file)
            }
        }
        
        return files
    }
}

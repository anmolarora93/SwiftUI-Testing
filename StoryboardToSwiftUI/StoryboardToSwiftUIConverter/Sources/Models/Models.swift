import Foundation

/// Represents a file selected for conversion
struct ConversionFile: Identifiable, Hashable {
    let id = UUID()
    let sourceURL: URL
    var destinationURL: URL
    var customName: String?
    
    var fileName: String {
        sourceURL.lastPathComponent
    }
    
    var fileType: StoryboardFileType {
        let ext = sourceURL.pathExtension.lowercased()
        if ext == "storyboard" { return .storyboard }
        if ext == "xib" { return .xib }
        return .unknown
    }
    
    var displayName: String {
        customName ?? sourceURL.deletingPathExtension().lastPathComponent
    }
    
    var outputFileName: String {
        let name = customName ?? sourceURL.deletingPathExtension().lastPathComponent
        return name.hasSuffix(".swift") ? name : name + "View.swift"
    }
}

enum StoryboardFileType: String {
    case storyboard = "Storyboard"
    case xib = "XIB"
    case unknown = "Unknown"
}

/// Result of a single file conversion
struct ConversionResult: Identifiable {
    let id = UUID()
    let sourceFile: String
    let outputFile: String
    let outputURL: URL
    let success: Bool
    let confidenceLevel: Double // 0.0 to 1.0
    let generatedCode: String
    let warnings: [String]
    let errors: [String]
    let missedElements: [String]
    
    var confidencePercentage: String {
        String(format: "%.0f%%", confidenceLevel * 100)
    }
    
    var confidenceColor: String {
        switch confidenceLevel {
        case 0.8...1.0: return "green"
        case 0.5..<0.8: return "yellow"
        default: return "red"
        }
    }
}

/// Represents a parsed UI element from a storyboard/xib
struct ParsedUIElement: Identifiable {
    let id = UUID()
    let type: UIElementType
    let elementId: String
    var properties: [String: String]
    var children: [ParsedUIElement]
    var constraints: [ParsedConstraint]
    var connections: [ParsedConnection]
    var customClass: String?
    var customModule: String?
    
    // Layout properties
    var frame: CGRect?
    var autoresizingMask: AutoresizingMask?
}

enum UIElementType: String {
    case viewController
    case navigationController
    case tabBarController
    case tableViewController
    case collectionViewController
    case view
    case label
    case button
    case textField
    case textView
    case imageView
    case scrollView
    case tableView
    case collectionView
    case stackView
    case segmentedControl
    case slider
    case switchControl = "switch"
    case activityIndicator = "activityIndicatorView"
    case progressView
    case pageControl
    case stepper
    case datePicker
    case pickerView
    case visualEffectView
    case mapView
    case webView = "wkWebView"
    case toolbar
    case navigationBar
    case tabBar
    case searchBar
    case containerView
    case customView
    case unknown
    
    init(from xmlName: String) {
        switch xmlName {
        case "viewController": self = .viewController
        case "navigationController": self = .navigationController
        case "tabBarController": self = .tabBarController
        case "tableViewController": self = .tableViewController
        case "collectionViewController": self = .collectionViewController
        case "view": self = .view
        case "label": self = .label
        case "button": self = .button
        case "textField": self = .textField
        case "textView": self = .textView
        case "imageView": self = .imageView
        case "scrollView": self = .scrollView
        case "tableView": self = .tableView
        case "collectionView": self = .collectionView
        case "stackView": self = .stackView
        case "segmentedControl": self = .segmentedControl
        case "slider": self = .slider
        case "switch": self = .switchControl
        case "activityIndicatorView": self = .activityIndicator
        case "progressView": self = .progressView
        case "pageControl": self = .pageControl
        case "stepper": self = .stepper
        case "datePicker": self = .datePicker
        case "pickerView": self = .pickerView
        case "visualEffectView": self = .visualEffectView
        case "mapView": self = .mapView
        case "wkWebView": self = .webView
        case "toolbar": self = .toolbar
        case "navigationBar": self = .navigationBar
        case "tabBar": self = .tabBar
        case "searchBar": self = .searchBar
        case "containerView": self = .containerView
        default: self = .unknown
        }
    }
}

struct ParsedConstraint: Identifiable {
    let id = UUID()
    let firstItem: String?
    let firstAttribute: String
    let secondItem: String?
    let secondAttribute: String?
    let relation: String
    let constant: Double
    let multiplier: String?
    let priority: Int
}

struct ParsedConnection: Identifiable {
    let id = UUID()
    let kind: String // "action", "outlet", "segue"
    let property: String?
    let destination: String?
    let selector: String?
    let eventType: String?
}

struct AutoresizingMask {
    var flexibleWidth: Bool = false
    var flexibleHeight: Bool = false
    var flexibleLeftMargin: Bool = false
    var flexibleRightMargin: Bool = false
    var flexibleTopMargin: Bool = false
    var flexibleBottomMargin: Bool = false
}

/// Scene parsed from a storyboard (each view controller is a scene)
struct ParsedScene: Identifiable {
    let id = UUID()
    let sceneId: String
    let viewController: ParsedUIElement
    let isInitial: Bool
}

/// Full document parse result
struct ParsedDocument {
    let type: StoryboardFileType
    let scenes: [ParsedScene]       // For storyboards
    let rootElements: [ParsedUIElement]  // For XIBs
    let connections: [ParsedConnection]
    let resources: [String: String]  // color/image resource mappings
}

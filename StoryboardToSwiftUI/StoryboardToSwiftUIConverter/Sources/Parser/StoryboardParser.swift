import Foundation

/// Parses Storyboard and XIB XML files into structured `ParsedDocument` models.
final class StoryboardParser: NSObject {
    
    private var elementStack: [ParsedUIElement] = []
    private var scenes: [ParsedScene] = []
    private var rootElements: [ParsedUIElement] = []
    private var allConnections: [ParsedConnection] = []
    private var resources: [String: String] = [:]
    private var currentSceneId: String?
    private var isInitialScene: Bool = false
    private var initialViewControllerId: String?
    private var parsingErrors: [String] = []
    
    // Track which element IDs map to their parsed elements
    private var elementIdMap: [String: Int] = [:]
    
    // Color resources
    private var namedColors: [String: String] = [:]
    private var currentColorName: String?
    private var parsingColorResource = false
    
    // Track current context
    private var inSubviews = false
    private var inConstraints = false
    private var inConnections = false
    private var inResources = false
    
    /// Parse a storyboard or xib file at the given URL
    func parse(fileURL: URL) throws -> ParsedDocument {
        // Reset state
        elementStack = []
        scenes = []
        rootElements = []
        allConnections = []
        resources = [:]
        namedColors = [:]
        initialViewControllerId = nil
        parsingErrors = []
        
        let data = try Data(contentsOf: fileURL)
        let parser = XMLParser(data: data)
        parser.delegate = self
        
        guard parser.parse() else {
            throw ConversionError.parsingFailed(parser.parserError?.localizedDescription ?? "Unknown parsing error")
        }
        
        let fileType: StoryboardFileType = fileURL.pathExtension.lowercased() == "storyboard" ? .storyboard : .xib
        
        return ParsedDocument(
            type: fileType,
            scenes: scenes,
            rootElements: rootElements,
            connections: allConnections,
            resources: namedColors
        )
    }
}

// MARK: - XMLParserDelegate
extension StoryboardParser: XMLParserDelegate {
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]) {
        
        switch elementName {
        case "document":
            initialViewControllerId = attributes["initialViewController"]
            
        case "scene":
            currentSceneId = attributes["sceneID"]
            
        case "objects":
            break
            
        case "subviews":
            inSubviews = true
            
        case "constraints":
            inConstraints = true
            
        case "connections":
            inConnections = true
            
        case "resources":
            inResources = true
            
        case "namedColor":
            if inResources {
                currentColorName = attributes["name"]
                parsingColorResource = true
            }
            if let name = attributes["name"] {
                // Inline named color reference
                if let red = attributes["red"], let green = attributes["green"],
                   let blue = attributes["blue"], let alpha = attributes["alpha"] {
                    let r = Double(red) ?? 0
                    let g = Double(green) ?? 0
                    let b = Double(blue) ?? 0
                    let a = Double(alpha) ?? 1
                    namedColors[name] = "Color(red: \(String(format: "%.3f", r)), green: \(String(format: "%.3f", g)), blue: \(String(format: "%.3f", b)), opacity: \(String(format: "%.3f", a)))"
                }
            }
            
        case "color":
            handleColorElement(attributes: attributes)
            
        case "constraint":
            if inConstraints {
                let constraint = parseConstraint(from: attributes)
                if var parent = elementStack.last {
                    parent.constraints.append(constraint)
                    elementStack[elementStack.count - 1] = parent
                }
            }
            
        case "action", "outlet", "segue", "outletCollection":
            let connection = parseConnection(kind: elementName, from: attributes)
            if inConnections {
                if var parent = elementStack.last {
                    parent.connections.append(connection)
                    elementStack[elementStack.count - 1] = parent
                }
            }
            allConnections.append(connection)
            
        case "image":
            if inResources, let name = attributes["name"] {
                resources[name] = attributes["width"].flatMap { "width: \($0)" } ?? ""
            }
            
        case "fontDescription":
            if var parent = elementStack.last {
                var props = parent.properties
                if let type = attributes["type"] {
                    props["fontType"] = type
                }
                if let pointSize = attributes["pointSize"] {
                    props["fontSize"] = pointSize
                }
                if let name = attributes["name"] {
                    props["fontName"] = name
                }
                if let style = attributes["style"] {
                    props["fontStyle"] = style
                }
                parent.properties = props
                elementStack[elementStack.count - 1] = parent
            }
            
        case "state":
            // Button states
            if var parent = elementStack.last, parent.type == .button {
                var props = parent.properties
                let stateKey = attributes["key"] ?? "normal"
                if let title = attributes["title"] {
                    props["buttonTitle_\(stateKey)"] = title
                }
                if let image = attributes["image"] {
                    props["buttonImage_\(stateKey)"] = image
                }
                parent.properties = props
                elementStack[elementStack.count - 1] = parent
            }
            
        case "rect":
            if let key = attributes["key"], key == "frame",
               let x = attributes["x"].flatMap(Double.init),
               let y = attributes["y"].flatMap(Double.init),
               let w = attributes["width"].flatMap(Double.init),
               let h = attributes["height"].flatMap(Double.init) {
                if var parent = elementStack.last {
                    parent.frame = CGRect(x: x, y: y, width: w, height: h)
                    elementStack[elementStack.count - 1] = parent
                }
            }
            
        case "autoresizingMask":
            if var parent = elementStack.last {
                var mask = AutoresizingMask()
                mask.flexibleWidth = attributes["widthSizable"] == "YES"
                mask.flexibleHeight = attributes["heightSizable"] == "YES"
                mask.flexibleLeftMargin = attributes["flexibleMinX"] == "YES"
                mask.flexibleRightMargin = attributes["flexibleMaxX"] == "YES"
                mask.flexibleTopMargin = attributes["flexibleMinY"] == "YES"
                mask.flexibleBottomMargin = attributes["flexibleMaxY"] == "YES"
                parent.autoresizingMask = mask
                elementStack[elementStack.count - 1] = parent
            }
            
        case "tableViewCellContentView":
            let element = createUIElement(type: .view, attributes: attributes)
            elementStack.append(element)
            
        case "prototypeCells", "tableViewCell", "collectionViewCell",
             "tableViewSection", "collectionViewFlowLayout":
            // Track these as custom views
            let element = createUIElement(type: .customView, attributes: attributes)
            elementStack.append(element)
            
        default:
            let uiType = UIElementType(from: elementName)
            if uiType != .unknown || isViewControllerType(elementName) {
                let type = isViewControllerType(elementName) ? viewControllerType(elementName) : uiType
                let element = createUIElement(type: type, attributes: attributes)
                elementStack.append(element)
            }
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
        switch elementName {
        case "scene":
            currentSceneId = nil
            
        case "subviews":
            inSubviews = false
            
        case "constraints":
            inConstraints = false
            
        case "connections":
            inConnections = false
            
        case "resources":
            inResources = false
            
        case "namedColor":
            parsingColorResource = false
            currentColorName = nil
            
        case "prototypeCells", "tableViewCell", "collectionViewCell",
             "tableViewSection", "collectionViewFlowLayout",
             "tableViewCellContentView":
            if let completed = elementStack.popLast() {
                if var parent = elementStack.last {
                    parent.children.append(completed)
                    elementStack[elementStack.count - 1] = parent
                } else {
                    rootElements.append(completed)
                }
            }
            
        default:
            let uiType = UIElementType(from: elementName)
            if uiType != .unknown || isViewControllerType(elementName) {
                if let completed = elementStack.popLast() {
                    if isViewControllerType(elementName) {
                        // This is a top-level VC -> create a scene
                        let isInitial = completed.elementId == initialViewControllerId
                        let scene = ParsedScene(
                            sceneId: currentSceneId ?? completed.elementId,
                            viewController: completed,
                            isInitial: isInitial
                        )
                        scenes.append(scene)
                    } else if var parent = elementStack.last {
                        parent.children.append(completed)
                        elementStack[elementStack.count - 1] = parent
                    } else {
                        rootElements.append(completed)
                    }
                }
            }
        }
    }
    
    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        parsingErrors.append(parseError.localizedDescription)
    }
}

// MARK: - Helpers
extension StoryboardParser {
    
    private func createUIElement(type: UIElementType, attributes: [String: String]) -> ParsedUIElement {
        var properties: [String: String] = [:]
        
        // Common attributes
        for (key, value) in attributes {
            switch key {
            case "text": properties["text"] = value
            case "placeholder": properties["placeholder"] = value
            case "title": properties["title"] = value
            case "image": properties["imageName"] = value
            case "systemItem": properties["systemItem"] = value
            case "opaque": properties["opaque"] = value
            case "contentMode": properties["contentMode"] = value
            case "horizontalHuggingPriority": properties["horizontalHugging"] = value
            case "verticalHuggingPriority": properties["verticalHugging"] = value
            case "translatesAutoresizingMaskIntoConstraints": properties["translatesAutoresizing"] = value
            case "numberOfLines": properties["numberOfLines"] = value
            case "lineBreakMode": properties["lineBreakMode"] = value
            case "textAlignment": properties["textAlignment"] = value
            case "adjustsFontSizeToFitWidth": properties["adjustsFontSize"] = value
            case "minimumScaleFactor": properties["minimumScaleFactor"] = value
            case "isSecureTextEntry": properties["isSecure"] = value
            case "borderStyle": properties["borderStyle"] = value
            case "buttonType": properties["buttonType"] = value
            case "selected": properties["selected"] = value
            case "on": properties["isOn"] = value
            case "value": properties["value"] = value
            case "minimumValue": properties["minValue"] = value
            case "maximumValue": properties["maxValue"] = value
            case "hidden": properties["hidden"] = value
            case "alpha": properties["alpha"] = value
            case "tag": properties["tag"] = value
            case "userInteractionEnabled": properties["userInteractionEnabled"] = value
            case "clipsSubviews": properties["clipsToBounds"] = value
            case "axis": properties["axis"] = value
            case "distribution": properties["distribution"] = value
            case "alignment": properties["alignment"] = value
            case "spacing": properties["spacing"] = value
            case "cornerRadius": properties["cornerRadius"] = value
            case "style": properties["style"] = value
            case "separatorStyle": properties["separatorStyle"] = value
            case "rowHeight": properties["rowHeight"] = value
            case "sectionHeaderHeight": properties["sectionHeaderHeight"] = value
            case "sectionFooterHeight": properties["sectionFooterHeight"] = value
            case "keyboardType": properties["keyboardType"] = value
            case "returnKeyType": properties["returnKeyType"] = value
            case "autocapitalizationType": properties["autocapitalization"] = value
            case "autocorrectionType": properties["autocorrection"] = value
            default: break
            }
        }
        
        return ParsedUIElement(
            type: type,
            elementId: attributes["id"] ?? UUID().uuidString,
            properties: properties,
            children: [],
            constraints: [],
            connections: [],
            customClass: attributes["customClass"],
            customModule: attributes["customModule"]
        )
    }
    
    private func parseConstraint(from attributes: [String: String]) -> ParsedConstraint {
        ParsedConstraint(
            firstItem: attributes["firstItem"],
            firstAttribute: attributes["firstAttribute"] ?? "",
            secondItem: attributes["secondItem"],
            secondAttribute: attributes["secondAttribute"],
            relation: attributes["relation"] ?? "equal",
            constant: Double(attributes["constant"] ?? "0") ?? 0,
            multiplier: attributes["multiplier"],
            priority: Int(attributes["priority"] ?? "1000") ?? 1000
        )
    }
    
    private func parseConnection(kind: String, from attributes: [String: String]) -> ParsedConnection {
        ParsedConnection(
            kind: kind,
            property: attributes["property"],
            destination: attributes["destination"],
            selector: attributes["selector"] ?? attributes["action"],
            eventType: attributes["eventType"]
        )
    }
    
    private func handleColorElement(attributes: [String: String]) {
        guard var parent = elementStack.last else { return }
        let key = attributes["key"] ?? "backgroundColor"
        var colorValue: String?
        
        if let systemColor = attributes["systemColor"] {
            colorValue = mapSystemColor(systemColor)
        } else if let colorSpace = attributes["colorSpace"],
                  let red = attributes["red"],
                  let green = attributes["green"],
                  let blue = attributes["blue"],
                  let alpha = attributes["alpha"] {
            let r = Double(red) ?? 0
            let g = Double(green) ?? 0
            let b = Double(blue) ?? 0
            let a = Double(alpha) ?? 1
            if colorSpace == "calibratedWhite" || colorSpace == "custom" {
                colorValue = "Color(red: \(String(format: "%.3f", r)), green: \(String(format: "%.3f", g)), blue: \(String(format: "%.3f", b)), opacity: \(String(format: "%.3f", a)))"
            } else {
                colorValue = "Color(red: \(String(format: "%.3f", r)), green: \(String(format: "%.3f", g)), blue: \(String(format: "%.3f", b)), opacity: \(String(format: "%.3f", a)))"
            }
        } else if let white = attributes["white"], let alpha = attributes["alpha"] {
            let w = Double(white) ?? 0
            let a = Double(alpha) ?? 1
            colorValue = "Color(white: \(String(format: "%.3f", w)), opacity: \(String(format: "%.3f", a)))"
        } else if let name = attributes["name"] {
            colorValue = "Color(\"\(name)\")"
        }
        
        if let colorValue = colorValue {
            parent.properties[key] = colorValue
            elementStack[elementStack.count - 1] = parent
        }
    }
    
    private func mapSystemColor(_ name: String) -> String {
        let mapping: [String: String] = [
            "systemBackgroundColor": "Color(.systemBackground)",
            "systemGroupedBackgroundColor": "Color(.systemGroupedBackground)",
            "labelColor": "Color(.label)",
            "secondaryLabelColor": "Color(.secondaryLabel)",
            "tertiaryLabelColor": "Color(.tertiaryLabel)",
            "quaternaryLabelColor": "Color(.quaternaryLabel)",
            "systemRedColor": ".red",
            "systemBlueColor": ".blue",
            "systemGreenColor": ".green",
            "systemOrangeColor": ".orange",
            "systemYellowColor": ".yellow",
            "systemPurpleColor": ".purple",
            "systemPinkColor": ".pink",
            "systemGrayColor": ".gray",
            "systemTealColor": ".teal",
            "systemIndigoColor": ".indigo",
            "separatorColor": "Color(.separator)",
            "opaqueSeparatorColor": "Color(.opaqueSeparator)",
            "linkColor": "Color(.link)",
            "placeholderTextColor": "Color(.placeholderText)",
            "systemFillColor": "Color(.systemFill)",
            "secondarySystemFillColor": "Color(.secondarySystemFill)",
            "tertiarySystemFillColor": "Color(.tertiarySystemFill)",
            "quaternarySystemFillColor": "Color(.quaternarySystemFill)",
            "secondarySystemBackgroundColor": "Color(.secondarySystemBackground)",
            "tertiarySystemBackgroundColor": "Color(.tertiarySystemBackground)",
            "secondarySystemGroupedBackgroundColor": "Color(.secondarySystemGroupedBackground)",
            "tertiarySystemGroupedBackgroundColor": "Color(.tertiarySystemGroupedBackground)"
        ]
        return mapping[name] ?? "Color(.\(name.replacingOccurrences(of: "Color", with: "")))"
    }
    
    private func isViewControllerType(_ name: String) -> Bool {
        name.hasSuffix("Controller") || name == "viewController" ||
        name == "navigationController" || name == "tabBarController" ||
        name == "tableViewController" || name == "collectionViewController" ||
        name == "splitViewController" || name == "pageViewController"
    }
    
    private func viewControllerType(_ name: String) -> UIElementType {
        switch name {
        case "viewController": return .viewController
        case "navigationController": return .navigationController
        case "tabBarController": return .tabBarController
        case "tableViewController": return .tableViewController
        case "collectionViewController": return .collectionViewController
        default: return .viewController
        }
    }
}

enum ConversionError: LocalizedError {
    case parsingFailed(String)
    case generationFailed(String)
    case fileNotFound(String)
    case invalidFileType
    
    var errorDescription: String? {
        switch self {
        case .parsingFailed(let msg): return "XML Parsing failed: \(msg)"
        case .generationFailed(let msg): return "Code generation failed: \(msg)"
        case .fileNotFound(let path): return "File not found: \(path)"
        case .invalidFileType: return "Invalid file type. Only .storyboard and .xib files are supported."
        }
    }
}

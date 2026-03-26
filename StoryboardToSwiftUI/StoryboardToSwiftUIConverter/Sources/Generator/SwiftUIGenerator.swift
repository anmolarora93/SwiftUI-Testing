import Foundation

/// Generates SwiftUI code from parsed storyboard/xib documents.
final class SwiftUIGenerator {
    
    private var indentLevel = 0
    private var warnings: [String] = []
    private var missedElements: [String] = []
    private var totalElements = 0
    private var convertedElements = 0
    
    private var indent: String {
        String(repeating: "    ", count: indentLevel)
    }
    
    /// Generate SwiftUI code from a parsed document
    func generate(from document: ParsedDocument, viewName: String) -> ConversionResult {
        // Reset tracking
        warnings = []
        missedElements = []
        totalElements = 0
        convertedElements = 0
        indentLevel = 0
        
        var code = ""
        
        switch document.type {
        case .storyboard:
            code = generateFromStoryboard(document, viewName: viewName)
        case .xib:
            code = generateFromXIB(document, viewName: viewName)
        case .unknown:
            return ConversionResult(
                sourceFile: viewName,
                outputFile: viewName + "View.swift",
                outputURL: URL(fileURLWithPath: "/tmp"),
                success: false,
                confidenceLevel: 0,
                generatedCode: "",
                warnings: ["Unknown file type"],
                errors: ["Cannot process unknown file type"],
                missedElements: []
            )
        }
        
        let confidence = totalElements > 0 ? Double(convertedElements) / Double(totalElements) : 0.5
        
        return ConversionResult(
            sourceFile: viewName,
            outputFile: viewName + "View.swift",
            outputURL: URL(fileURLWithPath: "/tmp"),
            success: true,
            confidenceLevel: min(confidence, 0.95), // Cap at 95% since auto-conversion is never perfect
            generatedCode: code,
            warnings: warnings,
            errors: [],
            missedElements: missedElements
        )
    }
    
    // MARK: - Storyboard Generation
    
    private func generateFromStoryboard(_ document: ParsedDocument, viewName: String) -> String {
        var code = generateHeader(viewName: viewName, fileType: .storyboard)
        
        if document.scenes.count == 1 {
            // Single scene -> single view
            let scene = document.scenes[0]
            code += generateViewStruct(for: scene.viewController, name: viewName)
        } else if document.scenes.count > 1 {
            // Multiple scenes -> generate each as a separate struct
            code += "// MARK: - Navigation Note\n"
            code += "// ⚠️ This storyboard contained \(document.scenes.count) scenes.\n"
            code += "// Each scene has been converted to a separate SwiftUI view.\n"
            code += "// Navigation (segues) need to be manually implemented using NavigationStack/NavigationLink.\n\n"
            
            warnings.append("Multiple scenes detected. Navigation/segues must be manually implemented.")
            
            for (index, scene) in document.scenes.enumerated() {
                let sceneName = scene.viewController.customClass?.replacingOccurrences(of: "ViewController", with: "") ??
                    "\(viewName)Scene\(index + 1)"
                code += generateViewStruct(for: scene.viewController, name: sceneName)
                code += "\n"
            }
        }
        
        code += generatePreview(viewName: viewName)
        return code
    }
    
    // MARK: - XIB Generation
    
    private func generateFromXIB(_ document: ParsedDocument, viewName: String) -> String {
        var code = generateHeader(viewName: viewName, fileType: .xib)
        
        if let rootView = document.rootElements.first {
            code += generateViewStruct(for: rootView, name: viewName)
        } else if let firstScene = document.scenes.first {
            code += generateViewStruct(for: firstScene.viewController, name: viewName)
        } else {
            code += "struct \(viewName)View: View {\n"
            code += "    var body: some View {\n"
            code += "        // ⚠️ Could not parse any root elements from the XIB file.\n"
            code += "        Text(\"Empty View\")\n"
            code += "    }\n"
            code += "}\n"
            warnings.append("No root elements found in XIB file.")
        }
        
        code += generatePreview(viewName: viewName)
        return code
    }
    
    // MARK: - View Struct Generation
    
    private func generateViewStruct(for element: ParsedUIElement, name: String) -> String {
        var code = ""
        let structName = sanitizeTypeName(name)
        
        // Generate @State properties for interactive elements
        let stateProperties = collectStateProperties(from: element)
        
        code += "struct \(structName)View: View {\n"
        indentLevel = 1
        
        // Add state properties
        for prop in stateProperties {
            code += "\(indent)@State private var \(prop.name): \(prop.type) = \(prop.defaultValue)\n"
        }
        if !stateProperties.isEmpty {
            code += "\n"
        }
        
        // Generate body
        code += "\(indent)var body: some View {\n"
        indentLevel = 2
        
        code += generateElement(element)
        
        indentLevel = 1
        code += "\(indent)}\n"
        
        indentLevel = 0
        code += "}\n\n"
        
        return code
    }
    
    // MARK: - Element Generation
    
    private func generateElement(_ element: ParsedUIElement) -> String {
        totalElements += 1
        
        switch element.type {
        case .viewController, .navigationController, .tabBarController,
             .tableViewController, .collectionViewController:
            return generateViewController(element)
        case .view, .customView:
            return generateView(element)
        case .label:
            return generateLabel(element)
        case .button:
            return generateButton(element)
        case .textField:
            return generateTextField(element)
        case .textView:
            return generateTextView(element)
        case .imageView:
            return generateImageView(element)
        case .scrollView:
            return generateScrollView(element)
        case .tableView:
            return generateTableView(element)
        case .collectionView:
            return generateCollectionView(element)
        case .stackView:
            return generateStackView(element)
        case .segmentedControl:
            return generateSegmentedControl(element)
        case .slider:
            return generateSlider(element)
        case .switchControl:
            return generateSwitch(element)
        case .activityIndicator:
            return generateActivityIndicator(element)
        case .progressView:
            return generateProgressView(element)
        case .datePicker:
            return generateDatePicker(element)
        case .searchBar:
            return generateSearchBar(element)
        case .mapView:
            return generateMapView(element)
        case .webView:
            return generateWebView(element)
        case .toolbar, .navigationBar, .tabBar:
            return generateBarElement(element)
        case .pageControl:
            return generatePageControl(element)
        case .stepper:
            return generateStepper(element)
        case .pickerView:
            return generatePickerView(element)
        case .visualEffectView:
            return generateVisualEffectView(element)
        case .containerView:
            return generateContainerView(element)
        case .unknown:
            missedElements.append("Unknown element type with ID: \(element.elementId)")
            return "\(indent)// ⚠️ MISSED: Unknown UI element (ID: \(element.elementId))\n" +
                   "\(indent)// Original element could not be identified. Manual conversion required.\n" +
                   "\(indent)EmptyView() // Placeholder for unknown element\n"
        }
    }
    
    private func generateViewController(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        switch element.type {
        case .navigationController:
            code += "\(indent)NavigationStack {\n"
            indentLevel += 1
            if let childVC = element.children.first {
                code += generateElement(childVC)
            }
            indentLevel -= 1
            code += "\(indent)}\n"
            
        case .tabBarController:
            code += "\(indent)TabView {\n"
            indentLevel += 1
            for child in element.children {
                code += "\(indent)// Tab item\n"
                code += generateElement(child)
                code += "\(indent)    .tabItem {\n"
                let title = child.properties["title"] ?? "Tab"
                code += "\(indent)        Label(\"\(title)\", systemImage: \"star\")\n"
                code += "\(indent)    }\n"
            }
            indentLevel -= 1
            code += "\(indent)}\n"
            
        case .tableViewController:
            code += "\(indent)List {\n"
            indentLevel += 1
            for child in element.children {
                code += generateElement(child)
            }
            indentLevel -= 1
            code += "\(indent)}\n"
            
        default:
            // Regular view controller - just render its view children
            if element.children.isEmpty {
                // Check if it has a view property via subviews
                code += "\(indent)VStack {\n"
                indentLevel += 1
                code += "\(indent)// ⚠️ Empty view controller. Add your content here.\n"
                code += "\(indent)Text(\"Content\")\n"
                indentLevel -= 1
                code += "\(indent)}\n"
            } else {
                for child in element.children {
                    code += generateElement(child)
                }
            }
        }
        
        // Apply navigation title if present
        if let title = element.properties["title"] {
            code += "\(indent).navigationTitle(\"\(title)\")\n"
        }
        
        return code
    }
    
    private func generateView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        if element.children.isEmpty {
            // Empty view with possible background color
            if let bg = element.properties["backgroundColor"] {
                code += "\(indent)Color(\(bg))\n"
            } else {
                code += "\(indent)Spacer()\n"
            }
        } else if element.children.count == 1 {
            code += generateElement(element.children[0])
        } else {
            // Use VStack by default for multiple children
            code += "\(indent)VStack {\n"
            indentLevel += 1
            for child in element.children {
                code += generateElement(child)
            }
            indentLevel -= 1
            code += "\(indent)}\n"
        }
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateLabel(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let text = element.properties["text"] ?? "Label"
        
        code += "\(indent)Text(\"\(escapeString(text))\")\n"
        
        // Font
        code += applyFont(element)
        
        // Text alignment
        if let alignment = element.properties["textAlignment"] {
            switch alignment {
            case "center": code += "\(indent)    .multilineTextAlignment(.center)\n"
            case "right": code += "\(indent)    .multilineTextAlignment(.trailing)\n"
            case "left": code += "\(indent)    .multilineTextAlignment(.leading)\n"
            default: break
            }
        }
        
        // Number of lines
        if let lines = element.properties["numberOfLines"], let lineCount = Int(lines), lineCount != 1 {
            if lineCount == 0 {
                // 0 means unlimited
            } else {
                code += "\(indent)    .lineLimit(\(lineCount))\n"
            }
        }
        
        // Text color
        if let color = element.properties["textColor"] {
            code += "\(indent)    .foregroundColor(\(color))\n"
        }
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateButton(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let title = element.properties["buttonTitle_normal"] ?? element.properties["title"] ?? "Button"
        let imageName = element.properties["buttonImage_normal"]
        
        code += "\(indent)Button(action: {\n"
        code += "\(indent)    // TODO: Implement button action\n"
        
        // Add any action selector as comment
        if let action = element.connections.first(where: { $0.kind == "action" }) {
            code += "\(indent)    // Original action: \(action.selector ?? "unknown")\n"
        }
        
        code += "\(indent)}) {\n"
        indentLevel += 1
        
        if let img = imageName {
            if title.isEmpty || element.properties["buttonTitle_normal"] == nil {
                code += "\(indent)Image(systemName: \"\(img)\")\n"
            } else {
                code += "\(indent)HStack {\n"
                code += "\(indent)    Image(systemName: \"\(img)\")\n"
                code += "\(indent)    Text(\"\(escapeString(title))\")\n"
                code += "\(indent)}\n"
            }
        } else {
            code += "\(indent)Text(\"\(escapeString(title))\")\n"
        }
        
        indentLevel -= 1
        code += "\(indent)}\n"
        
        code += applyFont(element)
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateTextField(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let placeholder = element.properties["placeholder"] ?? "Enter text"
        let isSecure = element.properties["isSecure"] == "YES"
        let _ = "textField_\(element.elementId.prefix(6))"
        
        if isSecure {
            code += "\(indent)SecureField(\"\(escapeString(placeholder))\", text: .constant(\"\"))\n"
            code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        } else {
            code += "\(indent)TextField(\"\(escapeString(placeholder))\", text: .constant(\"\"))\n"
            code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        }
        
        // Border style
        if let borderStyle = element.properties["borderStyle"] {
            switch borderStyle {
            case "roundedRect": code += "\(indent)    .textFieldStyle(.roundedBorder)\n"
            case "none": code += "\(indent)    .textFieldStyle(.plain)\n"
            default: break
            }
        }
        
        // Keyboard type
        if let keyboard = element.properties["keyboardType"] {
            switch keyboard {
            case "emailAddress": code += "\(indent)    .keyboardType(.emailAddress)\n"
            case "numberPad": code += "\(indent)    .keyboardType(.numberPad)\n"
            case "phonePad": code += "\(indent)    .keyboardType(.phonePad)\n"
            case "URL": code += "\(indent)    .keyboardType(.URL)\n"
            case "decimalPad": code += "\(indent)    .keyboardType(.decimalPad)\n"
            default: break
            }
        }
        
        // Autocapitalization
        if let autocap = element.properties["autocapitalization"] {
            switch autocap {
            case "none": code += "\(indent)    .textInputAutocapitalization(.never)\n"
            case "words": code += "\(indent)    .textInputAutocapitalization(.words)\n"
            case "sentences": code += "\(indent)    .textInputAutocapitalization(.sentences)\n"
            case "allCharacters": code += "\(indent)    .textInputAutocapitalization(.characters)\n"
            default: break
            }
        }
        
        code += applyFont(element)
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateTextView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let text = element.properties["text"] ?? ""
        
        code += "\(indent)TextEditor(text: .constant(\"\(escapeString(text))\"))\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        
        code += applyFont(element)
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateImageView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        if let imageName = element.properties["imageName"] {
            // Check if it's a system image
            if imageName.hasPrefix("SF:") || imageName.contains(".") {
                code += "\(indent)Image(systemName: \"\(imageName)\")\n"
            } else {
                code += "\(indent)Image(\"\(imageName)\")\n"
            }
        } else {
            code += "\(indent)Image(systemName: \"photo\")\n"
            code += "\(indent)    // ⚠️ No image name found. Replace with your actual image.\n"
        }
        
        code += "\(indent)    .resizable()\n"
        
        // Content mode
        if let contentMode = element.properties["contentMode"] {
            switch contentMode {
            case "scaleAspectFit": code += "\(indent)    .aspectRatio(contentMode: .fit)\n"
            case "scaleAspectFill": code += "\(indent)    .aspectRatio(contentMode: .fill)\n"
            case "scaleToFill": code += "\(indent)    .scaledToFill()\n"
            default: code += "\(indent)    .aspectRatio(contentMode: .fit)\n"
            }
        } else {
            code += "\(indent)    .aspectRatio(contentMode: .fit)\n"
        }
        
        if element.properties["clipsToBounds"] == "YES" {
            code += "\(indent)    .clipped()\n"
        }
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateScrollView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)ScrollView {\n"
        indentLevel += 1
        
        if element.children.isEmpty {
            code += "\(indent)// ⚠️ ScrollView content was empty\n"
            code += "\(indent)EmptyView()\n"
        } else {
            code += "\(indent)VStack {\n"
            indentLevel += 1
            for child in element.children {
                code += generateElement(child)
            }
            indentLevel -= 1
            code += "\(indent)}\n"
        }
        
        indentLevel -= 1
        code += "\(indent)}\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateTableView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)List {\n"
        indentLevel += 1
        
        if element.children.isEmpty {
            code += "\(indent)// TODO: Add list content\n"
            code += "\(indent)// ⚠️ UITableView requires manual conversion of data source/delegate patterns\n"
            code += "\(indent)Text(\"Row item\")\n"
        } else {
            code += "\(indent)// ⚠️ PARTIALLY CONVERTED: UITableView prototype cells detected.\n"
            code += "\(indent)// You need to implement your data model and ForEach loop.\n"
            for child in element.children {
                code += generateElement(child)
            }
        }
        
        indentLevel -= 1
        code += "\(indent)}\n"
        
        if let style = element.properties["style"] {
            switch style {
            case "grouped": code += "\(indent).listStyle(.grouped)\n"
            case "insetGrouped": code += "\(indent).listStyle(.insetGrouped)\n"
            case "plain": code += "\(indent).listStyle(.plain)\n"
            default: break
            }
        }
        
        warnings.append("UITableView converted to List. Data source and delegate patterns need manual implementation.")
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateCollectionView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ PARTIALLY CONVERTED: UICollectionView -> LazyVGrid\n"
        code += "\(indent)// Manual adjustment of grid layout and data binding required.\n"
        code += "\(indent)ScrollView {\n"
        indentLevel += 1
        code += "\(indent)LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {\n"
        indentLevel += 1
        
        if element.children.isEmpty {
            code += "\(indent)// TODO: Add collection view items\n"
            code += "\(indent)ForEach(0..<10, id: \\.self) { index in\n"
            code += "\(indent)    Text(\"Item \\(index)\")\n"
            code += "\(indent)}\n"
        } else {
            for child in element.children {
                code += generateElement(child)
            }
        }
        
        indentLevel -= 1
        code += "\(indent)}\n"
        indentLevel -= 1
        code += "\(indent)}\n"
        
        warnings.append("UICollectionView converted to LazyVGrid. Layout and data binding need manual implementation.")
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateStackView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        let axis = element.properties["axis"] ?? "vertical"
        let spacing = element.properties["spacing"]
        let alignment = element.properties["alignment"]
        
        let isHorizontal = axis == "horizontal"
        let stackType = isHorizontal ? "HStack" : "VStack"
        
        var params: [String] = []
        if let alignVal = alignment {
            let swiftUIAlignment = mapStackAlignment(alignVal, isHorizontal: isHorizontal)
            if !swiftUIAlignment.isEmpty {
                params.append("alignment: \(swiftUIAlignment)")
            }
        }
        if let spacingVal = spacing {
            params.append("spacing: \(spacingVal)")
        }
        
        let paramString = params.isEmpty ? "" : "(\(params.joined(separator: ", ")))"
        
        code += "\(indent)\(stackType)\(paramString) {\n"
        indentLevel += 1
        
        if element.children.isEmpty {
            code += "\(indent)// Empty stack view\n"
            code += "\(indent)EmptyView()\n"
        } else {
            for child in element.children {
                code += generateElement(child)
            }
        }
        
        indentLevel -= 1
        code += "\(indent)}\n"
        
        // Distribution
        if let dist = element.properties["distribution"] {
            switch dist {
            case "fillEqually":
                code += "\(indent)// ⚠️ .fillEqually distribution: Consider using equal frame sizes\n"
            case "equalSpacing":
                code += "\(indent)// ⚠️ .equalSpacing distribution: Spacer() elements may be needed\n"
            case "equalCentering":
                code += "\(indent)// ⚠️ .equalCentering distribution: Manual spacing adjustment may be needed\n"
            default: break
            }
        }
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateSegmentedControl(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)Picker(\"\", selection: .constant(0)) {\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        
        // Try to find segments
        if element.children.isEmpty {
            code += "\(indent)    Text(\"Option 1\").tag(0)\n"
            code += "\(indent)    Text(\"Option 2\").tag(1)\n"
        } else {
            for (index, child) in element.children.enumerated() {
                let title = child.properties["title"] ?? "Option \(index + 1)"
                code += "\(indent)    Text(\"\(title)\").tag(\(index))\n"
            }
        }
        
        code += "\(indent)}\n"
        code += "\(indent).pickerStyle(.segmented)\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateSlider(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let minVal = element.properties["minValue"] ?? "0"
        let maxVal = element.properties["maxValue"] ?? "1"
        let value = element.properties["value"] ?? "0.5"
        
        code += "\(indent)Slider(value: .constant(\(value)), in: \(minVal)...\(maxVal))\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateSwitch(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let isOn = element.properties["isOn"] == "YES"
        
        code += "\(indent)Toggle(isOn: .constant(\(isOn)))\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        code += "\(indent)    { EmptyView() }\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateActivityIndicator(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)ProgressView()\n"
        code += "\(indent)    .progressViewStyle(.circular)\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateProgressView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let value = element.properties["value"] ?? "0.5"
        
        code += "\(indent)ProgressView(value: \(value))\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateDatePicker(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)DatePicker(\"Date\", selection: .constant(Date()))\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateSearchBar(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let placeholder = element.properties["placeholder"] ?? "Search"
        
        code += "\(indent)// ⚠️ UISearchBar -> Use .searchable() modifier on a parent NavigationStack\n"
        code += "\(indent)TextField(\"\(escapeString(placeholder))\", text: .constant(\"\"))\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding and use .searchable() modifier\n"
        code += "\(indent)    .textFieldStyle(.roundedBorder)\n"
        
        warnings.append("UISearchBar should use .searchable() modifier on NavigationStack instead of TextField.")
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateMapView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ MKMapView requires importing MapKit\n"
        code += "\(indent)// import MapKit\n"
        code += "\(indent)Map() // Requires iOS 17+ or use Map(coordinateRegion:) for older versions\n"
        
        missedElements.append("MKMapView: Full map configuration needs manual implementation with MapKit.")
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateWebView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ WKWebView has no direct SwiftUI equivalent.\n"
        code += "\(indent)// You need to create a UIViewRepresentable wrapper.\n"
        code += "\(indent)// See: https://developer.apple.com/documentation/swiftui/uiviewrepresentable\n"
        code += "\(indent)Text(\"WebView Placeholder\")\n"
        code += "\(indent)    .frame(maxWidth: .infinity, maxHeight: .infinity)\n"
        code += "\(indent)    .background(Color.gray.opacity(0.2))\n"
        
        missedElements.append("WKWebView: Requires UIViewRepresentable wrapper. No direct SwiftUI equivalent.")
        warnings.append("WKWebView detected. Create a UIViewRepresentable wrapper for WebKit integration.")
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateBarElement(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        switch element.type {
        case .toolbar:
            code += "\(indent)// ⚠️ UIToolbar: Use .toolbar { } modifier on a parent view\n"
            missedElements.append("UIToolbar: Apply .toolbar { ToolbarItem(...) } modifier to parent view.")
        case .navigationBar:
            code += "\(indent)// ⚠️ UINavigationBar: Use NavigationStack and .navigationTitle() / .toolbar { }\n"
            missedElements.append("UINavigationBar: Use NavigationStack with .navigationTitle() and .toolbar { }.")
        case .tabBar:
            code += "\(indent)// ⚠️ UITabBar: Use TabView { } with .tabItem { } modifiers\n"
            missedElements.append("UITabBar: Use TabView with .tabItem modifiers.")
        default: break
        }
        
        code += "\(indent)EmptyView() // Replace with appropriate SwiftUI equivalent\n"
        
        return code
    }
    
    private func generatePageControl(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ UIPageControl: Use TabView with .tabViewStyle(.page)\n"
        code += "\(indent)TabView {\n"
        code += "\(indent)    // Add your pages here\n"
        code += "\(indent)    Text(\"Page 1\")\n"
        code += "\(indent)    Text(\"Page 2\")\n"
        code += "\(indent)}\n"
        code += "\(indent).tabViewStyle(.page)\n"
        
        return code
    }
    
    private func generateStepper(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        let value = element.properties["value"] ?? "0"
        let minVal = element.properties["minValue"] ?? "0"
        let maxVal = element.properties["maxValue"] ?? "10"
        
        code += "\(indent)Stepper(value: .constant(\(value)), in: \(minVal)...\(maxVal)) {\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        code += "\(indent)    Text(\"Value\")\n"
        code += "\(indent)}\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generatePickerView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)Picker(\"Select\", selection: .constant(0)) {\n"
        code += "\(indent)    // TODO: Replace .constant with a @State binding\n"
        code += "\(indent)    // Add your picker options here\n"
        code += "\(indent)    Text(\"Option 1\").tag(0)\n"
        code += "\(indent)    Text(\"Option 2\").tag(1)\n"
        code += "\(indent)}\n"
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateVisualEffectView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ UIVisualEffectView: Use .background(.ultraThinMaterial) or similar\n"
        
        if element.children.isEmpty {
            code += "\(indent)Rectangle()\n"
            code += "\(indent)    .fill(.ultraThinMaterial)\n"
        } else {
            code += "\(indent)ZStack {\n"
            indentLevel += 1
            for child in element.children {
                code += generateElement(child)
            }
            indentLevel -= 1
            code += "\(indent)}\n"
            code += "\(indent).background(.ultraThinMaterial)\n"
        }
        
        code += applyCommonModifiers(element)
        
        return code
    }
    
    private func generateContainerView(_ element: ParsedUIElement) -> String {
        convertedElements += 1
        var code = ""
        
        code += "\(indent)// ⚠️ Container View: Embedded view controller reference.\n"
        code += "\(indent)// Replace with the actual SwiftUI view that was embedded.\n"
        code += "\(indent)// Original container view ID: \(element.elementId)\n"
        code += "\(indent)EmptyView() // Replace with embedded view\n"
        
        missedElements.append("Container View (ID: \(element.elementId)): Replace with the actual embedded SwiftUI view.")
        
        return code
    }
    
    // MARK: - Modifiers
    
    private func applyCommonModifiers(_ element: ParsedUIElement) -> String {
        var code = ""
        
        // Background color
        if let bg = element.properties["backgroundColor"] {
            code += "\(indent)    .background(\(bg))\n"
        }
        
        // Corner radius
        if let radius = element.properties["cornerRadius"], let r = Double(radius), r > 0 {
            code += "\(indent)    .cornerRadius(\(radius))\n"
        }
        
        // Hidden
        if element.properties["hidden"] == "YES" {
            code += "\(indent)    .hidden()\n"
        }
        
        // Alpha / Opacity
        if let alpha = element.properties["alpha"], let a = Double(alpha), a < 1.0 {
            code += "\(indent)    .opacity(\(alpha))\n"
        }
        
        // User interaction disabled
        if element.properties["userInteractionEnabled"] == "NO" {
            code += "\(indent)    .disabled(true)\n"
        }
        
        // Clips to bounds
        if element.properties["clipsToBounds"] == "YES" {
            code += "\(indent)    .clipped()\n"
        }
        
        // Frame from constraints (simplified)
        if let frame = element.frame {
            if frame.width > 0 && frame.height > 0 {
                // Only apply frame if it seems intentional (not auto-layout)
                if element.constraints.isEmpty && element.properties["translatesAutoresizing"] != "NO" {
                    code += "\(indent)    .frame(width: \(Int(frame.width)), height: \(Int(frame.height)))\n"
                }
            }
        }
        
        // Tag as accessibility identifier
        if let tag = element.properties["tag"], tag != "0" {
            code += "\(indent)    .tag(\(tag))\n"
        }
        
        return code
    }
    
    private func applyFont(_ element: ParsedUIElement) -> String {
        var code = ""
        
        if let fontType = element.properties["fontType"] {
            switch fontType {
            case "system":
                if let size = element.properties["fontSize"] {
                    let style = element.properties["fontStyle"]
                    if style == "bold" || style == "UICTFontTextStyleHeadline" {
                        code += "\(indent)    .font(.system(size: \(size), weight: .bold))\n"
                    } else if style == "italic" {
                        code += "\(indent)    .font(.system(size: \(size)).italic())\n"
                    } else {
                        code += "\(indent)    .font(.system(size: \(size)))\n"
                    }
                }
            case "UICTFontTextStyleBody": code += "\(indent)    .font(.body)\n"
            case "UICTFontTextStyleHeadline": code += "\(indent)    .font(.headline)\n"
            case "UICTFontTextStyleSubhead": code += "\(indent)    .font(.subheadline)\n"
            case "UICTFontTextStyleFootnote": code += "\(indent)    .font(.footnote)\n"
            case "UICTFontTextStyleCaption1": code += "\(indent)    .font(.caption)\n"
            case "UICTFontTextStyleCaption2": code += "\(indent)    .font(.caption2)\n"
            case "UICTFontTextStyleTitle1": code += "\(indent)    .font(.title)\n"
            case "UICTFontTextStyleTitle2": code += "\(indent)    .font(.title2)\n"
            case "UICTFontTextStyleTitle3": code += "\(indent)    .font(.title3)\n"
            case "UICTFontTextStyleLargeTitle": code += "\(indent)    .font(.largeTitle)\n"
            case "UICTFontTextStyleCallout": code += "\(indent)    .font(.callout)\n"
            default:
                if let name = element.properties["fontName"], let size = element.properties["fontSize"] {
                    code += "\(indent)    .font(.custom(\"\(name)\", size: \(size)))\n"
                }
            }
        } else if let name = element.properties["fontName"], let size = element.properties["fontSize"] {
            code += "\(indent)    .font(.custom(\"\(name)\", size: \(size)))\n"
        } else if let size = element.properties["fontSize"] {
            code += "\(indent)    .font(.system(size: \(size)))\n"
        }
        
        return code
    }
    
    // MARK: - Utilities
    
    private func generateHeader(viewName: String, fileType: StoryboardFileType) -> String {
        let date = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .none)
        return """
        //
        //  \(viewName)View.swift
        //
        //  Auto-generated from \(fileType.rawValue) by StoryboardToSwiftUI Converter
        //  Generated on: \(date)
        //
        //  ⚠️ IMPORTANT: This is an auto-generated file. Review and adjust as needed.
        //  Some UIKit patterns may not have direct SwiftUI equivalents.
        //
        
        import SwiftUI
        
        
        """
    }
    
    private func generatePreview(viewName: String) -> String {
        let structName = sanitizeTypeName(viewName)
        return """
        
        // MARK: - Preview
        
        #Preview {
            \(structName)View()
        }
        
        """
    }
    
    private func sanitizeTypeName(_ name: String) -> String {
        var sanitized = name
            .replacingOccurrences(of: "ViewController", with: "")
            .replacingOccurrences(of: "Controller", with: "")
            .replacingOccurrences(of: ".storyboard", with: "")
            .replacingOccurrences(of: ".xib", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
        
        // Ensure it starts with uppercase
        if let first = sanitized.first {
            sanitized = first.uppercased() + sanitized.dropFirst()
        }
        
        // Make sure it doesn't end with "View" already (to avoid "ViewView")
        if sanitized.hasSuffix("View") {
            sanitized = String(sanitized.dropLast(4))
        }
        
        return sanitized.isEmpty ? "Generated" : sanitized
    }
    
    private func escapeString(_ str: String) -> String {
        str.replacingOccurrences(of: "\\", with: "\\\\")
           .replacingOccurrences(of: "\"", with: "\\\"")
           .replacingOccurrences(of: "\n", with: "\\n")
    }
    
    private func mapStackAlignment(_ alignment: String, isHorizontal: Bool) -> String {
        if isHorizontal {
            switch alignment {
            case "top": return ".top"
            case "center": return ".center"
            case "bottom": return ".bottom"
            case "firstBaseline": return ".firstTextBaseline"
            case "lastBaseline": return ".lastTextBaseline"
            default: return ""
            }
        } else {
            switch alignment {
            case "leading": return ".leading"
            case "center": return ".center"
            case "trailing": return ".trailing"
            default: return ""
            }
        }
    }
    
    // MARK: - State Property Collection
    
    struct StateProperty {
        let name: String
        let type: String
        let defaultValue: String
    }
    
    private func collectStateProperties(from element: ParsedUIElement) -> [StateProperty] {
        var properties: [StateProperty] = []
        var seen = Set<String>()
        collectStatePropertiesRecursive(element, into: &properties, seen: &seen)
        return properties
    }
    
    private func collectStatePropertiesRecursive(_ element: ParsedUIElement, into properties: inout [StateProperty], seen: inout Set<String>) {
        switch element.type {
        case .textField:
            let name = "textField_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                properties.append(StateProperty(name: name, type: "String", defaultValue: "\"\""))
            }
        case .textView:
            let name = "textView_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                let text = element.properties["text"] ?? ""
                properties.append(StateProperty(name: name, type: "String", defaultValue: "\"\(escapeString(text))\""))
            }
        case .switchControl:
            let name = "toggle_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                let isOn = element.properties["isOn"] == "YES"
                properties.append(StateProperty(name: name, type: "Bool", defaultValue: "\(isOn)"))
            }
        case .slider:
            let name = "slider_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                let value = element.properties["value"] ?? "0.5"
                properties.append(StateProperty(name: name, type: "Double", defaultValue: value))
            }
        case .segmentedControl:
            let name = "segment_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                properties.append(StateProperty(name: name, type: "Int", defaultValue: "0"))
            }
        case .datePicker:
            let name = "date_\(element.elementId.prefix(6))"
            if !seen.contains(name) {
                seen.insert(name)
                properties.append(StateProperty(name: name, type: "Date", defaultValue: "Date()"))
            }
        default:
            break
        }
        
        for child in element.children {
            collectStatePropertiesRecursive(child, into: &properties, seen: &seen)
        }
    }
}

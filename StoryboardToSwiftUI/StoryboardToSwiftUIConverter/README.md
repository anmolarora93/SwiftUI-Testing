# Storyboard to SwiftUI Converter

A native macOS application that parses UIKit Storyboard (`.storyboard`) and XIB (`.xib`) XML files and generates equivalent SwiftUI view code. Each converted file includes a confidence score, inline warning comments for anything that couldn't be fully converted, and `// TODO:` markers where manual wiring is needed.

---

## Table of Contents

1. [How It Works](#how-it-works)
2. [Conversion Modes](#conversion-modes)
3. [What Gets Converted](#what-gets-converted)
4. [Confidence Scoring](#confidence-scoring)
5. [Building & Running](#building--running)
6. [Project Structure](#project-structure)
7. [Limitations](#limitations)

---

## How It Works

The converter follows a three-stage pipeline:

### Stage 1 — XML Parsing (`StoryboardParser`)
- Storyboard and XIB files are standard XML documents. The parser uses `XMLParser` (Apple's SAX-based parser) to walk through the XML tree.
- It identifies view controllers, UI elements (labels, buttons, text fields, stack views, etc.), Auto Layout constraints, outlet/action connections, color definitions, and font descriptors.
- For **storyboards**, it extracts each `<scene>` as a separate screen (view controller). It tracks which scene is marked as `initialViewController`.
- For **XIBs**, it extracts the root `<view>` element and its subview hierarchy.
- The result is a `ParsedDocument` containing structured `ParsedScene` / `ParsedUIElement` objects with their properties, children, constraints, and connections.

### Stage 2 — SwiftUI Code Generation (`SwiftUIGenerator`)
- The generator recursively walks the parsed element tree and maps each UIKit element to its closest SwiftUI equivalent.
- It generates a Swift struct conforming to `View` with a `body` property.
- Interactive elements (text fields, toggles, sliders, segmented controls, date pickers) automatically produce `@State` properties at the top of the struct.
- UIKit modifiers (background color, corner radius, opacity, hidden, disabled, fonts, text alignment) are translated to SwiftUI view modifiers.
- Button actions are preserved as `// TODO:` comments referencing the original `@IBAction` selector name.
- When a storyboard has multiple scenes, each view controller is generated as a separate `struct` with a navigation comment explaining that segues must be manually reimplemented.

### Stage 3 — Output & Reporting
- The generated Swift code is written to the chosen destination directory.
- A `ConversionResult` is produced for each file containing:
  - **Confidence level** (0–95%)  
  - **Warnings** (patterns that need attention)
  - **Missed elements** (things the converter could not handle)
  - **Errors** (if parsing or writing failed)
- Results are displayed in a summary sheet with color-coded confidence badges and a code preview panel.

---

## Conversion Modes

### Option 1 — Manual File Selection
1. Click **"Add Files..."** to open a file picker filtered to `.storyboard` and `.xib` files.
2. Select one or more files (multi-select supported).
3. Click **"Choose..."** under Output Destination to pick the folder where converted `.swift` files will be saved.
4. **(Optional)** Click the pencil icon next to any file to rename the output (e.g., change `Main` → `Dashboard` so it generates `DashboardView.swift`).
5. Click **"Convert to SwiftUI"**.
6. Review results in the summary sheet. Click **"View Code"** on any result to see the generated SwiftUI code, or **"Copy to Clipboard"** to grab it.

### Option 2 — Batch Project Scan
1. Click **"Select Project..."** and choose your Xcode project's root folder.
2. The app recursively scans for all `.storyboard` and `.xib` files, skipping hidden files and package directories.
3. All found files are listed with checkboxes. Use **"Select All" / "Deselect All"** or toggle individual files.
4. Click **"Convert All Selected"**.
5. Converted files are saved **in the same directory** as each original file (e.g., `Base.lproj/Main.storyboard` → `Base.lproj/MainView.swift`).
6. Review results in the summary sheet.

> **Note:** In Batch mode, you cannot choose a custom output location or rename files. This mode is designed for quick bulk conversion where you want the SwiftUI files alongside their originals.

---

## What Gets Converted

| UIKit Element | SwiftUI Output | Confidence |
|---|---|---|
| `UILabel` | `Text("...")` with font, color, alignment, line limit | High |
| `UIButton` | `Button(action:) { }` with title, image, original action as comment | High |
| `UITextField` | `TextField` / `SecureField` with placeholder, keyboard type, autocapitalization | High |
| `UITextView` | `TextEditor(text:)` | Medium |
| `UIImageView` | `Image("name")` with resizable, aspect ratio, clipped | High |
| `UIStackView` | `VStack` / `HStack` with alignment, spacing, distribution comments | High |
| `UIScrollView` | `ScrollView { VStack { ... } }` | High |
| `UITableView` | `List { }` with style, warning about data source | Medium |
| `UICollectionView` | `ScrollView { LazyVGrid { } }` with warning about layout | Medium |
| `UISwitch` | `Toggle(isOn:)` | High |
| `UISlider` | `Slider(value:in:)` | High |
| `UISegmentedControl` | `Picker("", selection:).pickerStyle(.segmented)` | High |
| `UIProgressView` | `ProgressView(value:)` | High |
| `UIActivityIndicatorView` | `ProgressView().progressViewStyle(.circular)` | High |
| `UIDatePicker` | `DatePicker("", selection:)` | High |
| `UIStepper` | `Stepper(value:in:)` | High |
| `UIPageControl` | `TabView { }.tabViewStyle(.page)` | Medium |
| `UIPickerView` | `Picker("", selection:)` | Medium |
| `UISearchBar` | `TextField` + comment about `.searchable()` | Medium |
| `UIVisualEffectView` | `.background(.ultraThinMaterial)` | Medium |
| `UINavigationController` | `NavigationStack { }` | High |
| `UITabBarController` | `TabView { }` with `.tabItem` | High |
| `UITableViewController` | `List { }` | Medium |
| `Container View` | `EmptyView()` + comment with original ID | Low |
| `MKMapView` | `Map()` + comment about MapKit import | Low |
| `WKWebView` | Placeholder + comment about `UIViewRepresentable` | Low |

### Also Converted
- **Colors**: System colors (`systemBackgroundColor`, `labelColor`, etc.), custom RGB/white colors, named color assets
- **Fonts**: System fonts with size/weight, text styles (`headline`, `body`, `largeTitle`, etc.), custom fonts
- **View modifiers**: `.background()`, `.cornerRadius()`, `.opacity()`, `.hidden()`, `.disabled()`, `.clipped()`, `.frame()`, `.tag()`
- **Button states**: Normal state title and image
- **Outlet/Action connections**: Preserved as comments (outlet names, action selectors)

---

## Confidence Scoring

Each converted file receives a confidence score based on:

- **Formula**: `(successfully converted elements) / (total elements found)`, capped at 95%
- The 95% cap exists because fully automated conversion always requires human review.

| Score | Badge Color | Meaning |
|---|---|---|
| 80–95% | 🟢 Green | Most elements converted. Light review needed. |
| 50–79% | 🟡 Yellow | Some elements need manual work. Check warnings. |
| 0–49% | 🔴 Red | Significant manual work required. Review missed elements. |

### Inline Annotations in Generated Code

```swift
// ⚠️ MISSED: Unknown UI element (ID: xyz-123)
// Original element could not be identified. Manual conversion required.

// ⚠️ UITableView converted to List. Data source and delegate patterns need manual implementation.

// TODO: Replace .constant with a @State binding

// Original action: loginTapped:
```

---

## Building & Running

### Requirements
- **macOS 13.0+** (Ventura or later)
- **Swift 5.9+**
- **Xcode 15.0+** (for building; the app itself doesn't require Xcode to run)

### From Terminal
```bash
cd StoryboardToSwiftUIConverter
swift build        # Compile
swift run          # Launch the app
```

### From Xcode
```bash
open Package.swift
```
Then select the `StoryboardToSwiftUIConverter` scheme and press **⌘R** to run.

---

## Project Structure

```
StoryboardToSwiftUIConverter/
├── Package.swift                          # Swift Package manifest (macOS 13+)
├── README.md                              # This file
└── Sources/
    ├── App/
    │   └── StoryboardToSwiftUIConverterApp.swift   # @main entry point
    ├── Models/
    │   └── Models.swift                   # Data models (ConversionFile, ConversionResult,
    │                                      #   ParsedUIElement, ParsedConstraint, etc.)
    ├── Parser/
    │   └── StoryboardParser.swift         # XMLParser-based storyboard/xib parser
    ├── Generator/
    │   └── SwiftUIGenerator.swift         # Recursive SwiftUI code generator
    ├── Utils/
    │   └── ConversionEngine.swift         # Orchestrator: parse → generate → write
    └── Views/
        ├── ContentView.swift              # Main window with mode picker
        ├── ManualConversionView.swift     # Option 1: file picker UI
        ├── BatchConversionView.swift      # Option 2: project scanner UI
        └── ResultsView.swift             # Results sheet + code preview
```

---

## Limitations

### Auto Layout & Constraints
- **Constraint-based layout is NOT fully translated.** The converter reads constraints from the XML but does not solve them into SwiftUI layout equivalents. Views with complex constraint relationships (e.g., aspect ratios between siblings, priority-based ambiguous layouts) will need manual layout adjustment.
- **Frames are only applied** when the element uses autoresizing masks (no Auto Layout). If `translatesAutoresizingMaskIntoConstraints` is `NO`, frame values are ignored in favor of SwiftUI's natural sizing.
- **Safe area insets** are not explicitly handled; SwiftUI manages safe areas differently than UIKit.

### Navigation & Segues
- **Storyboard segues are NOT converted** into `NavigationLink` or programmatic navigation. The converter adds comments noting the original segue identifiers and destinations, but you must manually implement navigation using `NavigationStack`, `NavigationLink`, `.navigationDestination()`, or `@State`-driven presentation.
- **Unwind segues** are not supported.
- **Storyboard references** (cross-storyboard segues) are not resolved.

### Data-Driven Views
- **UITableView and UICollectionView** are converted to `List` and `LazyVGrid` respectively, but the **data source and delegate patterns are not converted**. You need to create your own data models and `ForEach` loops.
- **Prototype cells** are detected but only partially represented. Custom cell layouts require manual recreation as SwiftUI row views.
- **Diffable data sources** and compositional layouts have no equivalent mapping.

### Custom Classes & Code-Behind
- The converter only reads the **XML interface file**. It does **not** parse the associated Swift/Objective-C source files. This means:
  - `@IBOutlet` connections are noted in comments but not wired.
  - `@IBAction` selectors are noted in comments but not implemented.
  - Custom `UIView` subclasses (`customClass` attribute) are logged but rendered as generic views.
  - View controller lifecycle methods (`viewDidLoad`, `viewWillAppear`, etc.) are not migrated.

### Animations & Transitions
- **Core Animation layers** (shadow, border, transform) defined in IB are not converted.
- **UIView.animate** calls in code are not detected (the converter doesn't read Swift files).
- **Transition styles** on segues are not mapped to SwiftUI transitions.

### Gestures & Interactions
- **Gesture recognizers** (tap, swipe, pan, pinch, long press) added in IB are not converted.
- **Touch handling** (`touchesBegan`, etc.) has no SwiftUI equivalent mapping.

### Unsupported UIKit Elements
- **WKWebView** — No native SwiftUI equivalent. Requires a `UIViewRepresentable` wrapper (a comment is added).
- **MKMapView** — Partial support via `Map()` but detailed annotations, overlays, and delegate callbacks are not converted.
- **Container Views** — Embedded view controller relationships are noted but not resolved.
- **UIPageViewController** — Noted as `TabView(.page)` but page data source is not converted.
- **Custom XIB-based cells** referenced from storyboards are not cross-linked.
- **UIToolbar, UINavigationBar, UITabBar** items configured in IB are noted but not fully mapped.

### Visual Properties
- **Asset catalog images**: Image names are preserved as string references. The converter cannot verify whether the image exists in your asset catalog.
- **Named colors from asset catalogs** are referenced as `Color("name")` but cannot be verified.
- **Dark mode / trait collection variations** defined in IB are not handled. Only the default appearance is read.
- **Size classes** (compact/regular width/height variations) are ignored.
- **Localized strings** from `.strings` files are not resolved; only the base text from the XML is used.

### Code Quality
- **Generated code uses `.constant()` bindings** for interactive elements instead of proper `@State` bindings. While `@State` properties are generated at the struct level, they are not yet wired to the corresponding views. You need to replace `.constant(...)` with `$propertyName`.
- **Nested views may produce deeply indented code.** Consider refactoring large generated views into smaller extracted subviews.
- **Accessibility identifiers and labels** from IB are partially preserved via `.tag()` but `accessibilityLabel`, `accessibilityHint`, and `accessibilityTraits` are not mapped.
- **The confidence score is an estimate**, not a guarantee. A 90% score means 90% of detected elements were mapped, but the visual output may still differ significantly from the original.

### General
- **Maximum confidence is capped at 95%.** Automated conversion is never a complete replacement for manual review.
- **The converter does not modify or delete original files.** Your storyboards and XIBs are left untouched.
- **Objective-C storyboards** work the same way (the XML format is identical), but any referenced Objective-C classes will appear as string names in comments.
- **Xcode-specific IB features** (IBDesignable, IBInspectable, runtime attributes) are not processed.
- **Storyboards with external references** to other storyboard files will only convert the current file's scenes.
- **The app runs entirely offline.** No network calls are made; all processing happens locally on your machine.

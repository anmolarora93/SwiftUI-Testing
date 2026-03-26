# Sample UIKit Project

A sample UIKit project with 5 screens using Storyboards and XIBs, designed to test the Storyboard to SwiftUI Converter.

## Screens

### 1. Login Screen (Storyboard)
- Logo image, welcome labels
- Email text field (with email keyboard type)
- Secure password text field
- Sign In button with action
- Forgot Password button
- Sign Up horizontal stack

### 2. Home/Dashboard Screen (Storyboard)
- Greeting label (large title)
- Stats card with 3 stat columns (Tasks, Projects, Complete %)
- "Recent Activity" section header
- UITableView for activity items
- Quick action buttons (New Task, Reports)

### 3. Profile Screen (Storyboard)
- Profile image (circular)
- Name and email labels
- Edit Profile button
- Phone and location info rows with icons
- Email notifications toggle (UISwitch)

### 4. Settings Screen (Storyboard)
- Dark Mode toggle
- Font Size slider
- Language segmented control (English/Spanish/French)
- Log Out button (red)
- App version label

### 5. Detail Screen (Storyboard)
- Hero image
- Title and date/status metadata
- Description text (multiline)
- Progress bar with percentage
- Share and Delete action buttons

### Bonus: XIB Views
- **CustomCardView.xib**: Reusable card with icon, title, subtitle, and action button
- **EmptyStateView.xib**: Empty state placeholder with image, title, description, and CTA
- **LaunchScreen.storyboard**: Launch screen with title and activity indicator

## File Structure

```
SampleUIKitProject/
├── AppDelegate.swift
├── SceneDelegate.swift
├── Info.plist
├── Base.lproj/
│   ├── Main.storyboard          (5 screens: Login, Home, Profile, Settings, Detail)
│   └── LaunchScreen.storyboard  (Launch screen)
├── Screens/
│   ├── LoginViewController.swift
│   ├── HomeViewController.swift
│   ├── ProfileViewController.swift
│   ├── SettingsViewController.swift
│   └── DetailViewController.swift
└── Views/
    ├── CustomCardView.swift
    ├── CustomCardView.xib
    ├── EmptyStateView.swift
    └── EmptyStateView.xib
```

## Testing the Converter

1. Open the Storyboard to SwiftUI Converter app
2. **Option 1 (Manual)**: Select individual files from this project's `Base.lproj/` or `Views/` folders
3. **Option 2 (Batch)**: Select the `SampleUIKitProject/` folder to auto-detect all storyboard/xib files
4. Review the generated SwiftUI code and confidence levels

//
//  AppTheme+ColorScheme.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// UI-only mapping from the domain `AppTheme` to a SwiftUI `ColorScheme`.
/// `nil` means "follow the system".
extension AppTheme {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

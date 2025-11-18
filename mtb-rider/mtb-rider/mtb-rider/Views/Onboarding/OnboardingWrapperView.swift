//
//  OnboardingWrapperView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//
import SwiftUI

struct OnboardingWrapperView: View {
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding = false
    
    func toggleHasSeenOnboarding(val :Bool) -> Void {
        hasSeenOnboarding = val
    }

    var body: some View {
        OnboardingView(callback: toggleHasSeenOnboarding)
    }
}

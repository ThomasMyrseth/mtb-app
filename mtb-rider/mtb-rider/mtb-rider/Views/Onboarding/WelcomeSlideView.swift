//
//  WelcomeSlideView.swift
//  mtb-rider
//

import SwiftUI

private struct Slide {
    let symbol: String
    let title: String
    let body: String
}

private let slides: [Slide] = [
    Slide(symbol: "bicycle",            title: "Welcome to SINGLETRACK",   body: "Where riding meets progression."),
    Slide(symbol: "record.circle.fill", title: "Hit Record, Hit the Trail", body: "Tap Record from your phone or apple watch, press Start Ride, and go. GPS tracks your route automatically."),
    Slide(symbol: "map.circle.fill",    title: "Trails, Detected",          body: "Ride a trail and we'll recognise it. No trail yet? Create one for all future riders."),
    Slide(symbol: "person.2.fill",      title: "Share Every Ride",          body: "Post your rides, see what your crew is up to, and climb the leaderboard."),
    Slide(symbol: "chart.bar.fill",     title: "Track Your Progress",       body: "Watch your heatmap fill up, earn badges, and chase your personal bests."),
    Slide(symbol: "square.grid.2x2.fill", title: "Widgets", body: "Keep the widgets on your homescreen, reminding you of your progress.")
]

struct WelcomeSlideView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @State private var currentPage = 0

    private var isLastPage: Bool { currentPage == slides.count - 1 }

    var body: some View {
        ZStack {
            AppColors.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(slides.indices, id: \.self) { index in
                        SlidePageView(slide: slides[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentPage)

                bottomBar
                    .padding(.horizontal, 32)
                    .padding(.bottom, 48)
            }
        }
    }

    private var bottomBar: some View {
        HStack {
            Button("Skip") {
                dismiss()
            }
            .foregroundColor(.secondary)
            .font(.body.weight(.medium))

            Spacer()

            pageDots

            Spacer()

            Button(action: advance) {
                Text(isLastPage ? "Get Riding!" : "Next")
                    .font(.body.weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.accentPrimary)
                    .clipShape(Capsule())
            }
        }
    }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(slides.indices, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? AppColors.accentPrimary : Color.white.opacity(0.3))
                    .frame(width: index == currentPage ? 20 : 6, height: 6)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
            }
        }
    }

    private func advance() {
        if isLastPage {
            dismiss()
        } else {
            withAnimation { currentPage += 1 }
        }
    }

    private func dismiss() {
        hasSeenOnboarding = true
    }
}

private struct SlidePageView: View {
    let slide: Slide
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: slide.symbol)
                .font(.system(size: 90, weight: .regular))
                .foregroundColor(AppColors.accentPrimary)
                .scaleEffect(appeared ? 1.0 : 0.6)
                .opacity(appeared ? 1 : 0)
                .animation(.spring(response: 0.6, dampingFraction: 0.65), value: appeared)

            VStack(spacing: 16) {
                Text(slide.title)
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(AppColors.accentSecondary)
                    .multilineTextAlignment(.center)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.15), value: appeared)

                Text(slide.body)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.25), value: appeared)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            appeared = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                appeared = true
            }
        }
        .onDisappear { appeared = false }
    }
}

//
//  OnboardingView.swift
//  TimeTracker
//
//  Created by Yassine IMGHARNE on 04/01/2026.
//


import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var currentPage = 0
    
    let pages = [
        OnboardingPage(image: "clock.badge.checkmark.fill", title: "Track Your Time", description: "Effortlessly track time for all your daily activities."),
        OnboardingPage(image: "chart.bar.fill", title: "Analyze Progress", description: "View detailed reports and charts to understand your habits."),
        OnboardingPage(image: "bell.badge.fill", title: "Stay on Track", description: "Get reminders and notifications to keep you productive.")
    ]
    
    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                ForEach(0..<pages.count, id: \.self) { index in
                    VStack(spacing: 20) {
                        Image(systemName: pages[index].image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 100)
                            .foregroundColor(.blue)
                            .padding()
                        
                        Text(pages[index].title)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text(pages[index].description)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .foregroundColor(.gray)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            
            Button(action: {
                if currentPage < pages.count - 1 {
                    withAnimation {
                        currentPage += 1
                    }
                } else {
                    viewModel.completeOnboarding()
                }
            }) {
                Text(currentPage < pages.count - 1 ? "Next" : "Get Started")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
            .padding()
        }
    }
}

struct OnboardingPage {
    let image: String
    let title: String
    let description: String
}

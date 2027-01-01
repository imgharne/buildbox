import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack {
            Spacer()
            
            Image(systemName: "clock.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .foregroundColor(.blue)
                .padding()
            
            Text("TimeTracker Pro")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text(LocalizedStringKey("Manage your time effectively"))
                .font(.subheadline)
                .foregroundColor(.gray)
            
            Spacer()
            
            Button(action: {
                viewModel.login()
            }) {
                Text(LocalizedStringKey("Get Started"))
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
            .padding(.horizontal)
            
            Spacer().frame(height: 50)
            
            AdBannerView()
                .frame(height: 50)
        }
        .padding()
    }
}

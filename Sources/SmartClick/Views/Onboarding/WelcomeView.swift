#if canImport(SwiftUI)
import SwiftUI

struct WelcomeView: View {
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "tv.fill")
                .font(.system(size: 80))
                .foregroundColor(.accentColor)
            Text("Control Your TV Effortlessly")
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text("SmartClick turns your phone into a powerful universal remote for your Smart TV.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button(action: onNext) {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .padding(.horizontal, 24)
            }
            .padding(.bottom, 30)
        }
    }
}
#endif

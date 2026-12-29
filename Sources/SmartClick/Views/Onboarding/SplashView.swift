#if canImport(SwiftUI)
import SwiftUI

struct SplashView: View {
    @Binding var isFinished: Bool

    var body: some View {
        ZStack {
            Color.accentColor.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "tv.badge.wifi")
                    .font(.system(size: 80))
                    .foregroundColor(.white)
                Text("SmartClick")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
                ProgressView()
                    .tint(.white)
                    .padding(.top, 20)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                isFinished = true
            }
        }
    }
}
#endif

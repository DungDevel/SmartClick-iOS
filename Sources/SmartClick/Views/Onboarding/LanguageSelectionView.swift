#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct LanguageSelectionView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Choose Language")
                .font(.title.bold())
            Text("Select your preferred language for SmartClick")
                .font(.subheadline)
                .foregroundColor(.secondary)

            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { lang in
                    Button(action: {
                        localization.currentLanguage = lang
                    }) {
                        HStack {
                            Text(lang.displayName)
                                .fontWeight(.semibold)
                            Spacer()
                            if localization.currentLanguage == lang {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.12))
                        .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            Button(action: onNext) {
                Text("Continue")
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

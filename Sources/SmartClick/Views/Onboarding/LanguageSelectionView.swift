#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct LanguageSelectionView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(localization.localized("choose_language"))
                .font(.title.bold())
            Text(localization.localized("choose_language_desc"))
                .font(.subheadline)
                .foregroundColor(.secondary)

            ScrollView {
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
            }

            Spacer()

            Button(action: onNext) {
                Text(localization.localized("continue_btn"))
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

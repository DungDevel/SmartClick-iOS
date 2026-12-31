#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct BrandSelectionView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var selectedBrand: String
    var onNext: () -> Void

    let brands = [
        ("Samsung Tizen", "samsung", "tv", true),
        ("LG webOS", "lg", "tv", true),
        ("Roku TV", "roku", "play.tv", true),
        ("Sony Bravia", "sony", "tv", true),
        ("Vizio SmartCast", "vizio", "tv", true),
        ("Android TV", "androidtv", "tv", true),
        ("Panasonic Viera", "panasonic", "tv", true),
        ("Philips JointSpace", "philips", "tv", true)
    ]

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(localization.localized("select_tv_brand"))
                .font(.title.bold())
            Text(localization.localized("what_brand_tv"))
                .font(.subheadline)
                .foregroundColor(.secondary)

            VStack(spacing: 12) {
                ForEach(brands, id: \.1) { brand in
                    Button(action: {
                        if brand.3 {
                            selectedBrand = brand.1
                        }
                    }) {
                        HStack(spacing: 16) {
                            Image(systemName: brand.2)
                                .font(.title2)
                                .foregroundColor(brand.3 ? .accentColor : .gray)
                            Text(brand.0)
                                .font(.headline)
                                .foregroundColor(brand.3 ? .primary : .gray)
                            Spacer()
                            if !brand.3 {
                                Text(localization.localized("feature_coming_soon_no_args"))
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange.opacity(0.2))
                                    .foregroundColor(.orange)
                                    .cornerRadius(6)
                            } else if selectedBrand == brand.1 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.12))
                        .cornerRadius(12)
                    }
                    .disabled(!brand.3)
                }
            }
            .padding(.horizontal, 24)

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

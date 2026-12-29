#if canImport(SwiftUI)
import SwiftUI

struct BrandSelectionView: View {
    @Binding var selectedBrand: String
    var onNext: () -> Void

    let brands = [
        ("Samsung Tizen", "samsung", "tv"),
        ("LG webOS", "lg", "tv"),
        ("Roku TV", "roku", "play.tv"),
        ("Android TV", "androidtv", "tv.inset.filled")
    ]

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Select TV Brand")
                .font(.title.bold())
            Text("Choose the brand of your Smart TV")
                .font(.subheadline)
                .foregroundColor(.secondary)

            VStack(spacing: 12) {
                ForEach(brands, id: \.1) { brand in
                    Button(action: {
                        selectedBrand = brand.1
                    }) {
                        HStack(spacing: 16) {
                            Image(systemName: brand.2)
                                .font(.title2)
                                .foregroundColor(.accentColor)
                            Text(brand.0)
                                .font(.headline)
                            Spacer()
                            if selectedBrand == brand.1 {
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

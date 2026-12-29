#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct PaywallView: View {
    @Binding var isPremium: Bool
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)

            VStack(spacing: 8) {
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
                Text("Upgrade to SmartClick Pro")
                    .font(.title2.bold())
                Text("Unlock unlimited devices, voice commands, and zero ads.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            VStack(spacing: 16) {
                planCard(title: "Weekly Pass", price: "$1.99 / week", productID: "com.example.smartclick.weekly", description: "Billed weekly. Cancel anytime.")
                planCard(title: "Annual Pass", price: "$19.99 / year", productID: "com.example.smartclick.annual", description: "Save 60% with annual billing.")
                planCard(title: "Lifetime Access", price: "$49.99 once", productID: "com.example.smartclick.lifetime", description: "One-time purchase for permanent Pro access.")
            }
            .padding(.horizontal)

            Spacer()

            Button(action: {
                isPremium = true
                presentationMode.wrappedValue.dismiss()
            }) {
                Text("Subscribe Now (Fake StoreKit 2)")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .padding(.horizontal)
            }
            .padding(.bottom, 20)
        }
        .padding(.top)
    }

    private func planCard(title: String, price: String, productID: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(price)
                    .font(.subheadline.bold())
                    .foregroundColor(.orange)
            }
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
            Text("Product ID: \(productID)")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(12)
    }
}
#endif

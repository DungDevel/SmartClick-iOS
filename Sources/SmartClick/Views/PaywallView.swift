#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct PaywallView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var isPremium: Bool
    @Environment(\.presentationMode) var presentationMode

    @State private var selectedPlanId: String = "com.example.smartclick.annual"
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "star.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                        Text(localization.localized("upgrade_to_premium"))
                            .font(.title2.bold())
                            .foregroundColor(.primary)
                        Text(localization.localized("unlimited_devices"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top)

                    VStack(spacing: 16) {
                        ForEach(PaywallCatalog.plans) { plan in
                            planCard(plan: plan)
                        }
                    }
                    .padding(.horizontal)

                    Spacer(minLength: 40)

                    Button(action: {
                        #if DEBUG
                        isPremium = true
                        presentationMode.wrappedValue.dismiss()
                        #else
                        alertMessage = localization.localized("billing_not_supported_release")
                        showAlert = true
                        #endif
                    }) {
                        Text(mainButtonTitle)
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                            .padding(.horizontal)
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationBarItems(trailing: Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.secondary)
            })
            .alert(isPresented: $showAlert) {
                Alert(title: Text(localization.localized("notice")), message: Text(alertMessage), dismissButton: .default(Text(localization.localized("ok_btn"))))
            }
        }
    }

    private var mainButtonTitle: String {
        switch selectedPlanId {
        case "com.example.smartclick.weekly":
            return localization.localized("subscribe_weekly")
        case "com.example.smartclick.annual":
            return localization.localized("subscribe_annual")
        case "com.example.smartclick.lifetime":
            return localization.localized("get_lifetime_access")
        default:
            return localization.localized("update_now")
        }
    }

    private func planCard(plan: PaywallPlanModel) -> some View {
        let isSelected = (selectedPlanId == plan.productId)
        return Button(action: {
            selectedPlanId = plan.productId
        }) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(localization.localized(plan.titleKey))
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                        Text(localization.localized(plan.priceKey))
                            .font(.subheadline.bold())
                            .foregroundColor(.orange)
                    }
                    Text(localization.localized(plan.descKey))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.orange)
                        .font(.title3)
                } else {
                    Image(systemName: "circle")
                        .foregroundColor(.secondary)
                        .font(.title3)
                }
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
#endif

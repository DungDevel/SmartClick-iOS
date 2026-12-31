#if canImport(SwiftUI)
import SwiftUI
#if canImport(PhotosUI)
import PhotosUI
#endif
#if canImport(UIKit)
import UIKit
#endif
import SmartClickCore

@MainActor
struct CastView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @ObservedObject var deviceStore = TvDeviceStore.shared
    @Environment(\.scenePhase) var scenePhase

    #if canImport(PhotosUI)
    @State private var selectedItem: PhotosPickerItem? = nil
    #endif
    @State private var selectedImage: UIImage? = nil
    @State private var tempFileUrl: URL? = nil
    @State private var isSending: Bool = false
    @State private var isCasting: Bool = false
    @State private var statusMessage: String? = nil
    @State private var errorMessage: String? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                activeTvBanner

                Spacer()

                mediaArea

                if let err = errorMessage {
                    Text(err)
                        .font(.subheadline)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                } else if let msg = statusMessage {
                    Text(msg)
                        .font(.subheadline)
                        .foregroundColor(.accentColor)
                }

                Spacer()

                actionButtons
                    .padding(.bottom, 16)
            }
            .navigationTitle(localization.localized("tab_cast"))
            #if canImport(PhotosUI)
            .onChange(of: selectedItem) { newItem in
                handleNewItemSelection(newItem)
            }
            #endif
            .onChange(of: scenePhase) { newPhase in
                if newPhase != .active {
                    cleanupAndStop()
                }
            }
        }
    }

    private var activeTvBanner: some View {
        let activeDevice = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first
        let castingText = localization.localized("casting_to_tv")
        let notConnectedText = localization.localized("cast_not_connected")

        return HStack {
            Image(systemName: "tv")
                .foregroundColor(.orange)
            if let device = activeDevice {
                Text(String(format: castingText, device.name))
                    .font(.subheadline.bold())
            } else {
                Text(notConnectedText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(10)
        .padding(.horizontal, 16)
    }

    private var mediaArea: some View {
        let hasImage = (selectedImage != nil)
        let pickMediaText = localization.localized("cast_pick_media")
        let chooseText = localization.localized("cast_action_choose")

        return VStack(spacing: 16) {
            #if canImport(UIKit)
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 240)
                    .cornerRadius(12)
                    .shadow(radius: 4)
            } else {
                placeholderView(text: pickMediaText)
            }
            #else
            placeholderView(text: pickMediaText)
            #endif

            #if canImport(PhotosUI)
            PhotosPicker(selection: $selectedItem, matching: .images) {
                Text(hasImage ? chooseText : pickMediaText)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor.opacity(0.15))
                    .foregroundColor(.accentColor)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 16)
            .disabled(isSending)
            #endif
        }
    }

    private func placeholderView(text: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .stroke(style: StrokeStyle(lineWidth: 2, dash: [6]))
                .foregroundColor(.secondary.opacity(0.5))
                .frame(height: 200)
            VStack(spacing: 8) {
                Image(systemName: "photo.badge.plus")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary)
                Text(text)
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
    }

    private var actionButtons: some View {
        let goText = localization.localized("go")
        let stopText = localization.localized("stop")

        return HStack(spacing: 16) {
            Button(action: sendMedia) {
                HStack {
                    if isSending {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                    Text(goText)
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(canSend ? Color.accentColor : Color.gray)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(!canSend || isSending)

            Button(action: stopCasting) {
                Text(stopText)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.2))
                    .foregroundColor(.red)
                    .cornerRadius(10)
            }
            .disabled(!isCasting && !isSending && selectedImage == nil)
        }
        .padding(.horizontal, 16)
    }

    private var canSend: Bool {
        selectedImage != nil && tempFileUrl != nil && !isSending
    }

    #if canImport(PhotosUI)
    private func handleNewItemSelection(_ newItem: PhotosPickerItem?) {
        cleanupAndStop()
        errorMessage = nil
        statusMessage = nil

        guard let item = newItem else { return }

        Task {
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let processedUrl = processAndSaveImage(data) {
                    self.tempFileUrl = processedUrl
                    #if canImport(UIKit)
                    if let imgData = try? Data(contentsOf: processedUrl),
                       let uiImg = UIImage(data: imgData) {
                        self.selectedImage = uiImg
                    }
                    #endif
                } else {
                    self.errorMessage = localization.localized("cast_unsupported_format")
                }
            } catch {
                self.errorMessage = localization.localized("cast_media_unavailable")
            }
        }
    }
    #endif

    private func processAndSaveImage(_ data: Data) -> URL? {
        #if canImport(UIKit)
        guard let image = UIImage(data: data) else { return nil }
        let oriented = fixOrientation(image)
        let resized = resizeImage(oriented, maxDimension: 1920)
        guard let jpegData = resized.jpegData(compressionQuality: 0.85) else { return nil }

        let tempDir = FileManager.default.temporaryDirectory
        let fileUrl = tempDir.appendingPathComponent("smartclick_cast_\(UUID().uuidString).jpg")
        do {
            try jpegData.write(to: fileUrl)
            return fileUrl
        } catch {
            return nil
        }
        #else
        return nil
        #endif
    }

    #if canImport(UIKit)
    private func fixOrientation(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        image.draw(in: CGRect(origin: .zero, size: image.size))
        let normalized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return normalized ?? image
    }

    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        var width = size.width
        var height = size.height
        if width <= maxDimension && height <= maxDimension {
            return image
        }
        if width > height {
            height = (maxDimension / width) * height
            width = maxDimension
        } else {
            width = (maxDimension / height) * width
            height = maxDimension
        }
        let newSize = CGSize(width: width, height: height)
        UIGraphicsBeginImageContextWithOptions(newSize, false, image.scale)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage ?? image
    }
    #endif

    private func sendMedia() {
        guard let fileUrl = tempFileUrl else { return }

        let activeDevice = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first
        guard let device = activeDevice else {
            errorMessage = localization.localized("cast_not_connected")
            return
        }

        if device.protocolType.lowercased() == "roku" {
            errorMessage = localization.localized("cast_no_visual_capability")
            return
        }

        isSending = true
        errorMessage = nil
        statusMessage = localization.localized("cast_state_preparing")

        let ip = device.ipAddress
        let brand = device.protocolType

        Task.detached(priority: .userInitiated) {
            let serverUrl = LocalMediaServer.shared.startServer(filePath: fileUrl.path)
            guard let mediaUrl = serverUrl else {
                LocalMediaServer.shared.stopServer()
                await MainActor.run {
                    self.isSending = false
                    self.errorMessage = localization.localized("cast_error_no_lan")
                    self.deleteTempFile()
                }
                return
            }

            do {
                try await DlnaCaster.shared.castImage(mediaUrl: mediaUrl, tvIp: ip, brand: brand)
                await MainActor.run {
                    self.isSending = false
                    self.isCasting = true
                    self.statusMessage = localization.localized("cast_state_sent")
                }
            } catch DlnaCaster.CastError.noWifi {
                LocalMediaServer.shared.stopServer()
                await MainActor.run {
                    self.isSending = false
                    self.errorMessage = localization.localized("cast_error_no_lan")
                    self.deleteTempFile()
                }
            } catch DlnaCaster.CastError.deviceNotFound {
                LocalMediaServer.shared.stopServer()
                await MainActor.run {
                    self.isSending = false
                    self.errorMessage = localization.localized("cast_error_device_not_found")
                    self.deleteTempFile()
                }
            } catch DlnaCaster.CastError.deviceRejected {
                LocalMediaServer.shared.stopServer()
                await MainActor.run {
                    self.isSending = false
                    self.errorMessage = localization.localized("cast_error_device_rejected")
                    self.deleteTempFile()
                }
            } catch {
                LocalMediaServer.shared.stopServer()
                await MainActor.run {
                    self.isSending = false
                    self.errorMessage = localization.localized("cast_error_network")
                    self.deleteTempFile()
                }
            }
        }
    }

    private func stopCasting() {
        let activeDevice = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first
        if let device = activeDevice {
            let ip = device.ipAddress
            let brand = device.protocolType
            Task {
                await DlnaCaster.shared.stop(tvIp: ip, brand: brand)
            }
        }
        cleanupAndStop()
        statusMessage = localization.localized("cast_state_idle")
    }

    private func cleanupAndStop() {
        LocalMediaServer.shared.stopServer()
        deleteTempFile()
        isCasting = false
        isSending = false
    }

    private func deleteTempFile() {
        if let url = tempFileUrl {
            try? FileManager.default.removeItem(at: url)
            tempFileUrl = nil
        }
    }
}
#endif

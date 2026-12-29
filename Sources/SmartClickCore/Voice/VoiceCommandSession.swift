import Foundation

public class VoiceCommandSession: @unchecked Sendable {
    public enum State: Equatable, Sendable {
        case listening
        case processing
        case result(String, VoiceIntent)
        case error(String)
    }

    private let language: String
    private var hasSentCommand: Bool = false
    private var lastPartialText: String = ""
    private var isClosed: Bool = false
    private var silenceWorkItem: DispatchWorkItem? = nil
    private var fallbackWorkItem: DispatchWorkItem? = nil
    private var maxDurationWorkItem: DispatchWorkItem? = nil

    public var onStateChanged: ((State) -> Void)?
    public var onSendCommand: ((VoiceIntent) -> Void)?
    public var onStopAudio: (() -> Void)?
    public var onEndAudio: (() -> Void)?

    private let queue: DispatchQueue

    public init(language: String = "vi", queue: DispatchQueue = .main) {
        self.language = language
        self.queue = queue
    }

    public func startSession() {
        hasSentCommand = false
        lastPartialText = ""
        isClosed = false
        startMaxDurationTimer()
    }

    public func didReceivePartialResult(_ text: String) {
        guard !isClosed, !hasSentCommand else { return }
        lastPartialText = text
        resetSilenceTimer()
        resetFallbackTimer()
    }

    public func didReceiveFinalResult(_ text: String) {
        guard !isClosed, !hasSentCommand else { return }
        lastPartialText = text
        cancelTimers()
        processAndSend(text)
    }

    public func userTappedDone() {
        guard !isClosed, !hasSentCommand else { return }
        cancelTimers()
        onStopAudio?()
        onEndAudio?()
        if !lastPartialText.isEmpty {
            processAndSend(lastPartialText)
        } else {
            onStateChanged?(.error("No speech heard"))
        }
    }

    public func closeSession() {
        isClosed = true
        cancelTimers()
        onStopAudio?()
        // Rule: "Đóng màn hình thì hủy hết, không gửi lệnh." -> do not send command.
    }

    private func resetSilenceTimer() {
        silenceWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, !self.hasSentCommand, !self.isClosed else { return }
            self.onStopAudio?()
            self.onEndAudio?()
            self.queue.asyncAfter(deadline: .now() + 0.5) {
                if !self.hasSentCommand, !self.isClosed, !self.lastPartialText.isEmpty {
                    self.processAndSend(self.lastPartialText)
                }
            }
        }
        silenceWorkItem = workItem
        queue.asyncAfter(deadline: .now() + 1.5, execute: workItem)
    }

    private func resetFallbackTimer() {
        fallbackWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, !self.hasSentCommand, !self.isClosed else { return }
            if !self.lastPartialText.isEmpty {
                self.onStopAudio?()
                self.onEndAudio?()
                self.processAndSend(self.lastPartialText)
            }
        }
        fallbackWorkItem = workItem
        queue.asyncAfter(deadline: .now() + 3.0, execute: workItem)
    }

    private func startMaxDurationTimer() {
        maxDurationWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, !self.hasSentCommand, !self.isClosed else { return }
            if self.lastPartialText.isEmpty {
                self.closeSession()
                self.onStateChanged?(.error("No speech heard"))
            }
        }
        maxDurationWorkItem = workItem
        queue.asyncAfter(deadline: .now() + 8.0, execute: workItem)
    }

    private func cancelTimers() {
        silenceWorkItem?.cancel()
        silenceWorkItem = nil
        fallbackWorkItem?.cancel()
        fallbackWorkItem = nil
        maxDurationWorkItem?.cancel()
        maxDurationWorkItem = nil
    }

    private func processAndSend(_ text: String) {
        guard !hasSentCommand, !isClosed else { return }
        hasSentCommand = true
        cancelTimers()

        let intent = IntentParser.parse(text, language: language)
        onStateChanged?(.result(text, intent))
        onSendCommand?(intent)
    }
}

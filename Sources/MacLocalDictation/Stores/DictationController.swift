import AppKit
import Combine
import Foundation

@MainActor
final class DictationController: ObservableObject {
    @Published private(set) var status: DictationStatus = .unavailable
    @Published private(set) var coreRunning = false
    @Published private(set) var accessibilityGranted = false
    @Published var isOverlayVisible: Bool {
        didSet {
            UserDefaults.standard.set(isOverlayVisible, forKey: overlayVisibilityKey)
        }
    }
    @Published var petKind: PetKind {
        didSet {
            UserDefaults.standard.set(petKind.rawValue, forKey: petKindKey)
        }
    }

    private let processService = CoreProcessService()
    private let overlayVisibilityKey = "floatingButtonVisible"
    private let petKindKey = "floatingButtonPetKind"
    private var monitorTimer: Timer?
    private var previousRecording = false
    private var pasteboardChangeCount = NSPasteboard.general.changeCount
    private var transcribingSince: Date?
    private var didAttemptRecovery = false

    init() {
        if UserDefaults.standard.object(forKey: overlayVisibilityKey) == nil {
            isOverlayVisible = true
        } else {
            isOverlayVisible = UserDefaults.standard.bool(forKey: overlayVisibilityKey)
        }

        petKind = UserDefaults.standard.string(forKey: "floatingButtonPetKind")
            .flatMap(PetKind.init(rawValue:)) ?? .knight
    }

    func start() {
        accessibilityGranted = HotkeyEmitter.isAccessibilityGranted(prompt: true)
        coreRunning = processService.ensureRunning()
        refreshStatus()

        monitorTimer = Timer.scheduledTimer(
            withTimeInterval: 0.5,
            repeats: true
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshStatus()
            }
        }
    }

    func shutdown() {
        monitorTimer?.invalidate()
        monitorTimer = nil
        processService.stopOwnedProcess()
    }

    func toggleDictation() {
        accessibilityGranted = HotkeyEmitter.isAccessibilityGranted(prompt: true)
        guard accessibilityGranted else {
            return
        }

        if !coreRunning {
            coreRunning = processService.ensureRunning()
            guard coreRunning else {
                status = .unavailable
                return
            }
        }

        HotkeyEmitter.toggleDictation()

        if status == .recording {
            status = .transcribing
            transcribingSince = Date()
        } else {
            status = .recording
        }
    }

    func requestAccessibility() {
        accessibilityGranted = HotkeyEmitter.isAccessibilityGranted(prompt: true)
    }

    private func refreshStatus() {
        accessibilityGranted = HotkeyEmitter.isAccessibilityGranted(prompt: false)

        let snapshot = processService.snapshot()
        coreRunning = snapshot.isRunning

        if !snapshot.isRunning {
            status = .unavailable

            if !didAttemptRecovery {
                didAttemptRecovery = true
                coreRunning = processService.ensureRunning()
            }
            return
        }

        didAttemptRecovery = false

        if snapshot.isRecording {
            status = .recording
            previousRecording = true
            return
        }

        if previousRecording {
            status = .transcribing
            transcribingSince = Date()
            pasteboardChangeCount = NSPasteboard.general.changeCount
        }
        previousRecording = false

        if status == .transcribing {
            let newChangeCount = NSPasteboard.general.changeCount
            let timedOut = transcribingSince.map {
                Date().timeIntervalSince($0) > 90
            } ?? false

            if newChangeCount != pasteboardChangeCount || timedOut {
                status = .idle
                transcribingSince = nil
                pasteboardChangeCount = newChangeCount
            }
            return
        }

        status = .idle
    }
}

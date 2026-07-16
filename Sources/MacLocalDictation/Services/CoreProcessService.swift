import Foundation

struct CoreProcessSnapshot {
    let isRunning: Bool
    let isRecording: Bool
}

@MainActor
final class CoreProcessService {
    private(set) var ownedProcess: Process?

    func snapshot() -> CoreProcessSnapshot {
        let processes = processList()
        let coreRunning = processes.contains {
            $0.contains("ConfiguredDictationApp.py") || $0.contains("DictationApp.py")
        }
        let recording = processes.contains {
            $0.contains("/opt/homebrew/bin/rec") && $0.contains("hs_dictation.wav")
        }

        return CoreProcessSnapshot(
            isRunning: coreRunning,
            isRecording: recording
        )
    }

    @discardableResult
    func ensureRunning() -> Bool {
        if snapshot().isRunning {
            return true
        }

        guard
            let scriptURL = Bundle.main.url(
                forResource: "DictationApp",
                withExtension: "py"
            )
        else {
            return false
        }

        let process = Process()
        let managedPython = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/MacLocalDictation/venv/bin/python3")
        process.executableURL = FileManager.default.fileExists(atPath: managedPython.path)
            ? managedPython
            : URL(fileURLWithPath: "/usr/bin/python3")
        let configuredScriptURL = scriptURL.deletingLastPathComponent()
            .appendingPathComponent("ConfiguredDictationApp.py")
        process.arguments = [
            FileManager.default.fileExists(atPath: configuredScriptURL.path)
                ? configuredScriptURL.path
                : scriptURL.path
        ]
        process.currentDirectoryURL = scriptURL.deletingLastPathComponent()

        var environment = ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        environment["PATH"] = [
            "\(home)/Library/Python/3.9/bin",
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin"
        ].joined(separator: ":")
        process.environment = environment
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            ownedProcess = process
            return true
        } catch {
            ownedProcess = nil
            return false
        }
    }

    func stopOwnedProcess() {
        guard let ownedProcess, ownedProcess.isRunning else {
            return
        }

        ownedProcess.terminate()
        self.ownedProcess = nil
    }

    private func processList() -> [String] {
        let process = Process()
        let pipe = Pipe()

        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "args="]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return []
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let output = String(data: data, encoding: .utf8) else {
            return []
        }

        return output.split(separator: "\n").map(String.init)
    }
}

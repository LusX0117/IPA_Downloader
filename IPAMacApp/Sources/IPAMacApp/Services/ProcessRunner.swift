import Foundation
import os

struct CommandResult {
    let stdout: String
    let stderr: String
    let exitCode: Int32
}

enum ProcessRunnerError: LocalizedError {
    case missingExecutable(String)

    var errorDescription: String? {
        switch self {
        case .missingExecutable(let path): return "找不到可执行文件：\(path)"
        }
    }
}

struct ProcessRunner {
    func run(_ arguments: [String],
             executable: URL,
             workingDirectory: URL? = nil,
             environment: [String: String]? = nil,
             timeout: TimeInterval? = nil,
             onStderrChunk: (@Sendable (String) -> Void)? = nil) async throws -> CommandResult {
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            throw ProcessRunnerError.missingExecutable(executable.path)
        }

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        if let workingDirectory { process.currentDirectoryURL = workingDirectory }
        if let environment { process.environment = environment }

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        let stdoutBuffer = OSAllocatedUnfairLock(initialState: Data())
        let stderrBuffer = OSAllocatedUnfairLock(initialState: Data())

        stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
            let chunk = handle.availableData
            guard !chunk.isEmpty else { return }
            stdoutBuffer.withLock { $0.append(chunk) }
        }
        stderrPipe.fileHandleForReading.readabilityHandler = { handle in
            let chunk = handle.availableData
            guard !chunk.isEmpty else { return }
            stderrBuffer.withLock { $0.append(chunk) }
            if let onStderrChunk {
                let text = String(decoding: chunk, as: UTF8.self)
                onStderrChunk(text)
            }
        }

        try process.run()

        let startedAt = Date()
        while process.isRunning {
            if Task.isCancelled {
                process.terminate()
                break
            }
            if let timeout, Date().timeIntervalSince(startedAt) >= timeout {
                process.terminate()
                break
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        process.waitUntilExit()

        stdoutPipe.fileHandleForReading.readabilityHandler = nil
        stderrPipe.fileHandleForReading.readabilityHandler = nil
        let remainingOut = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let remainingErr = stderrPipe.fileHandleForReading.readDataToEndOfFile()

        stdoutBuffer.withLock { $0.append(remainingOut) }
        stderrBuffer.withLock { $0.append(remainingErr) }
        let finalOut = stdoutBuffer.withLock { $0 }
        let finalErr = stderrBuffer.withLock { $0 }

        return CommandResult(
            stdout: String(data: finalOut, encoding: .utf8) ?? String(decoding: finalOut, as: UTF8.self),
            stderr: String(data: finalErr, encoding: .utf8) ?? String(decoding: finalErr, as: UTF8.self),
            exitCode: process.terminationStatus
        )
    }
}

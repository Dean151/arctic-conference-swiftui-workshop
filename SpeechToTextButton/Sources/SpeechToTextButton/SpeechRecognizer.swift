
// Most of this file is irrelevant to the purpose of this workshop. You might ignore it.

import Observation
import OSLog
import Speech

enum SpeechRecognizerAuthorization {
    case undetermined
    case denied
    case restricted
    case authorized

    init(status: SFSpeechRecognizerAuthorizationStatus) {
        switch status {
        case .notDetermined:
            self = .undetermined
        case .denied:
            self = .denied
        case .restricted:
            self = .restricted
        case .authorized:
            self = .authorized
        default:
            self = .undetermined
        }
    }
}

public enum SpeechRecognizerState: Equatable {
    case idle
    case listening
    case processing
    case completed(reason: SpeechCompletionReason)

    var isOngoing: Bool {
        switch self {
        case .listening, .processing: true
        default: false
        }
    }
}
public enum SpeechCompletionReason: Equatable {
    case userCancelled
    case userCommit
    case autoCommit
    case errored(SpeechRecognizerError)
}

public enum SpeechRecognizerError: Error, Equatable, Sendable {
    case cantInitiateRequest
    case unauthorized
    case wrongChannelCountOrSamplingRate
    case sessionError(String)
}

@MainActor
final class SpeechRecognizer: NSObject, SFSpeechRecognizerDelegate {
    /// Expose [SFSpeechRecognizer authorizationStatus] method result in an observable way
    private(set) var recognizerAuthorization: SpeechRecognizerAuthorization
    /// Expose [SFSpeechRecognizer isAvailable] property in an observable way
    private var isRecognizerAvailable: Bool

    private let recognizer: SFSpeechRecognizer?
    private let audioActor: SpeechAudioEngineActor
    private let logger = Logger(subsystem: "SpeechToTextButton", category: "SpeechRecognizer")

    var canEnable: Bool {
        isRecognizerAvailable && [.undetermined, .authorized].contains(recognizerAuthorization)
    }

    init(locale: Locale?) {
        self.recognizer = locale.flatMap { SFSpeechRecognizer(locale: $0) } ?? SFSpeechRecognizer()
        if recognizer == nil {
            logger.error("SFSpeechRecognizer could not initiate properly")
        }
        self.recognizerAuthorization = .init(status: SFSpeechRecognizer.authorizationStatus())
        self.isRecognizerAvailable = recognizer?.isAvailable ?? false
        self.audioActor = SpeechAudioEngineActor(locale: locale)
        super.init()
        recognizer?.delegate = self
    }

    nonisolated func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        Task { @MainActor in
            self.isRecognizerAvailable = available
        }
    }

    private func requestAutorization() async {
        logger.notice("Requesting speech to text authorization")
        self.recognizerAuthorization = await withUnsafeContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { @Sendable status in
                continuation.resume(returning: .init(status: status))
            }
        }
    }

    func startRecordingSession(autocommit: Bool) async throws(SpeechRecognizerError) -> SpeechRecognizerSession {
        if recognizerAuthorization == .undetermined {
            await requestAutorization()
        }

        guard recognizerAuthorization == .authorized else {
            logger.warning("Speech to text is unauthorized; can't initiate a session")
            throw .unauthorized
        }

        logger.notice("Starting a new speech to text session")

        let session = SpeechRecognizerSession(autocommit: autocommit, audioActor: audioActor)
        try await session.start()
        return session
    }
}

@MainActor
@Observable
class SpeechRecognizerSession {
    /// Expose the current speech recognition session state
    private(set) var state: SpeechRecognizerState = .idle
    /// Expose the current speech to text output
    fileprivate(set) var output = ""

    private let autocommit: Bool
    private let audioActor: SpeechAudioEngineActor

    private let logger = Logger(subsystem: "SpeechRecognizer", category: "session")
    private var completion: SpeechCompletionReason?
    private var streamTask: Task<Void, Never>? {
        didSet { updateState() }
    }
    private var isListening = false {
        didSet { updateState() }
    }
    private var hasCompleted = false {
        didSet { updateState() }
    }

    fileprivate init(autocommit: Bool, audioActor: SpeechAudioEngineActor) {
        self.autocommit = autocommit
        self.audioActor = audioActor
    }

    private func updateState() {
        if isListening {
            state = .listening
        } else if streamTask != nil {
            state = .processing
        } else if hasCompleted {
            state = .completed(reason: completion ?? .autoCommit)
        } else {
            state = .idle
        }
    }

    fileprivate func start() async throws(SpeechRecognizerError) {
        let stream = try await audioActor.start(autocommit: autocommit)
        streamTask = Task { [weak self] in
            guard let self else { return }
            do {
                for try await event in stream {
                    self.handle(event)
                }
                self.finishSuccess()
            } catch let error as SpeechRecognizerError {
                self.finishError(error)
            } catch {
                self.finishError(.sessionError(String(describing: error)))
            }
        }
    }

    func cancel() {
        logger.notice("Session cancellation requested")
        completion = .userCancelled
        Task {
            await audioActor.cancel()
        }
    }

    private func handle(_ event: SpeechAudioEvent) {
        switch event {
        case .startedListening:
            isListening = true
        case .stoppedListening:
            isListening = false
        case .transcription(let output):
            self.output = output
        }
    }

    private func finishSuccess() {
        hasCompleted = true
        streamTask = nil
    }

    private func finishError(_ error: SpeechRecognizerError) {
        completion = .errored(error)
        hasCompleted = true
        streamTask = nil
    }
}

enum SpeechAudioEvent: Sendable {
    case startedListening
    case stoppedListening
    case transcription(String)
}
actor SpeechAudioEngineActor {
    private let audioEngine = AVAudioEngine()
    private let recognizer: SFSpeechRecognizer?
    private let logger = Logger(subsystem: "SpeechRecognizer", category: "audio")

    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var continuation: AsyncThrowingStream<SpeechAudioEvent, any Error>.Continuation?
    private var isListening = false
    private var cancellationRequested = false

    init(locale: Locale?) {
        self.recognizer = locale.flatMap { SFSpeechRecognizer(locale: $0) } ?? SFSpeechRecognizer()
        if recognizer == nil {
            logger.error("SFSpeechRecognizer could not initiate properly")
        }
    }

    func start(autocommit: Bool) throws(SpeechRecognizerError) -> AsyncThrowingStream<SpeechAudioEvent, any Error> {
        if task != nil || isListening {
            throw .sessionError("A session is already active.")
        }

        cancellationRequested = false
        cleanupIfNeeded()

        guard let recognizer else {
            logger.warning("Missing SFSpeechRecognizer; can't initiate a session")
            throw .cantInitiateRequest
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        request.taskHint = .dictation
        self.request = request

        let input = audioEngine.inputNode
        let format = input.inputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            throw .wrongChannelCountOrSamplingRate
        }

        var localContinuation: AsyncThrowingStream<SpeechAudioEvent, any Error>.Continuation?
        let stream = AsyncThrowingStream<SpeechAudioEvent, any Error> { continuation in
            localContinuation = continuation
        }
        guard let localContinuation else {
            throw .sessionError("Failed to create audio stream continuation.")
        }
        continuation = localContinuation
        localContinuation.onTermination = { @Sendable [weak self] _ in
            Task { await self?.cancel() }
        }

        task = recognizer.recognitionTask(with: request) { [weak self, logger] result, error in
            var output: String?
            var isFinal = false

            if let result {
                let transcription = result.bestTranscription
                let hasTranscripted = autocommit && !transcription.segments.isEmpty && transcription.segments.allSatisfy({ $0.confidence > 0 })
                isFinal = result.isFinal || hasTranscripted
                if result.isFinal {
                    logger.debug("Session transcription is final")
                } else if hasTranscripted {
                    logger.debug("Session transcription segments all have a confidence")
                }
                output = transcription.formattedString
            }

            let errorDescription = error.map { String(describing: $0) }

            let outputCopy = output
            let isFinalCopy = isFinal
            let errorDescriptionCopy = errorDescription
            Task { [weak self] in
                await self?.handleRecognition(output: outputCopy, isFinal: isFinalCopy, errorDescription: errorDescriptionCopy)
            }
        }

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [request] buffer, _ in
            request.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            stopCaptureIfNeeded()
            throw .sessionError(String(describing: error))
        }
        isListening = true
        localContinuation.yield(.startedListening)

        return stream
    }

    func cancel() {
        logger.notice("Session cancellation requested")
        cancellationRequested = true
        task?.cancel()
        request?.endAudio()
        stopCaptureIfNeeded()
    }

    private func handleRecognition(output: String?, isFinal: Bool, errorDescription: String?) {
        if let output {
            continuation?.yield(.transcription(output))
        }

        if let errorDescription {
            logger.error("Session terminated because of error: \(errorDescription)")
            finishStream(with: .sessionError(errorDescription), cancelled: cancellationRequested)
            return
        }

        if isFinal {
            logger.notice("Session has completed")
            finishStream(with: nil, cancelled: cancellationRequested)
        }
    }

    private func stopCaptureIfNeeded() {
        guard isListening else { return }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        isListening = false
        continuation?.yield(.stoppedListening)
    }

    private func finishStream(with error: SpeechRecognizerError?, cancelled: Bool) {
        stopCaptureIfNeeded()
        request?.endAudio()
        if let error, !cancelled {
            continuation?.finish(throwing: error)
        } else {
            continuation?.finish()
        }
        cleanupIfNeeded()
    }

    private func cleanupIfNeeded() {
        if isListening {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
            isListening = false
        }
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        continuation = nil
        cancellationRequested = false
    }
}

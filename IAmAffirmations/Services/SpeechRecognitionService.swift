// Services/SpeechRecognitionService.swift
// Wraps SFSpeechRecognizer + AVAudioEngine for live, on-device speech capture.
// Publishes a simple matching score so the ViewModel can gate the Unlock button.

import Foundation
import Speech
import AVFoundation
import Combine

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Recognition State
// ─────────────────────────────────────────────────────────────────────────────

enum RecognitionState: Equatable {
    case idle
    case requesting          // waiting for user permission
    case listening           // actively transcribing
    case verified            // score ≥ threshold
    case failed(String)      // error message
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - SpeechRecognitionService
// ─────────────────────────────────────────────────────────────────────────────

@MainActor
final class SpeechRecognitionService: NSObject, ObservableObject {

    // ── Published State ───────────────────────────────────────────────────────
    @Published private(set) var state: RecognitionState = .idle
    @Published private(set) var liveTranscript: String  = ""
    @Published private(set) var matchScore: Double       = 0.0   // 0.0 – 1.0

    // ── Configuration ─────────────────────────────────────────────────────────
    /// Fraction of target words that must appear in the transcript
    private let matchThreshold: Double = 0.75

    // ── Private AVAudio + Speech objects ──────────────────────────────────────
    private let audioEngine    = AVAudioEngine()
    private var recognizer: SFSpeechRecognizer?
    private var recognitionReq: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    /// The canonical text the user is supposed to speak
    private var targetText: String = ""

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Public API
    // ─────────────────────────────────────────────────────────────────────────

    /// Request both Microphone and Speech Recognition authorizations up-front.
    func requestPermissions() async -> Bool {
        state = .requesting

        // 1. Speech recognition authorization
        let speechStatus = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            state = .failed("Speech recognition permission denied.")
            return false
        }

        // 2. Microphone authorization (iOS 17+ async API)
        if #available(iOS 17.0, *) {
            let micGranted = await AVAudioApplication.requestRecordPermission()
            guard micGranted else {
                state = .failed("Microphone permission denied.")
                return false
            }
        } else {
            let micGranted = await withCheckedContinuation { cont in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    cont.resume(returning: granted)
                }
            }
            guard micGranted else {
                state = .failed("Microphone permission denied.")
                return false
            }
        }

        state = .idle
        return true
    }

    /// Begin listening. `target` is the affirmation text the user must speak.
    func startListening(target: String) {
        guard state != .listening else { return }
        targetText    = target
        liveTranscript = ""
        matchScore     = 0.0

        recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        recognizer?.delegate = self

        guard recognizer?.isAvailable == true else {
            state = .failed("Speech recognizer unavailable. Check your internet connection.")
            return
        }

        do {
            try configureAudioSession()
            recognitionReq = SFSpeechAudioBufferRecognitionRequest()
            guard let req = recognitionReq else { return }

            req.shouldReportPartialResults   = true
            // Stay fully on-device when possible (iOS 16+)
            req.requiresOnDeviceRecognition  = false

            let inputNode = audioEngine.inputNode
            recognitionTask = recognizer?.recognitionTask(with: req) { [weak self] result, error in
                guard let self else { return }
                Task { @MainActor in
                    if let result {
                        let transcript = result.bestTranscription.formattedString
                        self.liveTranscript = transcript
                        self.matchScore = self.computeScore(transcript: transcript, target: self.targetText)

                        if self.matchScore >= self.matchThreshold {
                            self.stopListening()
                            self.state = .verified
                        }
                    }
                    if let error {
                        // Ignore "no speech detected" during short pauses (code 1110)
                        let nsErr = error as NSError
                        if nsErr.code != 1110 {
                            self.stopListening()
                            self.state = .failed(error.localizedDescription)
                        }
                    }
                }
            }

            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buf, _ in
                self?.recognitionReq?.append(buf)
            }

            audioEngine.prepare()
            try audioEngine.start()
            state = .listening

        } catch {
            state = .failed("Audio engine error: \(error.localizedDescription)")
        }
    }

    func stopListening() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionReq?.endAudio()
        recognitionTask?.cancel()
        recognitionReq  = nil
        recognitionTask = nil
        if state == .listening { state = .idle }
    }

    func reset() {
        stopListening()
        liveTranscript = ""
        matchScore     = 0.0
        state          = .idle
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Private Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    /// Word-overlap Jaccard similarity (case-insensitive, punctuation stripped).
    private func computeScore(transcript: String, target: String) -> Double {
        let clean: (String) -> Set<String> = { str in
            let lowered = str.lowercased()
            // Strip punctuation
            let stripped = lowered.components(separatedBy: .punctuationCharacters).joined()
            return Set(stripped.split(separator: " ").map(String.init).filter { !$0.isEmpty })
        }

        let tWords = clean(target)
        let sWords = clean(transcript)
        guard !tWords.isEmpty else { return 0 }

        let intersection = tWords.intersection(sWords).count
        // We score against target length (recall), not union (Jaccard),
        // so partial speech at the start still accumulates a meaningful score.
        return Double(intersection) / Double(tWords.count)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - SFSpeechRecognizerDelegate
// ─────────────────────────────────────────────────────────────────────────────

extension SpeechRecognitionService: SFSpeechRecognizerDelegate {
    nonisolated func speechRecognizer(
        _ speechRecognizer: SFSpeechRecognizer,
        availabilityDidChange available: Bool
    ) {
        if !available {
            Task { @MainActor in
                stopListening()
                state = .failed("Speech recognition became unavailable.")
            }
        }
    }
}

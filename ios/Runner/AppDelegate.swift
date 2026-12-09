import AVFoundation
import EventKit
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Register TTS Save Plugin
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TtsSavePlugin") {
      TtsSavePlugin.register(with: registrar)
    }

    // Register Audio Mixer Plugin (iOS ses birleştirme)
    if let mixerRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "AudioMixerPlugin") {
      AudioMixerPlugin.register(with: mixerRegistrar)
    }

    let themeChannel = FlutterMethodChannel(name: "com.funbrushai.app/theme",
                                          binaryMessenger: engineBridge.applicationRegistrar.messenger())
    themeChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      if call.method == "setTheme" {
        if let args = call.arguments as? [String: Any],
           let modeStr = args["mode"] as? String {
             DispatchQueue.main.async {
               let style: UIUserInterfaceStyle
               if modeStr == "ThemeMode.dark" {
                 style = .dark
               } else if modeStr == "ThemeMode.light" {
                 style = .light
               } else {
                 style = .unspecified
               }
               for scene in UIApplication.shared.connectedScenes {
                 if let windowScene = scene as? UIWindowScene {
                   for window in windowScene.windows {
                     window.overrideUserInterfaceStyle = style
                   }
                 }
               }
             }
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    })

    let calendarChannel = FlutterMethodChannel(
      name: "com.funbrushai.app/calendar",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    calendarChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      let eventStore = EKEventStore()

      func requestCalendarAccess(completion: @escaping (Bool, Error?) -> Void) {
        if #available(iOS 17.0, *) {
          eventStore.requestFullAccessToEvents { granted, error in
            completion(granted, error)
          }
        } else {
          eventStore.requestAccess(to: .event) { granted, error in
            completion(granted, error)
          }
        }
      }

      if call.method == "upsertEvent" || call.method == "addEvent" {
        guard let args = call.arguments as? [String: Any],
              let title = args["title"] as? String,
              let startMillis = args["startMillis"] as? NSNumber,
              let endMillis = args["endMillis"] as? NSNumber else {
          result(["success": false, "error": "invalid_arguments"])
          return
        }
        let existingEventId = args["eventId"] as? String
        let notes = args["notes"] as? String ?? ""
        let location = args["location"] as? String ?? ""
        let alarmMinutes = args["alarmMinutes"] as? [Int] ?? []

        requestCalendarAccess { granted, error in
          DispatchQueue.main.async {
            guard granted else {
              result([
                "success": false,
                "error": error?.localizedDescription ?? "permission_denied"
              ])
              return
            }

            var event: EKEvent?
            var wasUpdated = false
            if let eid = existingEventId, !eid.isEmpty,
               let found = eventStore.event(withIdentifier: eid) {
              event = found
              wasUpdated = true
            } else {
              let created = EKEvent(eventStore: eventStore)
              created.calendar = eventStore.defaultCalendarForNewEvents
              event = created
            }

            guard let targetEvent = event else {
              result(["success": false, "error": "event_creation_failed"])
              return
            }

            targetEvent.title = title
            targetEvent.notes = notes
            targetEvent.location = location
            targetEvent.startDate = Date(timeIntervalSince1970: startMillis.doubleValue / 1000.0)
            targetEvent.endDate = Date(timeIntervalSince1970: endMillis.doubleValue / 1000.0)

            // Eski alarmları temizleyip güncel hatırlatıcıları ekle
            if let existingAlarms = targetEvent.alarms {
              for alarm in existingAlarms {
                targetEvent.removeAlarm(alarm)
              }
            }
            for mins in alarmMinutes {
              if mins > 0 {
                targetEvent.addAlarm(EKAlarm(relativeOffset: -Double(mins * 60)))
              }
            }

            do {
              try eventStore.save(targetEvent, span: .thisEvent)
              result([
                "success": true,
                "updated": wasUpdated,
                "eventId": targetEvent.eventIdentifier ?? ""
              ])
            } catch {
              result(["success": false, "error": error.localizedDescription])
            }
          }
        }
      } else if call.method == "deleteEvent" {
        guard let args = call.arguments as? [String: Any],
              let eventId = args["eventId"] as? String,
              !eventId.isEmpty else {
          result(["success": true, "deleted": false])
          return
        }

        requestCalendarAccess { granted, error in
          DispatchQueue.main.async {
            guard granted else {
              result([
                "success": false,
                "error": error?.localizedDescription ?? "permission_denied"
              ])
              return
            }
            if let existing = eventStore.event(withIdentifier: eventId) {
              do {
                try eventStore.remove(existing, span: .thisEvent)
                result(["success": true, "deleted": true])
              } catch {
                result(["success": false, "error": error.localizedDescription])
              }
            } else {
              result(["success": true, "deleted": false])
            }
          }
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

public class AudioMixerPlugin: NSObject, FlutterPlugin {
  private static let channelName = "com.funbrushai.app/audio_mixer"

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = AudioMixerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "mixAudio" else {
      result(FlutterMethodNotImplemented)
      return
    }

    guard let args = call.arguments as? [String: Any],
          let musicPath = args["musicPath"] as? String, !musicPath.isEmpty,
          let outputWavPath = args["outputWavPath"] as? String, !outputWavPath.isEmpty else {
      result(FlutterError(code: "INVALID_ARGS", message: "musicPath ve outputWavPath zorunludur", details: nil))
      return
    }

    let alertType = args["alertType"] as? String ?? "beep"
    let cueWavPaths = args["cueWavPaths"] as? [String] ?? []
    let intervalSeconds = args["intervalSeconds"] as? [Int] ?? [30, 60, 90, 120]
    let musicVolume = (args["musicVolume"] as? NSNumber)?.floatValue ?? 0.8
    let alertVolume = (args["alertVolume"] as? NSNumber)?.floatValue ?? 1.0

    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try self.mixAudioInternal(
          musicPath: musicPath,
          outputWavPath: outputWavPath,
          alertType: alertType,
          cueWavPaths: cueWavPaths,
          intervalSeconds: intervalSeconds,
          musicVolume: min(max(musicVolume, 0.0), 1.5),
          alertVolume: min(max(alertVolume, 0.0), 1.5)
        )
        DispatchQueue.main.async {
          result(outputWavPath)
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "MIX_FAILED", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private struct CueTrack {
    let startFrame: Int
    let samples: [Float] // interleaved with target channels

    func endFrame(channels: Int) -> Int {
      return startFrame + (samples.count / channels)
    }
  }

  private func mixAudioInternal(
    musicPath: String,
    outputWavPath: String,
    alertType: String,
    cueWavPaths: [String],
    intervalSeconds: [Int],
    musicVolume: Float,
    alertVolume: Float
  ) throws {
    let musicURL = URL(fileURLWithPath: musicPath)
    let srcFile = try AVAudioFile(forReading: musicURL)
    let rawRate = Int(srcFile.processingFormat.sampleRate)
    let sampleRate = rawRate > 0 ? rawRate : 44100
    let channels = max(1, min(2, Int(srcFile.processingFormat.channelCount)))

    let musicSamples = try decodeAudioFileToFloat32(
      url: musicURL,
      targetSampleRate: Double(sampleRate),
      targetChannels: AVAudioChannelCount(channels)
    )
    let sourceTotalFrames = musicSamples.count / channels
    guard sourceTotalFrames > 0 else {
      throw NSError(
        domain: "AudioMixerPlugin",
        code: -1,
        userInfo: [NSLocalizedDescriptionKey: "Müzik dosyası çözümlenemedi (boş ses akışı)."]
      )
    }

    var cues: [CueTrack] = []
    for (i, sec) in intervalSeconds.enumerated() {
      let startFrame = sec * sampleRate
      let cueSamples: [Float]
      if alertType == "tts" && !cueWavPaths.isEmpty {
        let wavPath = i < cueWavPaths.count ? cueWavPaths[i] : cueWavPaths.last!
        cueSamples = (try? decodeAudioFileToFloat32(
          url: URL(fileURLWithPath: wavPath),
          targetSampleRate: Double(sampleRate),
          targetChannels: AVAudioChannelCount(channels)
        )) ?? []
      } else {
        let isFinal = (i == intervalSeconds.count - 1)
        cueSamples = generateChimeCue(sampleRate: sampleRate, channels: channels, isFinal: isFinal)
      }

      if !cueSamples.isEmpty {
        cues.append(CueTrack(startFrame: startFrame, samples: cueSamples))
      }
    }

    let lastCueEndFrame = cues.map { $0.endFrame(channels: channels) }.max() ?? 0
    let minTargetFrames = lastCueEndFrame + (sampleRate / 2)
    let outputTotalFrames = max(sourceTotalFrames, minTargetFrames)

    try writeMixedWav(
      musicSamples: musicSamples,
      sourceTotalFrames: sourceTotalFrames,
      outputWavPath: outputWavPath,
      outputTotalFrames: outputTotalFrames,
      sampleRate: sampleRate,
      channels: channels,
      cues: cues,
      musicVolume: musicVolume,
      alertVolume: alertVolume
    )
  }

  private func decodeAudioFileToFloat32(
    url: URL,
    targetSampleRate: Double,
    targetChannels: AVAudioChannelCount
  ) throws -> [Float] {
    let audioFile = try AVAudioFile(forReading: url)
    let srcFormat = audioFile.processingFormat
    guard let dstFormat = AVAudioFormat(
      commonFormat: .pcmFormatFloat32,
      sampleRate: targetSampleRate,
      channels: targetChannels,
      interleaved: true
    ) else {
      throw NSError(
        domain: "AudioMixerPlugin",
        code: -2,
        userInfo: [NSLocalizedDescriptionKey: "Hedef ses formatı oluşturulamadı."]
      )
    }

    guard let converter = AVAudioConverter(from: srcFormat, to: dstFormat) else {
      throw NSError(
        domain: "AudioMixerPlugin",
        code: -3,
        userInfo: [NSLocalizedDescriptionKey: "Ses dönüştürücü başlatılamadı."]
      )
    }

    let readChunk: AVAudioFrameCount = 8192
    let ratio = targetSampleRate / srcFormat.sampleRate
    let outChunk = AVAudioFrameCount(max(8192.0, ceil(Double(readChunk) * ratio) + 1024.0))

    guard let inBuffer = AVAudioPCMBuffer(pcmFormat: srcFormat, frameCapacity: readChunk),
          let outBuffer = AVAudioPCMBuffer(pcmFormat: dstFormat, frameCapacity: outChunk) else {
      throw NSError(
        domain: "AudioMixerPlugin",
        code: -4,
        userInfo: [NSLocalizedDescriptionKey: "Ses tamponu oluşturulamadı."]
      )
    }

    var result: [Float] = []
    let estFrames = Int(Double(audioFile.length) * ratio)
    result.reserveCapacity(max(0, estFrames * Int(targetChannels)))

    var reachedEOF = false
    while true {
      var convertError: NSError?
      let status = converter.convert(to: outBuffer, error: &convertError) { _, outStatus in
        if reachedEOF {
          outStatus.pointee = .endOfStream
          return nil
        }
        do {
          try audioFile.read(into: inBuffer, frameCount: readChunk)
          if inBuffer.frameLength == 0 {
            reachedEOF = true
            outStatus.pointee = .endOfStream
            return nil
          }
          outStatus.pointee = .haveData
          return inBuffer
        } catch {
          reachedEOF = true
          outStatus.pointee = .endOfStream
          return nil
        }
      }

      if let err = convertError {
        throw err
      }

      let framesConverted = Int(outBuffer.frameLength)
      if framesConverted > 0, let floatPtr = outBuffer.floatChannelData?[0] {
        let sampleCount = framesConverted * Int(targetChannels)
        let bufferPointer = UnsafeBufferPointer(start: floatPtr, count: sampleCount)
        result.append(contentsOf: bufferPointer)
      }

      if status == .endOfStream || (reachedEOF && framesConverted == 0) {
        break
      }
      if status == .error {
        throw NSError(
          domain: "AudioMixerPlugin",
          code: -5,
          userInfo: [NSLocalizedDescriptionKey: "Ses çözümleme hatası."]
        )
      }
    }

    return result
  }

  private func generateChimeCue(sampleRate: Int, channels: Int, isFinal: Bool) -> [Float] {
    let notes: [(Double, Double, Double)] = isFinal
      ? [
          (1046.50, 0.00, 0.28),
          (1318.51, 0.22, 0.28),
          (1567.98, 0.44, 0.50),
        ]
      : [
          (880.00, 0.00, 0.24),
          (1174.66, 0.18, 0.38),
        ]

    let totalSec = notes.map { $0.1 + $0.2 }.max() ?? 0.6
    let totalFrames = Int((totalSec * Double(sampleRate)).rounded())
    var mono = [Float](repeating: 0.0, count: totalFrames)

    for (freq, startSec, durSec) in notes {
      let startFrame = Int((startSec * Double(sampleRate)).rounded())
      let noteFrames = Int((durSec * Double(sampleRate)).rounded())
      let attackFrames = max(1, Int((0.015 * Double(sampleRate)).rounded()))

      for f in 0..<noteFrames {
        let outIdx = startFrame + f
        if outIdx >= totalFrames { break }
        let t = Double(f) / Double(sampleRate)
        let attack: Float = f < attackFrames ? Float(f) / Float(attackFrames) : 1.0
        let decay = Float(exp(-4.5 * (Double(f) / Double(noteFrames))))
        let tailFade: Float = f > noteFrames - attackFrames
          ? Float(noteFrames - f) / Float(attackFrames)
          : 1.0
        let env = attack * decay * tailFade
        let wave = Float(sin(2.0 * Double.pi * freq * t) * 0.78 + sin(2.0 * Double.pi * freq * 2.0 * t) * 0.22)
        mono[outIdx] += wave * env * 0.85
      }
    }

    var out = [Float](repeating: 0.0, count: totalFrames * channels)
    for f in 0..<totalFrames {
      let clamped = min(max(mono[f], -1.0), 1.0)
      for ch in 0..<channels {
        out[f * channels + ch] = clamped
      }
    }
    return out
  }

  private func writeMixedWav(
    musicSamples: [Float],
    sourceTotalFrames: Int,
    outputWavPath: String,
    outputTotalFrames: Int,
    sampleRate: Int,
    channels: Int,
    cues: [CueTrack],
    musicVolume: Float,
    alertVolume: Float
  ) throws {
    let outputURL = URL(fileURLWithPath: outputWavPath)
    try FileManager.default.createDirectory(
      at: outputURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    if FileManager.default.fileExists(atPath: outputWavPath) {
      try FileManager.default.removeItem(at: outputURL)
    }

    let bytesPerFrame = channels * 2
    let dataLength = UInt32(outputTotalFrames * bytesPerFrame)
    let rampFrames = max(1, Int(0.20 * Double(sampleRate)))
    let duckFactor: Float = 0.25

    var header = Data()
    header.append(contentsOf: "RIFF".utf8)
    var riffSize = UInt32(36 + dataLength).littleEndian
    header.append(Data(bytes: &riffSize, count: 4))
    header.append(contentsOf: "WAVE".utf8)
    header.append(contentsOf: "fmt ".utf8)
    var fmtSize = UInt32(16).littleEndian
    header.append(Data(bytes: &fmtSize, count: 4))
    var audioFormat = UInt16(1).littleEndian
    header.append(Data(bytes: &audioFormat, count: 2))
    var numChannels = UInt16(channels).littleEndian
    header.append(Data(bytes: &numChannels, count: 2))
    var sr = UInt32(sampleRate).littleEndian
    header.append(Data(bytes: &sr, count: 4))
    var byteRate = UInt32(sampleRate * bytesPerFrame).littleEndian
    header.append(Data(bytes: &byteRate, count: 4))
    var blockAlign = UInt16(bytesPerFrame).littleEndian
    header.append(Data(bytes: &blockAlign, count: 2))
    var bitsPerSample = UInt16(16).littleEndian
    header.append(Data(bytes: &bitsPerSample, count: 2))
    header.append(contentsOf: "data".utf8)
    var dataSizeLE = dataLength.littleEndian
    header.append(Data(bytes: &dataSizeLE, count: 4))

    FileManager.default.createFile(atPath: outputWavPath, contents: header, attributes: nil)
    let handle = try FileHandle(forWritingTo: outputURL)
    defer { try? handle.close() }
    try handle.seekToEnd()

    let chunkFrames = 8192
    var pcmChunk = [Int16](repeating: 0, count: chunkFrames * channels)

    var currentFrame = 0
    while currentFrame < outputTotalFrames {
      let framesToProcess = min(chunkFrames, outputTotalFrames - currentFrame)

      for f in 0..<framesToProcess {
        let globalFrame = currentFrame + f
        let srcFrame = globalFrame % sourceTotalFrames

        var gainMultiplier: Float = 1.0
        for cue in cues {
          let cStart = cue.startFrame
          let cEnd = cue.endFrame(channels: channels)
          if globalFrame >= cStart - rampFrames && globalFrame < cStart {
            let progress = Float(globalFrame - (cStart - rampFrames)) / Float(rampFrames)
            let smooth = (1.0 - cos(progress * Float.pi)) * 0.5
            let g = 1.0 - smooth * (1.0 - duckFactor)
            if g < gainMultiplier { gainMultiplier = g }
          } else if globalFrame >= cStart && globalFrame < cEnd {
            if duckFactor < gainMultiplier { gainMultiplier = duckFactor }
          } else if globalFrame >= cEnd && globalFrame < cEnd + rampFrames {
            let progress = Float(globalFrame - cEnd) / Float(rampFrames)
            let smooth = (1.0 - cos(progress * Float.pi)) * 0.5
            let g = duckFactor + smooth * (1.0 - duckFactor)
            if g < gainMultiplier { gainMultiplier = g }
          }
        }

        let effectiveMusicGain = musicVolume * gainMultiplier

        for ch in 0..<channels {
          var mixed = musicSamples[srcFrame * channels + ch] * effectiveMusicGain
          for cue in cues {
            let cStart = cue.startFrame
            let cEnd = cue.endFrame(channels: channels)
            if globalFrame >= cStart && globalFrame < cEnd {
              let cueFrame = globalFrame - cStart
              mixed += cue.samples[cueFrame * channels + ch] * alertVolume
            }
          }
          let clamped = min(max(mixed, -1.0), 1.0)
          pcmChunk[f * channels + ch] = Int16((clamped * 32767.0).rounded()).littleEndian
        }
      }

      let byteCount = framesToProcess * bytesPerFrame
      pcmChunk.withUnsafeBytes { rawBuf in
        let data = Data(bytes: rawBuf.baseAddress!, count: byteCount)
        handle.write(data)
      }

      currentFrame += framesToProcess
    }
  }
}

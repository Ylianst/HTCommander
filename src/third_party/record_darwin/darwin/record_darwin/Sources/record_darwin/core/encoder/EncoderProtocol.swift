import AVFoundation

// The buffers are interleaved.
protocol AudioEnc {
  func encode(buffer: AVAudioPCMBuffer) throws -> [Data]
  func dispose()
}

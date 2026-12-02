import AVFoundation

class RawPcmEncoder: AudioEnc {
  // Apple platforms are little-endian, so the bytes are PCM LE as is.
  func encode(buffer: AVAudioPCMBuffer) throws -> [Data] {
    guard let samples = buffer.audioBufferList.pointee.mBuffers.mData else { return [] }

    let bytes = UInt64(buffer.frameLength) * UInt64(buffer.format.streamDescription.pointee.mBytesPerFrame)
    guard bytes <= UInt64(buffer.audioBufferList.pointee.mBuffers.mDataByteSize),
          bytes <= UInt64(Int.max) else {
      throw RecorderError.error(message: "Recording stopped", details: "PCM buffer byte count is invalid.")
    }
    let size = Int(bytes)
    return [Data(bytes: samples, count: size)]
  }

  func dispose() {}
}

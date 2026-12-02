import Flutter
import UIKit
import XCTest
@testable import Runner

class RunnerTests: XCTestCase {

  func testVfoSubtitleDoesNotOverflowChannelId() {
    let vfo = CarBridge.CarVfo(channelId: Int.max, name: "", frequency: "")
    XCTAssertEqual(vfo.subtitle, "Channel \(UInt64(Int.max) + 1)")
    XCTAssertEqual(CarBridge.CarVfo(channelId: 0, name: "", frequency: "").subtitle, "Channel 1")
  }

}

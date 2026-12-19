// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "flutter_tts",
  platforms: [.macOS(.v10_15)],
  products: [.library(name: "flutter-tts", targets: ["flutter_tts"])],
  targets: [.target(name: "flutter_tts")]
)

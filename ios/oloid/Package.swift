// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "oloid",
  platforms: [.iOS("13.0")],
  products: [.library(name: "oloid", targets: ["oloid"])],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "oloid",
      dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")]
    )
  ]
)

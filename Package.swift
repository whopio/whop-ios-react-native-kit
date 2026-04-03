// swift-tools-version:5.9

import PackageDescription

let package = Package(
  name: "WhopReactNativeKit",
  platforms: [
    .iOS(.v17)
  ],
  products: [
    .library(
      name: "WhopReactNativeKit",
      targets: ["WhopReactNativeKit"]
    ),
    .library(
      name: "hermes",
      targets: ["hermes"]
    ),
  ],
  targets: [
    .binaryTarget(
      name: "hermes",
      url:
        "https://github.com/whopio/whop-ios-react-native-kit/releases/download/0.1.2/hermes.xcframework.zip",
      checksum: "40c33b5e2d165825eaac6a1311bde380a8b0ba5fd690bdbd6bbce339c7349ba4"),
    .binaryTarget(
      name: "WhopReactNativeKit",
      url:
        "https://github.com/whopio/whop-ios-react-native-kit/releases/download/0.1.2/WhopReactNativeKit-Release.xcframework.zip",
      checksum: "3410758b3362393259fa876f2def148c2e9e9a238693621c38b68e72143261de"),
  ]
)

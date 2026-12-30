import Flutter
import SwiftUI
import UIKit

/// 임의의 Flutter 콘텐츠 아래에 까는 유리 면(`UIGlassEffect`).
///
/// Flutter가 먼저 그린 화면이 이 뷰 아래 레이어에 있어 유리 가장자리에서 실제로
/// 굴절된다. 글자와 아이콘은 Flutter가 이 뷰 위에 그린다.
@available(iOS 26.0, *)
final class OloidGlassSurfaceFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "oloid/glass_surface"

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    let args = args as? [String: Any] ?? [:]
    return OloidGlassSurfaceView(
      frame: frame,
      radius: args["radius"] as? Double ?? 0,
      outset: args["outset"] as? Double ?? 0,
      interactive: args["interactive"] as? Bool ?? false,
      dark: args["dark"] as? Bool ?? false,
      tint: args["tint"] as? Int,
      channel: FlutterMethodChannel(
        name: "\(OloidGlassSurfaceFactory.viewType)/\(viewId)", binaryMessenger: messenger))
  }
}

@available(iOS 26.0, *)
final class OloidGlassSurfaceView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let channel: FlutterMethodChannel

  /// - Parameter outset: 유리 둘레에 비워 두는 폭. 그림자와, 누를 때 부풀어 오르는
  ///   유리가 뷰의 경계에서 잘리지 않게 한다.
  init(
    frame: CGRect, radius: Double, outset: Double, interactive: Bool, dark: Bool, tint: Int?,
    channel: FlutterMethodChannel
  ) {
    container = UIView(frame: frame)
    self.channel = channel
    super.init()

    let effect = UIGlassEffect(style: .regular)
    effect.isInteractive = interactive
    effect.tintColor = tint.map { UIColor(Color(argb: $0)) }

    let glass = UIVisualEffectView(effect: effect)
    glass.cornerConfiguration = .corners(radius: .fixed(radius))
    glass.isUserInteractionEnabled = interactive
    glass.frame = container.bounds.insetBy(dx: outset, dy: outset)
    glass.translatesAutoresizingMaskIntoConstraints = false
    container.backgroundColor = .clear
    container.overrideUserInterfaceStyle = dark ? .dark : .light
    container.addSubview(glass)
    NSLayoutConstraint.activate([
      glass.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: outset),
      glass.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -outset),
      glass.topAnchor.constraint(equalTo: container.topAnchor, constant: outset),
      glass.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -outset),
    ])

    if interactive {
      glass.addGestureRecognizer(
        UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }
  }

  func view() -> UIView { container }

  @objc private func tapped() {
    channel.invokeMethod("tap", arguments: nil)
  }
}

import Flutter
import SwiftUI
import UIKit

/// 네이티브 Liquid Glass 뷰를 등록한다. iOS 26보다 낮으면 뷰를 등록하지 않고,
/// Dart 쪽이 비치지 않는 면으로 그린다(흐림으로 흉내 내지 않는다).
public final class OloidPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "oloid/glass", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "isSupported" else { return result(FlutterMethodNotImplemented) }
      if #available(iOS 26.0, *) { result(true) } else { result(false) }
    }

    guard #available(iOS 26.0, *) else { return }
    let messenger = registrar.messenger()
    registrar.register(
      OloidGlassSurfaceFactory(messenger: messenger),
      withId: OloidGlassSurfaceFactory.viewType,
      // 손을 뗀 뒤에야 막을지 정한다. 누르는 동안 유리가 손가락을 따라 반응한다.
      gestureRecognizersBlockingPolicy:
        FlutterPlatformViewGestureRecognizersBlockingPolicyWaitUntilTouchesEnded)
    registrar.register(
      OloidGlassButtonFactory(messenger: messenger),
      withId: OloidGlassButtonFactory.viewType)
    registrar.register(
      OloidGlassSegmentedFactory(messenger: messenger),
      withId: OloidGlassSegmentedFactory.viewType)
    registrar.register(
      OloidGlassTabBarFactory(messenger: messenger),
      withId: OloidGlassTabBarFactory.viewType)
    registrar.register(
      OloidGlassPillTabBarFactory(registrar: registrar),
      withId: OloidGlassPillTabBarFactory.viewType,
      // 탭 누르기를 Flutter가 늦추거나 막으면 탭이 선택되지 않는다.
      gestureRecognizersBlockingPolicy:
        FlutterPlatformViewGestureRecognizersBlockingPolicyDoNotBlockGesture)
  }
}

@available(iOS 26.0, *)
extension View {
  func liquidGlass<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
    glassEffect(Glass.regular.tint(tint).interactive(), in: shape)
  }
}

@available(iOS 13.0, *)
extension Color {
  init(argb: Int) {
    self.init(
      .sRGB,
      red: Double((argb >> 16) & 0xFF) / 255,
      green: Double((argb >> 8) & 0xFF) / 255,
      blue: Double(argb & 0xFF) / 255,
      opacity: Double((argb >> 24) & 0xFF) / 255
    )
  }
}

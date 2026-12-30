import Flutter
import SwiftUI
import UIKit

/// 원형 아이콘 버튼을 iOS 네이티브 Liquid Glass로 그린다.
///
/// `OloidGlassButton`이 띄우고 채널로 눌림을 받고 상태를 갱신한다.
@available(iOS 26.0, *)
final class OloidGlassButtonFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "oloid/glass_button"

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    OloidGlassButtonPlatformView(
      viewId: viewId,
      arguments: args as? [String: Any] ?? [:],
      messenger: messenger
    )
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

@available(iOS 26.0, *)
final class OloidGlassButtonModel: ObservableObject {
  @Published var symbol = "circle"
  @Published var label = ""
  @Published var diameter: CGFloat = 44
  @Published var iconSize: CGFloat = 17
  @Published var margin: CGFloat = 4
  @Published var prominent = false
  @Published var enabled = true
  @Published var tint = Color.accentColor
  /// 강조한 버튼 위의 글자·아이콘 색.
  @Published var onTint = Color.white
  @Published var iconColor: Color?
  /// 강조가 아닐 때 유리에 옅게 섞는 색. 뒤가 비치도록 알파를 낮춰 준다.
  @Published var glassTint: Color?
  /// 있으면 원 대신 글자를 함께 담은 캡슐 버튼으로 그린다.
  @Published var title: String?
  @Published var fontSize: CGFloat = 16
  /// 캡슐 버튼에서 글자 앞 아이콘을 보일지.
  @Published var showIcon = true

  var onPressed: (() -> Void)?

  init(arguments: [String: Any]) {
    apply(arguments)
  }

  func apply(_ arguments: [String: Any]) {
    let fallback = arguments["fallbackSymbol"] as? String ?? "circle"
    if let name = arguments["symbol"] as? String {
      symbol = UIImage(systemName: name) != nil ? name : fallback
    }
    if let value = arguments["label"] as? String { label = value }
    if let value = arguments["diameter"] as? Double { diameter = value }
    if let value = arguments["iconSize"] as? Double { iconSize = value }
    if let value = arguments["margin"] as? Double { margin = value }
    if let value = arguments["prominent"] as? Bool { prominent = value }
    if let value = arguments["enabled"] as? Bool { enabled = value }
    if let value = arguments["tint"] as? Int { tint = Color(argb: value) }
    if let value = arguments["onTint"] as? Int { onTint = Color(argb: value) }
    if arguments.keys.contains("title") {
      title = arguments["title"] as? String
    }
    if let value = arguments["fontSize"] as? Double { fontSize = value }
    if let value = arguments["showIcon"] as? Bool { showIcon = value }
    if arguments.keys.contains("glassTint") {
      glassTint = (arguments["glassTint"] as? Int).map { Color(argb: $0) }
    }
    if arguments.keys.contains("iconColor") {
      iconColor = (arguments["iconColor"] as? Int).map { Color(argb: $0) }
    }
  }
}

@available(iOS 26.0, *)
final class OloidGlassButtonPlatformView: NSObject, FlutterPlatformView {
  private let model: OloidGlassButtonModel
  private let channel: FlutterMethodChannel
  private let host: UIHostingController<OloidGlassButtonView>

  init(viewId: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    model = OloidGlassButtonModel(arguments: arguments)
    channel = FlutterMethodChannel(
      name: "\(OloidGlassButtonFactory.viewType)/\(viewId)",
      binaryMessenger: messenger
    )
    host = UIHostingController(rootView: OloidGlassButtonView(model: model))
    host.view.backgroundColor = .clear
    host.view.isOpaque = false
    host.safeAreaRegions = []
    host.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    super.init()

    model.onPressed = { [weak self] in
      self?.channel.invokeMethod("onPressed", arguments: nil)
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "update":
        let arguments = call.arguments as? [String: Any] ?? [:]
        withAnimation(.easeOut(duration: 0.2)) { self.model.apply(arguments) }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView {
    host.view
  }
}

@available(iOS 26.0, *)
struct OloidGlassButtonView: View {
  @ObservedObject var model: OloidGlassButtonModel

  var body: some View {
    if let title = model.title {
      capsule(title)
    } else {
      circle
    }
  }

  private func capsule(_ title: String) -> some View {
    Button {
      model.onPressed?()
    } label: {
      HStack(spacing: 8) {
        if model.showIcon {
          symbolImage.font(.system(size: model.iconSize, weight: .semibold))
        }
        Text(title).font(.system(size: model.fontSize, weight: .bold))
      }
      .foregroundStyle(foreground)
      .frame(maxWidth: .infinity)
      .frame(height: model.diameter)
      .contentShape(Capsule())
    }
    .buttonStyle(.plain)
    .disabled(!model.enabled)
    .liquidGlass(in: Capsule(), tint: glassColor)
    .opacity(model.enabled ? 1 : 0.5)
    .padding(model.margin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .ignoresSafeArea()
    .accessibilityLabel(model.label)
  }

  private var circle: some View {
    Button {
      model.onPressed?()
    } label: {
      symbolImage
        .font(.system(size: model.iconSize, weight: .semibold))
        .foregroundStyle(foreground)
        .frame(width: model.diameter, height: model.diameter)
        .contentShape(Circle())
    }
    .buttonStyle(.plain)
    .disabled(!model.enabled)
    .liquidGlass(in: Circle(), tint: glassColor)
    .opacity(model.enabled ? 1 : 0.5)
    .padding(model.margin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .ignoresSafeArea()
    .accessibilityLabel(model.label)
  }

  private var symbolImage: some View {
    Image(systemName: model.symbol).contentTransition(.symbolEffect(.replace))
  }

  private var glassColor: Color? {
    model.prominent && model.enabled ? model.tint : model.glassTint
  }

  private var foreground: Color {
    if model.prominent && model.enabled { return model.onTint }
    if !model.enabled { return .secondary }
    return model.iconColor ?? .primary
  }
}

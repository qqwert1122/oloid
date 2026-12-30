import Flutter
import SwiftUI
import UIKit

/// 세그먼트 컨트롤을 iOS 네이티브 Liquid Glass로 그린다.
///
/// `OloidGlassSegmentedControl`이 띄우고 채널로 선택 상태를 주고받는다.
@available(iOS 26.0, *)
final class OloidGlassSegmentedFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "oloid/glass_segmented"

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
    OloidGlassSegmentedPlatformView(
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
final class OloidGlassSegmentedModel: ObservableObject {
  struct Item: Identifiable {
    let id: Int
    let label: String
    let symbol: String?
  }

  @Published var items: [Item]
  /// -1이면 아무것도 선택하지 않은 상태로, 선택 표시를 숨긴다.
  @Published var selectedIndex: Int
  @Published var tint: Color
  /// 유리 바탕에 얹는 색. nil이면 맑은 유리 그대로.
  let background: Color?
  /// 선택한 칸의 글자색.
  let selectedLabelColor: Color
  let height: CGFloat
  let margin: CGFloat
  let fontSize: CGFloat

  /// 아무것도 고르지 않았을 때는 숫자를 진하게 보여 눌러 고르게 한다.
  var unselectedColor: Color { selectedIndex < 0 ? .primary : .secondary }

  var onSelect: ((Int) -> Void)?

  init(arguments: [String: Any]) {
    let rawItems = arguments["items"] as? [[String: Any]] ?? []
    items = rawItems.enumerated().map { index, raw in
      let name = raw["symbol"] as? String
      return Item(
        id: index,
        label: raw["label"] as? String ?? "",
        symbol: name.flatMap { UIImage(systemName: $0) != nil ? $0 : nil }
      )
    }
    selectedIndex = arguments["selectedIndex"] as? Int ?? -1
    tint = Color(argb: arguments["tint"] as? Int ?? 0xFF007AFF)
    background = (arguments["background"] as? Int).map { Color(argb: $0) }
    selectedLabelColor =
      (arguments["selectedLabelColor"] as? Int).map { Color(argb: $0) } ?? .white
    height = CGFloat(arguments["height"] as? Double ?? 44)
    margin = CGFloat(arguments["margin"] as? Double ?? 4)
    fontSize = CGFloat(arguments["fontSize"] as? Double ?? 15)
  }
}

@available(iOS 26.0, *)
final class OloidGlassSegmentedPlatformView: NSObject, FlutterPlatformView {
  private let model: OloidGlassSegmentedModel
  private let channel: FlutterMethodChannel
  private let host: UIHostingController<OloidGlassSegmentedView>

  init(viewId: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    model = OloidGlassSegmentedModel(arguments: arguments)
    channel = FlutterMethodChannel(
      name: "\(OloidGlassSegmentedFactory.viewType)/\(viewId)",
      binaryMessenger: messenger
    )
    host = UIHostingController(rootView: OloidGlassSegmentedView(model: model))
    host.view.backgroundColor = .clear
    host.view.isOpaque = false
    host.safeAreaRegions = []
    host.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    super.init()

    model.onSelect = { [weak self] index in
      self?.channel.invokeMethod("onSelected", arguments: index)
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "setSelectedIndex":
        if let index = call.arguments as? Int, index != self.model.selectedIndex {
          withAnimation(OloidGlassSegmentedView.selectionAnimation) {
            self.model.selectedIndex = index
          }
        }
        result(nil)
      case "setTint":
        if let value = call.arguments as? Int { self.model.tint = Color(argb: value) }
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
struct OloidGlassSegmentedView: View {
  static let selectionAnimation = Animation.spring(response: 0.36, dampingFraction: 0.8)

  @ObservedObject var model: OloidGlassSegmentedModel
  @State private var pressedIndex: Int?

  private let selectionFeedback = UISelectionFeedbackGenerator()

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .leading) {
        selectionPill(width: geometry.size.width, height: geometry.size.height)
        HStack(spacing: 0) {
          ForEach(model.items) { item in
            segment(item)
          }
        }
      }
      .contentShape(Rectangle())
      .gesture(
        // 누른 채 좌우로 끌면 선택 표시가 따라오고, 손을 떼면 선택된다.
        DragGesture(minimumDistance: 0)
          .onChanged { value in
            let index = index(at: value.location.x, width: geometry.size.width)
            guard index != pressedIndex else { return }
            if pressedIndex != nil { selectionFeedback.selectionChanged() }
            withAnimation(Self.selectionAnimation) { pressedIndex = index }
          }
          .onEnded { value in
            let index = index(at: value.location.x, width: geometry.size.width)
            withAnimation(Self.selectionAnimation) { pressedIndex = nil }
            select(index)
          }
      )
    }
    .padding(4)
    .frame(height: model.height)
    // 유리 tint는 옅게만 먹어 흰색에 가까운 색은 티가 안 나므로, 유리 밑에
    // 그 색의 캡슐을 직접 깐다.
    .background(Capsule().fill(model.background ?? .clear))
    .liquidGlass(in: Capsule())
    .padding(model.margin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .ignoresSafeArea()
  }

  /// 메인 색 캡슐 하나를 선택한 칸으로 미끄러뜨린다.
  private func selectionPill(width: CGFloat, height: CGFloat) -> some View {
    let count = max(model.items.count, 1)
    let slot = width / CGFloat(count)
    let index = pressedIndex ?? model.selectedIndex
    return Capsule()
      .fill(model.tint)
      .shadow(color: model.tint.opacity(0.35), radius: 6, y: 2)
      .frame(width: slot, height: height)
      .scaleEffect(pressedIndex == nil ? 1 : 0.96)
      .offset(x: slot * CGFloat(max(index, 0)))
      .opacity(index >= 0 ? 1 : 0)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  private func segment(_ item: OloidGlassSegmentedModel.Item) -> some View {
    let isHighlighted = (pressedIndex ?? model.selectedIndex) == item.id
    let isSelected = model.selectedIndex == item.id

    return HStack(spacing: 5) {
      if let symbol = item.symbol {
        Image(systemName: symbol)
          .font(.system(size: 13, weight: .semibold))
      }
      Text(item.label)
        .font(.system(size: model.fontSize, weight: .semibold))
        .lineLimit(1)
    }
    .foregroundStyle(isHighlighted ? model.selectedLabelColor : model.unselectedColor)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(item.label)
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { select(item.id) }
  }

  private func index(at x: CGFloat, width: CGFloat) -> Int {
    guard !model.items.isEmpty, width > 0 else { return model.selectedIndex }
    let slot = width / CGFloat(model.items.count)
    return min(max(Int(x / slot), 0), model.items.count - 1)
  }

  private func select(_ index: Int) {
    let changed = index != model.selectedIndex
    withAnimation(Self.selectionAnimation) { model.selectedIndex = index }
    if changed { model.onSelect?(index) }
  }
}

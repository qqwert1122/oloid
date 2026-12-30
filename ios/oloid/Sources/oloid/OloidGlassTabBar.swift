import Flutter
import SwiftUI
import UIKit

/// `OloidGlassTabBar`가 띄우는 하단 탭 바. 탭 캡슐과 선택적인 추가 버튼을 그린다.
@available(iOS 26.0, *)
final class OloidGlassTabBarFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "oloid/glass_tab_bar"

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
    OloidGlassTabBarPlatformView(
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
final class OloidGlassTabBarModel: ObservableObject {
  struct Item: Identifiable {
    let id: Int
    let label: String
    let symbol: String
    let selectedSymbol: String
  }

  @Published var items: [Item]
  @Published var selectedIndex: Int
  let tint: Color
  /// 없으면 추가 버튼을 그리지 않는다.
  let addLabel: String?

  var onSelect: ((Int) -> Void)?
  var onAdd: (() -> Void)?

  init(arguments: [String: Any]) {
    let rawItems = arguments["items"] as? [[String: Any]] ?? []
    items = rawItems.enumerated().map { index, raw in
      // 구버전 iOS에 없는 SF Symbol은 fallbackSymbol로 바꾼다.
      let fallback = raw["fallbackSymbol"] as? String ?? "circle"
      let symbol = Self.resolve(raw["symbol"] as? String, fallback: fallback)
      return Item(
        id: index,
        label: raw["label"] as? String ?? "",
        symbol: symbol,
        selectedSymbol: Self.resolve(raw["selectedSymbol"] as? String, fallback: symbol)
      )
    }
    selectedIndex = arguments["selectedIndex"] as? Int ?? 0
    tint = Color(argb: arguments["tint"] as? Int ?? 0xFF007AFF)
    addLabel = arguments["addLabel"] as? String
  }

  private static func resolve(_ name: String?, fallback: String) -> String {
    guard let name, UIImage(systemName: name) != nil else { return fallback }
    return name
  }
}

@available(iOS 26.0, *)
final class OloidGlassTabBarPlatformView: NSObject, FlutterPlatformView {
  private let model: OloidGlassTabBarModel
  private let channel: FlutterMethodChannel
  private let host: UIHostingController<OloidGlassTabBarView>

  init(viewId: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    model = OloidGlassTabBarModel(arguments: arguments)
    channel = FlutterMethodChannel(
      name: "\(OloidGlassTabBarFactory.viewType)/\(viewId)",
      binaryMessenger: messenger
    )
    host = UIHostingController(rootView: OloidGlassTabBarView(model: model))
    host.view.backgroundColor = .clear
    host.view.isOpaque = false
    host.safeAreaRegions = []
    host.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    super.init()

    model.onSelect = { [weak self] index in
      self?.channel.invokeMethod("onTabSelected", arguments: index)
    }
    model.onAdd = { [weak self] in
      self?.channel.invokeMethod("onAddPressed", arguments: nil)
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "setSelectedIndex":
        if let index = call.arguments as? Int, index != self.model.selectedIndex {
          withAnimation(OloidGlassTabBarView.selectionAnimation) {
            self.model.selectedIndex = index
          }
        }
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
struct OloidGlassTabBarView: View {
  static let selectionAnimation = Animation.spring(response: 0.38, dampingFraction: 0.78)

  /// Flutter 위젯과 맞춰야 하는 치수. lib/src/glass/glass_tab_bar.dart 참고.
  static let barHeight: CGFloat = 62
  static let glassMargin: CGFloat = 10
  static let spacing: CGFloat = 12

  @ObservedObject var model: OloidGlassTabBarModel
  @State private var pressedIndex: Int?

  private let selectionFeedback = UISelectionFeedbackGenerator()

  var body: some View {
    glassGroup
      .padding(Self.glassMargin)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .ignoresSafeArea()
  }

  private var glassGroup: some View {
    GlassEffectContainer(spacing: Self.spacing) { row }
  }

  private var row: some View {
    HStack(spacing: Self.spacing) {
      tabs
      if model.addLabel != nil { addButton }
    }
    .frame(height: Self.barHeight)
  }

  // MARK: Tabs

  private var tabs: some View {
    GeometryReader { geometry in
      ZStack(alignment: .leading) {
        selectionPill(width: geometry.size.width, height: geometry.size.height)
        HStack(spacing: 0) {
          ForEach(model.items) { item in
            tabItem(item)
          }
        }
      }
      .contentShape(Rectangle())
      .gesture(
        // iOS 탭 바처럼 누른 채 좌우로 끌면 선택 표시가 따라오고, 손을 떼면 선택된다.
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
    .frame(maxWidth: .infinity)
    .frame(height: Self.barHeight)
    .liquidGlass(in: Capsule())
  }

  /// 선택 표시 하나를 탭 위치로 미끄러뜨린다. 탭마다 따로 그리지 않아 아이콘이 깜빡이지 않는다.
  private func selectionPill(width: CGFloat, height: CGFloat) -> some View {
    let count = max(model.items.count, 1)
    let slot = width / CGFloat(count)
    let index = pressedIndex ?? model.selectedIndex
    return Capsule()
      .fill(Color.primary.opacity(pressedIndex == nil ? 0.08 : 0.12))
      .frame(width: slot, height: height)
      .scaleEffect(pressedIndex == nil ? 1 : 1.06)
      .offset(x: slot * CGFloat(index))
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  private func tabItem(_ item: OloidGlassTabBarModel.Item) -> some View {
    let isHighlighted = (pressedIndex ?? model.selectedIndex) == item.id
    let isSelected = model.selectedIndex == item.id

    return VStack(spacing: 3) {
      symbolImage(isHighlighted ? item.selectedSymbol : item.symbol)
        .font(.system(size: 19, weight: .medium))
        .frame(height: 24)
      Text(item.label)
        .font(.system(size: 10, weight: .semibold))
        .lineLimit(1)
    }
    .foregroundStyle(isHighlighted ? model.tint : Color.primary)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(item.label)
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { select(item.id) }
  }

  private func symbolImage(_ name: String) -> some View {
    Image(systemName: name).contentTransition(.symbolEffect(.replace))
  }

  private func index(at x: CGFloat, width: CGFloat) -> Int {
    guard !model.items.isEmpty, width > 0 else { return model.selectedIndex }
    let slot = width / CGFloat(model.items.count)
    return min(max(Int(x / slot), 0), model.items.count - 1)
  }

  private func select(_ index: Int) {
    withAnimation(Self.selectionAnimation) { model.selectedIndex = index }
    model.onSelect?(index)
  }

  // MARK: Add button

  private var addButton: some View {
    Button {
      model.onAdd?()
    } label: {
      Image(systemName: "plus")
        .font(.system(size: 22, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: Self.barHeight, height: Self.barHeight)
        .contentShape(Circle())
    }
    .buttonStyle(.plain)
    .liquidGlass(in: Circle(), tint: model.tint)
    .accessibilityLabel(model.addLabel ?? "")
  }
}

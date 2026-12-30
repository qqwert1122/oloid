import CoreText
import Flutter
import UIKit

/// 배경 없이 아이콘만 있는 하단 바(`lib/src/glass/glass_pill_tab_bar.dart`).
///
/// 선택한 탭 뒤에만 회색 알약이 있다. 탭이 바뀌면 알약이 시스템 리퀴드
/// 글래스(`UIGlassEffect`)로 바뀌며 커졌다가, 새 탭에 닿으면 다시 작아져 알약으로
/// 돌아온다. 굴절과 빛은 흉내 내지 않고 iOS가 그린다.
@available(iOS 26.0, *)
final class OloidGlassPillTabBarFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "oloid/glass_pill_tab_bar"

  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    OloidGlassPillTabBarView(
      frame: frame,
      arguments: args as? [String: Any] ?? [:],
      registrar: registrar,
      channel: FlutterMethodChannel(
        name: "\(OloidGlassPillTabBarFactory.viewType)/\(viewId)",
        binaryMessenger: registrar.messenger()
      )
    )
  }
}

@available(iOS 26.0, *)
private final class OloidGlassPillTabBarView: NSObject, FlutterPlatformView {
  private let bar: GlassPillBar
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    arguments: [String: Any],
    registrar: FlutterPluginRegistrar,
    channel: FlutterMethodChannel
  ) {
    let size = arguments["iconSize"] as? Double ?? 20
    let icons = arguments["icons"] as? [[String: Any]] ?? []
    bar = GlassPillBar(
      frame: frame,
      icons: icons.map { icon in
        guard let codePoint = icon["codePoint"] as? Int,
          let font = Self.iconFont(icon, size: size, registrar: registrar)
        else { return nil }
        return Self.icon(codePoint: codePoint, font: font)
      },
      barHeight: arguments["barHeight"] as? Double ?? 56,
      itemWidth: arguments["itemWidth"] as? Double ?? 82
    )
    self.channel = channel
    super.init()

    bar.onSelect = { [weak self] index in
      self?.channel.invokeMethod("select", arguments: index)
    }
    apply(arguments, animated: false)

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.apply(call.arguments as? [String: Any] ?? [:], animated: true)
      result(nil)
    }
  }

  func view() -> UIView { bar }

  /// 선택한 탭, 스크린리더 이름, 앱에서 고른 밝기와 색을 맞춘다.
  private func apply(_ arguments: [String: Any], animated: Bool) {
    if let labels = arguments["labels"] as? [String] { bar.setLabels(labels) }
    if let isDark = arguments["isDark"] as? Bool {
      bar.overrideUserInterfaceStyle = isDark ? .dark : .light
    }
    if let tint = arguments["tint"] as? Int { bar.tintColor = Self.color(tint) }
    if let pill = arguments["pill"] as? Int { bar.pillColor = Self.color(pill) }
    if let index = arguments["selectedIndex"] as? Int {
      bar.select(index, animated: animated)
    }
  }

  private static func color(_ argb: Int) -> UIColor {
    UIColor(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: 1
    )
  }

  /// Flutter 화면과 같은 Font Awesome 글꼴 파일을 앱 번들에서 읽는다.
  private static func iconFont(
    _ icon: [String: Any], size: Double, registrar: FlutterPluginRegistrar
  ) -> CTFont? {
    guard let asset = icon["fontAsset"] as? String,
      let package = icon["fontPackage"] as? String,
      let path = Bundle.main.path(
        forResource: registrar.lookupKey(forAsset: asset, fromPackage: package),
        ofType: nil
      ),
      let provider = CGDataProvider(url: URL(fileURLWithPath: path) as CFURL),
      let font = CGFont(provider)
    else { return nil }
    return CTFontCreateWithGraphicsFont(font, size, nil, nil)
  }

  private static func icon(codePoint: Int, font: CTFont) -> UIImage? {
    guard let scalar = Unicode.Scalar(UInt32(codePoint)) else { return nil }
    var characters = Array(String(scalar).utf16)
    var glyphs = [CGGlyph](repeating: 0, count: characters.count)
    guard CTFontGetGlyphsForCharacters(font, &characters, &glyphs, characters.count),
      let path = CTFontCreatePathForGlyph(font, glyphs[0], nil)
    else { return nil }

    // 글꼴 좌표는 위가 +y라 뒤집고, 그려진 모양에 딱 맞게 자른다.
    let bounds = path.boundingBoxOfPath
    let size = CGSize(width: ceil(bounds.width), height: ceil(bounds.height))
    return UIGraphicsImageRenderer(size: size).image { context in
      let cg = context.cgContext
      cg.translateBy(
        x: (size.width - bounds.width) / 2 - bounds.minX,
        y: (size.height + bounds.height) / 2 + bounds.minY
      )
      cg.scaleBy(x: 1, y: -1)
      cg.addPath(path)
      cg.fillPath()
    }.withRenderingMode(.alwaysTemplate)
  }
}

/// 배경 없는 바와 아이콘, 그 사이를 옮겨 다니는 알약.
@available(iOS 26.0, *)
private final class GlassPillBar: UIView {
  private static let pillSize = CGSize(width: 64, height: 40)
  /// 커졌을 때도 바 높이(56)를 넘지 않는다.
  private static let liftedScale: CGFloat = 1.375

  var onSelect: ((Int) -> Void)?
  var pillColor: UIColor? {
    get { pill.backgroundColor }
    set { pill.backgroundColor = newValue }
  }

  private let barHeight: CGFloat
  private let itemWidth: CGFloat
  private let items: [UIControl]
  /// 움직이는 동안에만 유리가 된다. 아이콘이 번지지 않게 아이콘 뒤에 둔다.
  private let glass = UIVisualEffectView(effect: nil)
  /// 유리 안에 담긴 회색 알약. 유리만 두면 흰 바 위에서 보이지 않는다.
  private let pill = UIView()
  private var selectedIndex = 0
  /// 움직이는 중에 다른 탭을 고르면 앞선 움직임의 마무리를 버린다.
  private var moveID = 0

  init(frame: CGRect, icons: [UIImage?], barHeight: CGFloat, itemWidth: CGFloat) {
    self.barHeight = barHeight
    self.itemWidth = itemWidth
    items = icons.map { icon in
      let item = UIControl()
      let image = UIImageView(image: icon)
      image.contentMode = .center
      image.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      item.addSubview(image)
      item.isAccessibilityElement = true
      return item
    }
    super.init(frame: frame)

    backgroundColor = .clear

    glass.bounds.size = Self.pillSize
    glass.cornerConfiguration = .capsule()
    glass.isUserInteractionEnabled = false
    addSubview(glass)

    pill.frame = glass.bounds
    pill.layer.cornerCurve = .continuous
    pill.layer.cornerRadius = Self.pillSize.height / 2
    glass.contentView.addSubview(pill)

    for (index, item) in items.enumerated() {
      item.addAction(
        UIAction { [weak self] _ in
          self?.select(index, animated: true)
          self?.onSelect?(index)
        },
        for: .touchUpInside
      )
      addSubview(item)
    }

    accessibilityTraits = .tabBar
    updateItems()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  override func layoutSubviews() {
    super.layoutSubviews()
    let width = min(itemWidth, bounds.width / CGFloat(max(items.count, 1)))
    let left = (bounds.width - width * CGFloat(items.count)) / 2
    for (index, item) in items.enumerated() {
      let frame = CGRect(x: left + width * CGFloat(index), y: 0, width: width, height: barHeight)
      guard item.frame != frame else { continue }
      item.frame = frame
      item.subviews.first?.frame = item.bounds
      if index == selectedIndex { placePill() }
    }
  }

  func setLabels(_ labels: [String]) {
    for (item, label) in zip(items, labels) { item.accessibilityLabel = label }
  }

  func select(_ index: Int, animated: Bool) {
    guard items.indices.contains(index), index != selectedIndex else { return }
    selectedIndex = index
    moveID += 1
    guard animated, window != nil, !UIAccessibility.isReduceMotionEnabled else {
      updateItems()
      settle()
      placePill()
      return
    }

    let id = moveID
    UIView.animate(
      springDuration: 0.5, bounce: 0.12, options: [.beginFromCurrentState, .allowUserInteraction]
    ) {
      self.placePill()
      self.updateItems()
    }
    UIView.animate(
      withDuration: 0.2, delay: 0,
      options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut]
    ) {
      self.lift()
    } completion: { _ in
      guard id == self.moveID else { return }
      UIView.animate(
        springDuration: 0.45, bounce: 0.25, options: [.beginFromCurrentState, .allowUserInteraction]
      ) {
        self.settle()
      }
    }
  }

  private func placePill() {
    glass.center = items[selectedIndex].center
  }

  /// 크기를 바꾸지 않고 통째로 확대해야 움직이는 동안에도 모서리가 둥글다.
  private func lift() {
    glass.effect = UIGlassEffect(style: .clear)
    glass.transform = CGAffineTransform(scaleX: Self.liftedScale, y: Self.liftedScale)
    pill.alpha = 0.6
  }

  private func settle() {
    glass.effect = nil
    glass.transform = .identity
    pill.alpha = 1
  }

  private func updateItems() {
    for (index, item) in items.enumerated() {
      let isSelected = index == selectedIndex
      item.subviews.first?.alpha = isSelected ? 1 : 0.5
      item.accessibilityTraits = isSelected ? [.button, .selected] : .button
    }
  }
}

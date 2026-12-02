import SwiftUI

enum Ink {
  static let background = Color(red: 10 / 255, green: 10 / 255, blue: 12 / 255)
  static let surface = Color(red: 25 / 255, green: 25 / 255, blue: 29 / 255)
  static let white = Color(red: 245 / 255, green: 244 / 255, blue: 242 / 255)
  static let silver = Color(red: 191 / 255, green: 194 / 255, blue: 201 / 255)
  static let red = Color(red: 224 / 255, green: 0, blue: 36 / 255)
  static let shadow = Color(red: 130 / 255, green: 0, blue: 24 / 255)
}

struct BankCard: View {
  let profile: Profile
  let locked: Bool
  var open: (() -> Void)? = nil
  @State private var drag = CGSize.zero
  @State private var sweep: CGFloat = 0
  @Environment(\.accessibilityReduceMotion) private var reduce
  private var x: CGFloat { reduce ? 0 : max(-1, min(1, drag.width / 90)) }
  private var y: CGFloat { reduce ? 0 : max(-1, min(1, drag.height / 90)) }
  private var face: some View {
    VStack(alignment: .leading, spacing: 22) {
      HStack {
        Text("KN FINANCE").font(.headline).tracking(2)
        Spacer()
        Image(systemName: locked ? "lock.fill" : "wave.3.right").font(.title2)
      }
      LinearGradient(
        colors: [.gray, .white, Ink.silver, .gray],
        startPoint: .init(x: locked ? 0 : 0.2 + x * 0.5 + sweep, y: 0), endPoint: .bottomTrailing
      )
      .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
      .frame(width: 76, height: 76).shadow(color: .black, radius: 1, y: 1)
      HStack {
        Text("••••  " + profile.digits).monospacedDigit()
        Spacer()
        Text("TJS").font(.caption.bold())
      }
    }
    .padding(22).foregroundStyle(Ink.silver)
    .background(
      LinearGradient(
        colors: [Color(white: 0.24), Ink.surface, Color(white: 0.14)], startPoint: .topLeading,
        endPoint: .bottomTrailing)
    )
    .clipShape(.rect(cornerRadius: 19))
    .overlay(RoundedRectangle(cornerRadius: 19).stroke(Ink.silver.opacity(0.28), lineWidth: 1))
    .background(
      RoundedRectangle(cornerRadius: 19).fill(locked ? Ink.surface : Ink.shadow).offset(
        x: 1 + abs(x) * 3, y: 2 + abs(y) * 2)
    )
    .rotation3DEffect(.degrees(-y * 7), axis: (1, 0, 0))
    .rotation3DEffect(.degrees(x * 9), axis: (0, 1, 0))
  }
  var body: some View {
    face.contentShape(Rectangle())
      .overlay {
        CardTouchSurface(onTap: open) { delta in
          if delta == .zero {
            withAnimation(reduce ? nil : .snappy(duration: 0.24)) { drag = .zero }
          } else {
            drag = delta
          }
        }.accessibilityHidden(true)
      }
      .accessibilityElement(children: .ignore)
      .accessibilityAddTraits(open == nil ? .isImage : .isButton)
      .accessibilityActions { if let open { Button("Детали карты", action: open) } }
      .onChange(of: locked) { _, now in
        guard !now && !reduce else { return }
        withAnimation(.easeInOut(duration: 0.3).repeatCount(2, autoreverses: true)) { sweep = 1 }
      }
      .onChange(of: locked) { _, now in
        if now { sweep = 0 }
      }
      .accessibilityLabel(
        "Детали карты, " + profile.digits + (locked ? ", карта заблокирована" : ", карта активна"))
  }
}

// The scroll view waits for a pan starting on the card. Touches elsewhere scroll normally.
private struct CardTouchSurface: UIViewRepresentable {
  var onTap: (() -> Void)?
  var onDrag: (CGSize) -> Void
  func makeCoordinator() -> Coordinator { Coordinator(self) }
  func makeUIView(context: Context) -> UIView {
    let view = TouchView()
    let target = context.coordinator
    let pan = UIPanGestureRecognizer(target: target, action: #selector(Coordinator.pan(_:)))
    view.pan = pan
    view.addGestureRecognizer(pan)
    if onTap != nil {
      let tap = UITapGestureRecognizer(target: target, action: #selector(Coordinator.tap))
      tap.require(toFail: pan)
      view.addGestureRecognizer(tap)
    }
    return view
  }
  func updateUIView(_ view: UIView, context: Context) { context.coordinator.surface = self }
  final class TouchView: UIView {
    var pan: UIPanGestureRecognizer?
    override func didMoveToWindow() {
      super.didMoveToWindow()
      guard window != nil, let pan else { return }
      var parent = superview
      while let ancestor = parent {
        if let scroll = ancestor as? UIScrollView {
          scroll.panGestureRecognizer.require(toFail: pan)
        }
        parent = ancestor.superview
      }
    }
  }
  final class Coordinator: NSObject {
    var surface: CardTouchSurface
    init(_ surface: CardTouchSurface) { self.surface = surface }
    @objc func tap() { surface.onTap?() }
    @objc func pan(_ gesture: UIPanGestureRecognizer) {
      let p = gesture.translation(in: gesture.view)
      surface.onDrag(gesture.state == .changed ? CGSize(width: p.x, height: p.y) : .zero)
    }
  }
}

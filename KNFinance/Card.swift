//
//  Card.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import SwiftUI

// The scroll view waits for a pan starting on the card. Touches elsewhere scroll normally.
struct CardTouchSurface: UIViewRepresentable {
  var onTap: (CGPoint) -> Void
  var onEnd: (CGSize, CGFloat) -> Void
  var onDrag: (CGSize) -> Void
  func makeCoordinator() -> Coordinator { Coordinator(self) }
  func makeUIView(context: Context) -> UIView {
    let view = TouchView()
    let target = context.coordinator
    let pan = UIPanGestureRecognizer(target: target, action: #selector(Coordinator.pan(_:)))
    view.pan = pan
    view.addGestureRecognizer(pan)
    let tap = UITapGestureRecognizer(target: target, action: #selector(Coordinator.tap(_:)))
    tap.require(toFail: pan)
    view.addGestureRecognizer(tap)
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
    @objc func tap(_ gesture: UITapGestureRecognizer) {
      surface.onTap(gesture.location(in: gesture.view))
    }
    @objc func pan(_ gesture: UIPanGestureRecognizer) {
      let p = gesture.translation(in: gesture.view)
      let delta = CGSize(width: p.x, height: p.y)
      switch gesture.state {
      case .changed: surface.onDrag(delta)
      case .ended: surface.onEnd(delta, gesture.velocity(in: gesture.view).x)
      case .cancelled, .failed: surface.onEnd(.zero, 0)
      default: break
      }
    }
  }
}

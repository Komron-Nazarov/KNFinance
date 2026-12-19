//
//  Analytics3D.swift
//  KNFinance
//
//  Объёмные диаграммы аналитики: 3D-кольцо категорий и 3D-башни по дням недели.
//  Собственная проекция на Canvas: вращение пальцем, рост при появлении,
//  выдвижение выбранного сектора и мягкое освещение граней.
//

import SwiftUI

/// Точка в пространстве сцены: y смотрит вверх, z к зрителю.
struct Point3: Equatable {
  var x, y, z: Double
}

/// Ортографическая камера, смотрящая на сцену сверху под углом.
struct Camera3D {
  var yaw: Double
  var pitch: Double = 0.62
  var scale: Double
  var center: CGPoint

  private func rotated(_ p: Point3) -> Point3 {
    Point3(x: p.x * cos(yaw) - p.z * sin(yaw), y: p.y, z: p.x * sin(yaw) + p.z * cos(yaw))
  }

  func project(_ p: Point3) -> CGPoint {
    let r = rotated(p)
    return CGPoint(x: center.x + r.x * scale,
                   y: center.y + (-r.y * cos(pitch) + r.z * sin(pitch)) * scale)
  }

  /// Чем больше, тем ближе к зрителю.
  func depth(_ p: Point3) -> Double {
    let r = rotated(p)
    return r.z * cos(pitch) + r.y * sin(pitch)
  }

  /// Освещённость грани с нормалью `n` (0…1).
  func light(_ n: Point3) -> Double {
    let r = rotated(n)
    // Свет сверху-слева-спереди в координатах экрана.
    let l = (x: -0.35, y: 0.8, z: 0.48)
    let dot = r.x * l.x + r.y * l.y + r.z * l.z
    return 0.5 + 0.5 * max(0, dot)
  }

  /// Грань смотрит на зрителя.
  func faces(_ n: Point3) -> Bool {
    let r = rotated(n)
    return r.z * cos(pitch) + r.y * sin(pitch) > 0.001
  }
}

/// Грань для рисования «по художнику»: сначала дальние, затем ближние.
struct Face3D {
  var points: [CGPoint]
  var depth: Double
  var color: Color
  var shade: Double
  var top = false
}

enum Renderer3D {
  static func draw(_ faces: [Face3D], in context: inout GraphicsContext) {
    for face in faces.sorted(by: { $0.depth < $1.depth }) {
      var path = Path()
      path.addLines(face.points)
      path.closeSubpath()
      context.fill(path, with: .color(face.color))
      if face.top {
        let bounds = path.boundingRect
        context.fill(path, with: .linearGradient(
          Gradient(colors: [.white.opacity(0.28), .clear]),
          startPoint: CGPoint(x: bounds.minX, y: bounds.minY),
          endPoint: CGPoint(x: bounds.midX, y: bounds.maxY)))
      }
      context.fill(path, with: .color(.black.opacity((1 - face.shade) * 0.85)))
      context.stroke(path, with: .color(.white.opacity(face.top ? 0.18 : 0.06)), lineWidth: 0.5)
    }
  }

  static func ease(_ t: Double) -> Double {
    let x = max(0, min(1, t))
    return 1 - pow(1 - x, 3)
  }
}

/// 3D-кольцо трат по категориям.
struct Pie3DChart: View {
  let spends: [CategorySpend]
  @Binding var selected: SpendCategory?
  /// Перезапуск анимации роста (например, при смене месяца).
  var replay: Int = 0
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var start = Date.now
  @State private var selectedAt = Date.distantPast
  @State private var yaw = 0.6
  @State private var dragYaw = 0.0
  @State private var dragging = false

  private var total: Double { Double(spends.reduce(0) { $0 + $1.amount }) }

  var body: some View {
    TimelineView(.animation(paused: reduce)) { timeline in
      let time = timeline.date.timeIntervalSince(start)
      let grow = reduce ? 1 : Renderer3D.ease(time / 1.0)
      let spin = reduce || dragging ? 0 : time * 0.12
      let pop = reduce ? 1 : Renderer3D.ease(timeline.date.timeIntervalSince(selectedAt) / 0.35)
      Canvas { context, size in
        let camera = Camera3D(yaw: yaw + dragYaw + spin, scale: min(size.width, size.height / 0.78) * 0.42,
                              center: CGPoint(x: size.width / 2, y: size.height * 0.46))
        // Тень под кольцом.
        let shadow = CGRect(x: size.width / 2 - camera.scale * 1.05, y: size.height * 0.46 + camera.scale * 0.42,
                            width: camera.scale * 2.1, height: camera.scale * 0.5)
        context.fill(Path(ellipseIn: shadow), with: .radialGradient(
          Gradient(colors: [.black.opacity(0.28), .clear]),
          center: CGPoint(x: shadow.midX, y: shadow.midY), startRadius: 0, endRadius: shadow.width / 2))
        Renderer3D.draw(faces(camera: camera, grow: grow, pop: pop), in: &context)
      }
    }
    .contentShape(Rectangle())
    .gesture(
      DragGesture(minimumDistance: 4)
        .onChanged { value in
          dragging = true
          dragYaw = -value.translation.width / 90
        }
        .onEnded { _ in
          yaw += dragYaw
          dragYaw = 0
          dragging = false
          start = Date.now.addingTimeInterval(-2)
        }
    )
    .onTapGesture { cycle() }
    .onChange(of: selected) { selectedAt = .now }
    .onChange(of: replay) { start = .now }
    .accessibilityElement()
    .accessibilityLabel("Объёмная диаграмма расходов. Касание выбирает следующую категорию.")
    .accessibilityAddTraits(.isButton)
  }

  private func cycle() {
    guard !spends.isEmpty else { return }
    if let selected, let index = spends.firstIndex(where: { $0.category == selected }) {
      self.selected = index + 1 < spends.count ? spends[index + 1].category : nil
    } else {
      selected = spends.first?.category
    }
  }

  private func faces(camera: Camera3D, grow: Double, pop: Double) -> [Face3D] {
    let outer = 1.0, inner = 0.52
    var result: [Face3D] = []
    let items: [(category: SpendCategory, share: Double)] = total > 0
      ? spends.map { ($0.category, Double($0.amount) / total) }
      : [(.transfers, 1)]
    var angle = -Double.pi / 2
    for item in items {
      let sweep = item.share * 2 * .pi * grow
      let gap = items.count > 1 ? min(0.03, sweep * 0.2) : 0
      let a0 = angle + gap, a1 = angle + sweep - gap
      angle += sweep
      guard a1 > a0 else { continue }
      let isSelected = selected == item.category
      let mid = (a0 + a1) / 2
      let lift = isSelected ? 0.12 * pop : 0
      let dx = cos(mid) * lift, dz = sin(mid) * lift
      let height = (isSelected ? 0.34 : 0.24) * grow
      let color = total > 0 ? item.category.tint : Color.primary.opacity(0.12)
      let steps = max(2, Int((a1 - a0) / 0.08))
      let angles = (0...steps).map { a0 + (a1 - a0) * Double($0) / Double(steps) }
      func point(_ a: Double, _ r: Double, _ y: Double) -> Point3 {
        Point3(x: cos(a) * r + dx, y: y, z: sin(a) * r + dz)
      }
      func face(_ pts: [Point3], normal: Point3, top: Bool = false) {
        guard top || camera.faces(normal) else { return }
        let depth = pts.reduce(0) { $0 + camera.depth($1) } / Double(pts.count)
        result.append(Face3D(points: pts.map(camera.project), depth: depth + (top ? 0.001 : 0),
                             color: color, shade: top ? 1 : camera.light(normal), top: top))
      }
      for index in 0..<steps {
        let b0 = angles[index], b1 = angles[index + 1], bm = (b0 + b1) / 2
        face([point(b0, outer, 0), point(b1, outer, 0), point(b1, outer, height), point(b0, outer, height)],
             normal: Point3(x: cos(bm), y: 0, z: sin(bm)))
        face([point(b0, inner, 0), point(b1, inner, 0), point(b1, inner, height), point(b0, inner, height)],
             normal: Point3(x: -cos(bm), y: 0, z: -sin(bm)))
      }
      face([point(a0, inner, 0), point(a0, outer, 0), point(a0, outer, height), point(a0, inner, height)],
           normal: Point3(x: sin(a0), y: 0, z: -cos(a0)))
      face([point(a1, inner, 0), point(a1, outer, 0), point(a1, outer, height), point(a1, inner, height)],
           normal: Point3(x: -sin(a1), y: 0, z: cos(a1)))
      let top = angles.map { point($0, outer, height) } + angles.reversed().map { point($0, inner, height) }
      // Верх рисуем поверх своих стенок, но под гранями более близких секторов.
      let topDepth = camera.depth(point(mid, (outer + inner) / 2, height))
      result.append(Face3D(points: top.map(camera.project), depth: topDepth,
                           color: color, shade: 1, top: true))
    }
    return result
  }
}

/// 3D-башни: траты по дням недели за месяц.
struct Towers3DChart: View {
  /// Семь значений, понедельник…воскресенье.
  let values: [Int64]
  var replay: Int = 0
  @Environment(\.accessibilityReduceMotion) private var reduce
  @Environment(\.colorScheme) private var scheme
  @State private var start = Date.now
  @State private var yaw = -0.5
  @State private var dragYaw = 0.0

  private let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

  var body: some View {
    TimelineView(.animation(paused: reduce)) { timeline in
      let time = timeline.date.timeIntervalSince(start)
      Canvas { context, size in
        let camera = Camera3D(yaw: yaw + dragYaw, pitch: 0.5, scale: size.width / 8.6,
                              center: CGPoint(x: size.width / 2, y: size.height * 0.66))
        let peak = Double(max(1, values.max() ?? 1))
        // Пол-сетка.
        for index in -4...4 {
          let a = camera.project(Point3(x: Double(index), y: 0, z: -1.2))
          let b = camera.project(Point3(x: Double(index), y: 0, z: 1.2))
          context.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(.primary.opacity(0.06)), lineWidth: 0.5)
        }
        for z in [-1.2, 0, 1.2] {
          let a = camera.project(Point3(x: -4, y: 0, z: z))
          let b = camera.project(Point3(x: 4, y: 0, z: z))
          context.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(.primary.opacity(0.06)), lineWidth: 0.5)
        }
        var boxes: [(depth: Double, faces: [Face3D])] = []
        let best = values.firstIndex(of: values.max() ?? 0)
        for (index, value) in values.enumerated() {
          let grow = reduce ? 1 : Renderer3D.ease((time - Double(index) * 0.06) / 0.8)
          let height = max(0.06, Double(value) / peak * 3.2) * grow
          let x = Double(index - 3) * 1.05, w = 0.36
          let color = index == best && value > 0 ? Ink.red : (scheme == .dark ? Color(white: 0.62) : Color(white: 0.55))
          boxes.append((camera.depth(Point3(x: x, y: 0, z: 0)),
                        box(x: x, w: w, h: height, camera: camera, color: color)))
        }
        // Башни не пересекаются: рисуем от дальней к ближней, внутри башни верх последним.
        for item in boxes.sorted(by: { $0.depth < $1.depth }) {
          Renderer3D.draw(item.faces, in: &context)
        }
        for (index, value) in values.enumerated() {
          let x = Double(index - 3) * 1.05
          let label = camera.project(Point3(x: x, y: 0, z: 1.0))
          context.draw(Text(days[index]).font(.caption2.weight(.semibold)).foregroundStyle(.secondary),
                       at: CGPoint(x: label.x, y: label.y + 10))
          if value > 0 && index == best {
            let grow = reduce ? 1 : Renderer3D.ease((time - 0.5) / 0.6)
            let topPoint = camera.project(Point3(x: x, y: Double(value) / peak * 3.2 + 0.4, z: 0))
            context.opacity = grow
            context.draw(Text(money(value)).font(.caption.weight(.bold)).foregroundStyle(Ink.red),
                         at: topPoint)
            context.opacity = 1
          }
        }
      }
    }
    .contentShape(Rectangle())
    .gesture(
      DragGesture(minimumDistance: 4)
        .onChanged { dragYaw = max(-1.1, min(1.1, -$0.translation.width / 120 + yaw)) - yaw }
        .onEnded { _ in yaw += dragYaw; dragYaw = 0 }
    )
    .onChange(of: replay) { start = .now }
    .accessibilityElement()
    .accessibilityLabel("Траты по дням недели: " + zip(days, values).map { "\($0) \(money($1))" }.joined(separator: ", "))
  }

  private func box(x: Double, w: Double, h: Double, camera: Camera3D, color: Color) -> [Face3D] {
    let z = 0.0, d = w
    let p = { (dx: Double, y: Double, dz: Double) in Point3(x: x + dx, y: y, z: z + dz) }
    let sides: [([Point3], Point3)] = [
      ([p(-w, 0, d), p(w, 0, d), p(w, h, d), p(-w, h, d)], Point3(x: 0, y: 0, z: 1)),
      ([p(w, 0, -d), p(-w, 0, -d), p(-w, h, -d), p(w, h, -d)], Point3(x: 0, y: 0, z: -1)),
      ([p(w, 0, d), p(w, 0, -d), p(w, h, -d), p(w, h, d)], Point3(x: 1, y: 0, z: 0)),
      ([p(-w, 0, -d), p(-w, 0, d), p(-w, h, d), p(-w, h, -d)], Point3(x: -1, y: 0, z: 0)),
    ]
    var faces: [Face3D] = []
    for (pts, normal) in sides where camera.faces(normal) {
      let depth = pts.reduce(0) { $0 + camera.depth($1) } / 4
      faces.append(Face3D(points: pts.map(camera.project), depth: depth, color: color, shade: camera.light(normal)))
    }
    let top = [p(-w, h, d), p(w, h, d), p(w, h, -d), p(-w, h, -d)]
    faces.append(Face3D(points: top.map(camera.project), depth: .greatestFiniteMagnitude,
                        color: color, shade: 1, top: true))
    return faces
  }
}

extension CategorySpend {
  /// Траты месяца по дням недели (Пн…Вс).
  static func weekdays(
    _ operations: [Operation], profile: Profile, month: Date, calendar: Calendar = .current
  ) -> [Int64] {
    var result = Array(repeating: Int64(0), count: 7)
    guard let interval = calendar.dateInterval(of: .month, for: month) else { return result }
    for op in operations where op.sender == profile.rawValue && interval.contains(op.time) {
      // weekday: 1 = воскресенье … 7 = суббота → индекс с понедельника.
      let index = (calendar.component(.weekday, from: op.time) + 5) % 7
      result[index] += op.amount
    }
    return result
  }
}

@_spi(Backends) import SwiftCrossUI
import WinUI
import UWP
import WindowsFoundation
import Foundation

extension WinUIBackend: BackendFeatures.Paths {
    public typealias Path = GeometryGroupHolder

    public func createPathWidget() -> Widget {
        WinUI.Path()
    }

    public func createPath() -> Path {
        GeometryGroupHolder()
    }

    public func updatePath(
        _ path: Path,
        _ source: SwiftCrossUI.Path,
        bounds: SwiftCrossUI.Path.Rect,
        pointsChanged: Bool,
        environment: EnvironmentValues
    ) {
        path.strokeStyle = source.strokeStyle

        if pointsChanged {
            path.group.children.clear()
            applyActions(source.actions, to: path.group.children)
        }

        path.group.fillRule =
            switch source.fillRule {
                case .evenOdd:
                    .evenOdd
                case .winding:
                    .nonzero
            }
    }

    private func generateFigures(for actions: [SwiftCrossUI.Path.Action]) -> [Figure] {
        var figures = Array<Figure>()
        var isLastFigureFinished = true
        var lastPoint = SIMD2<Double>.zero

        for action in actions {
            switch action {
                case .moveTo(let point):
                    lastPoint = point
                    isLastFigureFinished = true
                case .lineTo(let point):
                    if isLastFigureFinished {
                        figures.append(Figure(kind: .curve(start: lastPoint, [])))
                    }
                    figures[figures.count - 1].flattenInTransforms()
                    figures[figures.count - 1].addAction(.lineTo(point))
                    lastPoint = point
                    isLastFigureFinished = false
                case .quadCurve(let control, let end):
                    if isLastFigureFinished {
                        figures.append(Figure(kind: .curve(start: lastPoint, [])))
                    }
                    figures[figures.count - 1].flattenInTransforms()
                    figures[figures.count - 1].addAction(.quadCurve(control: control, end: end))
                    lastPoint = end
                    isLastFigureFinished = false
                case .cubicCurve(let control1, let control2, let end):
                    if isLastFigureFinished {
                        figures.append(Figure(kind: .curve(start: lastPoint, [])))
                    }
                    figures[figures.count - 1].flattenInTransforms()
                    figures[figures.count - 1].addAction(.cubicCurve(
                        control1: control1,
                        control2: control2,
                        end: end
                    ))
                    lastPoint = end
                    isLastFigureFinished = false
                case .rectangle(let rect):
                    figures.append(Figure(kind: .rectangle(rect)))
                    lastPoint = SIMD2(x: rect.x, y: rect.maxY) // Mimicking CGMutablePath
                    isLastFigureFinished = true
                case .circle(let center, let radius):
                    figures.append(Figure(kind: .circle(center: center, radius: radius)))
                    // TODO(bbrk24): Update lastPoint?
                    isLastFigureFinished = true
                case .arc(let center, let radius, let startAngle, let endAngle, let clockwise):
                    let startPoint = center + SIMD2(
                        x: radius * cos(startAngle),
                        y: radius * sin(startAngle)
                    )
                    if isLastFigureFinished {
                        figures.append(Figure(kind: .curve(start: startPoint, [])))
                    } else {
                        figures[figures.count - 1].flattenInTransforms()
                        if startPoint != lastPoint {
                            figures[figures.count - 1].addAction(.lineTo(startPoint))
                        }
                    }
                    figures[figures.count - 1].addAction(.fromCircularArc(
                        center: center,
                        radius: radius,
                        startAngle: startAngle,
                        endAngle: endAngle,
                        clockwise: clockwise
                    ))
                    lastPoint = center + SIMD2(x: radius * cos(endAngle), y: radius * sin(endAngle))
                    isLastFigureFinished = false
                case .transform(let transform):
                    for i in figures.indices {
                        figures[i].allTransforms.append(transform)
                    }
                    lastPoint = transform.apply(to: lastPoint)
                case .subpath(let subpath):
                    // TODO(bbrk24): Update lastPoint?
                    figures.append(contentsOf: generateFigures(for: subpath))
                case .closeSubpath:
                    guard !isLastFigureFinished else {
                        debugLogOnce("closeSubpath called on an empty subpath, ignoring")
                        continue
                    }
                    guard let lastFigure = figures.last,
                          case .curve(let start, let figureActions) = lastFigure.kind else
                    {
                        // Should never happen. If it does there's nothing to do anyways
                        continue
                    }
                    figures[figures.count - 1].kind = .curve(
                        start: start,
                        figureActions + CollectionOfOne(.closeSubpath)
                    )
                    lastPoint = start
                    isLastFigureFinished = true
            }
        }

        return figures
    }

    func applyActions(
        _ actions: [SwiftCrossUI.Path.Action],
        to collection: WinUI.GeometryCollection
    )
    {
        let figures = generateFigures(for: actions)

        for figure in figures {
            var geometry: Geometry

            switch figure.kind {
                case .rectangle(let rect):
                    let rectGeo = RectangleGeometry()
                    rectGeo.rect = Rect(
                        x: Float(rect.x),
                        y: Float(rect.y),
                        width: Float(rect.width),
                        height: Float(rect.height)
                    )
                    geometry = rectGeo
                case .circle(let center, let radius):
                    let ellipse = EllipseGeometry()
                    ellipse.radiusX = radius
                    ellipse.radiusY = radius
                    ellipse.center = Point(x: Float(center.x), y: Float(center.y))
                    geometry = ellipse
                case .curve(let start, let figureActions):
                    let pathFigure = PathFigure()
                    pathFigure.startPoint = Point(x: Float(start.x), y: Float(start.y))

                    for action in figureActions {
                        switch action {
                            case .lineTo(let point):
                                let segment = LineSegment()
                                segment.point = Point(x: Float(point.x), y: Float(point.y))
                                pathFigure.segments.append(segment)
                            case .quadCurve(let control, let end):
                                let segment = QuadraticBezierSegment()
                                segment.point1 = Point(x: Float(control.x), y: Float(control.y))
                                segment.point2 = Point(x: Float(end.x), y: Float(end.y))
                                pathFigure.segments.append(segment)
                            case .cubicCurve(let control1, let control2, let end):
                                let segment = BezierSegment()
                                segment.point1 = Point(x: Float(control1.x), y: Float(control1.y))
                                segment.point2 = Point(x: Float(control2.x), y: Float(control2.y))
                                segment.point3 = Point(x: Float(end.x), y: Float(end.y))
                                pathFigure.segments.append(segment)
                            case .closeSubpath:
                                pathFigure.isClosed = true
                            case .arc(
                                let center,
                                let relativeStart,
                                let relativeEnd,
                                let isClockwise,
                                let a,
                                let b,
                                let c
                            ):
                                let segment = Figure.arcToSegment(
                                    center: center,
                                    relativeStart: relativeStart,
                                    relativeEnd: relativeEnd,
                                    isClockwise: isClockwise,
                                    a: a,
                                    b: b,
                                    c: c
                                )
                                pathFigure.segments.append(segment)
                        }
                    }

                    let pathGeo = PathGeometry()
                    pathGeo.figures.append(pathFigure)
                    geometry = pathGeo
            }

            let transform = figure.finalTransform
            if transform != .identity {
                let matrixTransform = MatrixTransform()
                matrixTransform.matrix = Matrix(
                    m11: transform.linearTransform.x,
                    m12: transform.linearTransform.z,
                    m21: transform.linearTransform.y,
                    m22: transform.linearTransform.w,
                    offsetX: transform.translation.x,
                    offsetY: transform.translation.y
                )
                geometry.transform = matrixTransform
            }

            collection.append(geometry)
        }
    }

    public func renderPath(
        _ path: Path,
        container: Widget,
        strokeColor: SwiftCrossUI.Color.Resolved,
        fillColor: SwiftCrossUI.Color.Resolved,
        overrideStrokeStyle: StrokeStyle?
    ) {
        let winUiPath = container as! WinUI.Path
        let strokeStyle = overrideStrokeStyle ?? path.strokeStyle!

        winUiPath.fill = WinUI.SolidColorBrush(fillColor.uwpColor)
        winUiPath.stroke = WinUI.SolidColorBrush(strokeColor.uwpColor)
        winUiPath.strokeThickness = strokeStyle.width

        switch strokeStyle.cap {
            case .butt:
                winUiPath.strokeStartLineCap = .flat
                winUiPath.strokeEndLineCap = .flat
            case .round:
                winUiPath.strokeStartLineCap = .round
                winUiPath.strokeEndLineCap = .round
            case .square:
                winUiPath.strokeStartLineCap = .square
                winUiPath.strokeEndLineCap = .square
        }

        switch strokeStyle.join {
            case .miter(let limit):
                winUiPath.strokeMiterLimit = limit
                winUiPath.strokeLineJoin = .miter
            case .round:
                winUiPath.strokeLineJoin = .round
            case .bevel:
                winUiPath.strokeLineJoin = .bevel
        }

        winUiPath.data = path.group
    }
}

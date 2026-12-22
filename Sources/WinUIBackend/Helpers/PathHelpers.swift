import SwiftCrossUI
import WindowsFoundation
// Narrow imports to avoid collisions
import class WinUI.ArcSegment
import func Foundation.sin
import func Foundation.cos
import func Foundation.atan2

extension Collection
    where Index == Int
{
    func binaryTreeReduce(
        ifEmpty: Element,
        combine: (Element, Element) throws -> Element
    ) rethrows -> Element {
        switch count {
            case 0:
                return ifEmpty
            case 1:
                return self[startIndex]
            case 2:
                return try combine(self[startIndex], self[endIndex - 1])
            default:
                let middleIndex = (startIndex + endIndex) / 2
                return try combine(
                    try self[startIndex..<middleIndex].binaryTreeReduce(
                        ifEmpty: ifEmpty,
                        combine: combine
                    ),
                    try self[middleIndex..<endIndex].binaryTreeReduce(
                        ifEmpty: ifEmpty,
                        combine: combine
                    )
                )
        }
    }
}

// SVD: https://www.youtube.com/watch?v=FHx-K2HXarU

func getEigenvalues(of matrix: SIMD4<Double>) -> (Double, Double)? {
    // https://www.youtube.com/watch?v=e50Bj7jn9IQ

    let m = (matrix.x - matrix.w) / 2.0
    let p = matrix.x * matrix.w - matrix.y * matrix.z

    // Square root of the determinant of the quadratic, not the determinant of the matrix
    let sqrtQuadraticDeterminant = (m * m - p).squareRoot()

    if sqrtQuadraticDeterminant.isNaN {
        return nil
    }
    return (m - sqrtQuadraticDeterminant, m + sqrtQuadraticDeterminant)
}

/// Attempt to find a pair of orthogonal eigenvectors of the matrix, given its eigenvalues.
/// Returns an array of 0 to 2 eigenvectors.
func findOrthogonalEigenvectors(
    matrix: SIMD4<Double>,
    eigenvalues: (Double, Double)
) -> [SIMD2<Double>] {
    // https://math.stackexchange.com/a/1548616
    let candidate0a = SIMD2(matrix.y, matrix.x - eigenvalues.0)
    let candidate0b = SIMD2(eigenvalues.0 - matrix.w, matrix.z)
    let candidate1a = SIMD2(matrix.y, matrix.x - eigenvalues.1)
    let candidate1b = SIMD2(eigenvalues.1 - matrix.w, matrix.z)

    func testCandidatePair(_ u: SIMD2<Double>, _ v: SIMD2<Double>) -> Bool {
        if u == .zero || v == .zero {
            return false
        }
        let pointwiseProduct = u * v
        let dotProduct = pointwiseProduct.x + pointwiseProduct.y
        let epsilon = Double(Float.ulpOfOne)
        // If pointwiseProduct is <0, 0>, the epsilon term is 0 so the RHS of the `||` is never
        // true. So check for exactly zero separately.
        return dotProduct == 0.0 || dotProduct < epsilon * pointwiseProduct.x
    }

    // Try to choose one candidate for each eigenvalue if possible.
    if eigenvalues.0 != 0.0 && eigenvalues.1 != 0.0 {
        if testCandidatePair(candidate0a, candidate1a) {
            return [candidate0a, candidate1a]
        }
        if testCandidatePair(candidate0a, candidate1b) {
            return [candidate0a, candidate1b]
        }
        if testCandidatePair(candidate0b, candidate1a) {
            return [candidate0a, candidate1a]
        }
        if testCandidatePair(candidate0b, candidate1b) {
            return [candidate0a, candidate1b]
        }
    }
    // Fall back to two candidates for the same eigenvalue
    if eigenvalues.0 != 0.0 && testCandidatePair(candidate0a, candidate0b) {
        return [candidate0a, candidate0b]
    }
    if eigenvalues.1 != 0.0 && testCandidatePair(candidate1a, candidate1b) {
        return [candidate1a, candidate1b]
    }
    // If all else fails, return the first nonzero eigenvector
    return Array(
        [candidate0a, candidate0b, candidate1a, candidate1b]
            .filter { $0 != .zero }
            .prefix(1)
    )
}

/// ```
/// [ m0 m1 m2 ]
/// [ m3 m4 m5 ]
/// [ m6 m7 m8 ]
/// ```
func threeByThreeDeterminant(of matrix: [Double]) -> Double {
    assert(matrix.count == 9)
    return
        matrix[0] * (matrix[4] * matrix[8] - matrix[5] * matrix[7])
            - matrix[1] * (matrix[3] * matrix[8] - matrix[5] * matrix[6])
            + matrix[2] * (matrix[3] * matrix[7] - matrix[4] * matrix[6])
}

struct Figure {
    enum Kind {
        case circle(center: SIMD2<Double>, radius: Double)
        case rectangle(Path.Rect)
        case curve(start: SIMD2<Double>, [Action])

        enum Action {
            case lineTo(SIMD2<Double>)
            case quadCurve(control: SIMD2<Double>, end: SIMD2<Double>)
            case cubicCurve(
                control1: SIMD2<Double>,
                control2: SIMD2<Double>,
                end: SIMD2<Double>
            )
            case closeSubpath
            /// center: Center point of the ellipse
            /// relativeStart: Start point of the arc, relative to `center`
            /// relativeEnd: End point of the arc, relative to `center`
            /// isClockwise: `true` if clockwise, `false` if counter-clockwise
            /// a, b, c: Coefficients on the equation ax^2 + bxy + cy^2 = 1, assuming a center of (0,0)
            case arc(
                center: SIMD2<Double>,
                relativeStart: SIMD2<Double>,
                relativeEnd: SIMD2<Double>,
                isClockwise: Bool,
                a: Double,
                b: Double,
                c: Double
            )

            static func fromCircularArc(
                center: SIMD2<Double>,
                radius: Double,
                startAngle: Double,
                endAngle: Double,
                clockwise: Bool
            ) -> Action {
                return .arc(
                    center: center,
                    relativeStart: SIMD2(x: radius * cos(startAngle), y: radius * sin(startAngle)),
                    relativeEnd: SIMD2(x: radius * cos(endAngle), y: radius * sin(endAngle)),
                    isClockwise: clockwise,
                    a: 1.0 / (radius * radius),
                    b: 0.0,
                    c: 1.0 / (radius * radius)
                )
            }
        }
    }

    var kind: Kind
    var allTransforms: [AffineTransform] = []

    var finalTransform: AffineTransform {
        allTransforms.binaryTreeReduce(ifEmpty: .identity) { $0.followedBy($1) }
    }

    mutating func addAction(_ action: Kind.Action) {
        guard case .curve(let start, var actions) = kind else {
            fatalError("Attempting to add action to non-curve figure")
        }
        actions.append(action)
        kind = .curve(start: start, actions)
    }

    /// If ``kind`` is ``Kind/curve(start:_:)``, apply the transforms from ``allTransforms`` to each
    /// individual point, emptying the `allTransforms` array. Does nothing if `kind` is
    /// ``Kind/circle(center:radius:)`` or ``Kind/rectangle(_:)``.
    mutating func flattenInTransforms() {
        guard case .curve(let start, var actions) = kind else { return }
        let transform = finalTransform
        allTransforms = []

        if transform == .identity {
            return
        }

        defer {
            kind = .curve(
                start: transform.apply(to: start),
                actions
            )
        }

        if transform.linearTransform == .zero {
            actions = [.lineTo(transform.translation)]
        }

        for i in actions.indices {
            switch actions[i] {
                case .closeSubpath:
                    continue
                case .lineTo(let point):
                    actions[i] = .lineTo(transform.apply(to: point))
                case .quadCurve(let control, let end):
                    actions[i] = .quadCurve(
                        control: transform.apply(to: control),
                        end: transform.apply(to: end)
                    )
                case .cubicCurve(let control1, let control2, let end):
                    actions[i] = .cubicCurve(
                        control1: transform.apply(to: control1),
                        control2: transform.apply(to: control2),
                        end: transform.apply(to: end)
                    )
                case .arc(
                    let center,
                    let relativeStart,
                    let relativeEnd,
                    let isClockwise,
                    let a,
                    let b,
                    let c
                ):
                    let m = transform.linearTransform

                    let newCenter = transform.apply(to: center)
                    let newRelativeStart = SIMD2(
                        x: m.x * relativeStart.x + m.y * relativeStart.y,
                        y: m.z * relativeStart.x + m.w * relativeStart.y
                    )
                    let newRelativeEnd = SIMD2(
                        x: m.x * relativeEnd.x + m.y * relativeEnd.y,
                        y: m.z * relativeEnd.x + m.w * relativeEnd.y
                    )

                    // If the determinant of the matrix is negative, space is being flipped.
                    // This condition is another spelling of checking if the determinant is negative.
                    var newIsClockwise: Bool
                    if m.x * m.w < m.y * m.z {
                        newIsClockwise = !isClockwise
                    } else {
                        newIsClockwise = isClockwise
                    }

                    // Use Cramer's rule to determine the new values of A, B, and C.
                    // I derived the coefficients myself on paper.
                    // swiftformat:disable consecutiveSpaces wrap wrapArguments
                    let detOfCoeffs = threeByThreeDeterminant(of: [
                        m.x * m.x,       m.x * m.z,             m.z * m.z,
                        2.0 * m.x * m.y, m.x * m.w + m.z * m.y, 2.0 * m.z * m.w,
                        m.y * m.y,       m.y * m.w,             m.w * m.w
                    ])
                    let newA = threeByThreeDeterminant(of: [
                        a, m.x * m.z,             m.z * m.z,
                        b, m.x * m.w + m.z * m.y, 2.0 * m.z * m.w,
                        c, m.y * m.w,             m.w * m.w
                    ]) / detOfCoeffs
                    let newB = threeByThreeDeterminant(of: [
                        m.x * m.x,       a, m.z * m.z,
                        2.0 * m.x * m.y, b, 2.0 * m.z * m.w,
                        m.y * m.y,       c, m.w * m.w
                    ]) / detOfCoeffs
                    let newC = threeByThreeDeterminant(of: [
                        m.x * m.x,       m.x * m.z,             a,
                        2.0 * m.x * m.y, m.x * m.w + m.z * m.y, b,
                        m.y * m.y,       m.y * m.w,             c
                    ]) / detOfCoeffs
                    // swiftformat:enable consecutiveSpaces wrap wrapArguments

                    // sanity check
                    assert(newA >= 0.0)
                    assert(newC >= 0.0)

                    actions[i] = .arc(
                        center: newCenter,
                        relativeStart: newRelativeStart,
                        relativeEnd: newRelativeEnd,
                        isClockwise: newIsClockwise,
                        a: newA,
                        b: newB,
                        c: newC
                    )
            }
        }
    }

    static func arcToSegment(
        center: SIMD2<Double>,
        relativeStart: SIMD2<Double>,
        relativeEnd: SIMD2<Double>,
        isClockwise: Bool,
        a: Double,
        b: Double,
        c: Double
    ) -> ArcSegment {
        let segment = ArcSegment()

        let end = center + relativeEnd
        segment.point = Point(x: Float(end.x), y: Float(end.y))

        segment.sweepDirection = isClockwise ? .clockwise : .counterclockwise

        // Using the fake 2D cross product from https://www.youtube.com/watch?v=eu6i7WJeinw
        // Normally, start cross end would be positive when isClockwise and negative when
        // !isClockwise. If this is not true, the arc must be a large arc. If the cross product is
        // exactly 0, the arc is not a large arc (either exactly 0 or exactly 180, both of which are
        // considered small).
        // This may seem backwards from the convention defined in the video, but remember that our
        // Y axis has the opposite orientation of the standard.

        let fakeCrossProduct = relativeStart.x * relativeEnd.y - relativeEnd.x * relativeStart.y

        segment.isLargeArc =
            switch fakeCrossProduct {
                case 0.0, -0.0: false
                case ..<0.0: isClockwise
                default: !isClockwise
            }

        // Determine the semi-major and semi-minor axes. If b is 0, this is easy:
        if b == 0 {
            segment.size = Size(
                width: Float(1.0 / a.squareRoot()),
                height: Float(1.0 / c.squareRoot())
            )
            segment.rotationAngle = 0.0
        } else {
            // Use the technique from https://www.youtube.com/watch?v=V5sxHXHZvjE
            let ellipseMatrix = SIMD4(a, b / 2.0, b / 2.0, c)
            guard let eigenvalues = getEigenvalues(of: ellipseMatrix) else {
                fatalError("Could not determine major and minor axes of elliptical arc")
            }
            // Assuming a,b,c describe a valid ellipse, there exists a pair of orthogonal
            // eigenvectors. However, it is possible the ellipse in question is degenerate, i.e.
            // a line segment, in which case all eigenvectors are linearly dependent and the
            // semi-minor axis is 0.
            let eigenvectors = findOrthogonalEigenvectors(
                matrix: ellipseMatrix,
                eigenvalues: eigenvalues
            )
            switch eigenvectors.count {
                case 0:
                    segment.size = Size(width: 0.0, height: 0.0)
                    segment.rotationAngle = 0.0
                case 1:
                    // In this case, the two eigenvalues must be identical, so it doesn't matter which we use
                    segment.size = Size(width: Float(1.0 / eigenvalues.0.squareRoot()), height: 0.0)
                    segment
                        .rotationAngle = atan2(eigenvectors[0].y, eigenvectors[0].x) * (180.0 / .pi)
                case 2:
                    segment.size = Size(
                        width: Float(1.0 / eigenvalues.0.squareRoot()),
                        height: Float(1.0 / eigenvalues.1.squareRoot())
                    )
                    segment
                        .rotationAngle = atan2(eigenvectors[0].y, eigenvectors[0].x) * (180.0 / .pi)
                default:
                    preconditionFailure(
                        "More than 2 orthogonal vectors found in 2D space. This is a bug.\nVectors: "
                            + eigenvectors.map { "<\($0.x), \($0.y)>" }.joined(separator: "; ")
                    )
            }
        }

        return segment
    }
}

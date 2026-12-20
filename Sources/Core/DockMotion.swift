import CoreGraphics
import Foundation

/// A timing curve from (0, 0) to (1, 1), as CSS and Core Animation define them.
struct CubicBezier: Equatable {
    var x1, y1, x2, y2: Double

    init(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) {
        self.x1 = x1
        self.y1 = y1
        self.x2 = x2
        self.y2 = y2
    }

    /// Progress at time fraction `x` (clamped to 0...1).
    func value(at x: Double) -> Double {
        guard x > 0 else { return 0 }
        guard x < 1 else { return 1 }
        // Newton's method finds the curve parameter for x; bisection takes over if it strays.
        var s = x
        for _ in 0..<8 {
            let error = Self.coordinate(s, x1, x2) - x
            if abs(error) < 1e-7 { return Self.coordinate(s, y1, y2) }
            let slope = Self.derivative(s, x1, x2)
            guard abs(slope) > 1e-6 else { break }
            s -= error / slope
            guard (0...1).contains(s) else { break }
        }
        var lo = 0.0, hi = 1.0
        s = x
        for _ in 0..<40 {
            if Self.coordinate(s, x1, x2) < x { lo = s } else { hi = s }
            s = (lo + hi) / 2
        }
        return Self.coordinate(s, y1, y2)
    }

    private static func coordinate(_ s: Double, _ a: Double, _ b: Double) -> Double {
        let r = 1 - s
        return 3 * r * r * s * a + 3 * r * s * s * b + s * s * s
    }

    private static func derivative(_ s: Double, _ a: Double, _ b: Double) -> Double {
        let r = 1 - s
        return 3 * r * r * a + 6 * r * s * (b - a) + 3 * s * s * (1 - b)
    }
}

/// How a motion's progress follows time.
enum Easing: Equatable {
    case bezier(CubicBezier)
    /// 3u² − 2u³: starts and ends at rest.
    case smoothstep

    func value(at u: Double) -> Double {
        switch self {
        case .bezier(let curve): return curve.value(at: u)
        case .smoothstep:
            let t = min(max(u, 0), 1)
            return t * t * (3 - 2 * t)
        }
    }
}

/// A value between 0 and 1 that moves the way Apple's Dock moves its own: each direction has its
/// own curve, and travel from rest takes the full duration. Sent back while it's still moving, it
/// turns from where it is, on the other direction's curve, taking twice as long as it had been
/// moving (never longer than the full duration). That rule reproduces Apple's Dock turning back
/// mid-slide to within 2 px of 85 in both reversals captured on macOS 27.
struct Glide: Equatable {
    /// The curve toward 1, and toward 0.
    var up: Easing
    var down: Easing
    /// Full travel time from rest. Changing it affects the next move.
    var duration: Double
    private(set) var target: Double
    private var from: Double
    private var start: Double = 0
    private var length: Double = 0

    init(value: Double, up: Easing, down: Easing, duration: Double) {
        self.up = up
        self.down = down
        self.duration = duration
        target = value
        from = value
    }

    func value(at time: Double) -> Double {
        guard length > 0 else { return target }
        let u = (time - start) / length
        guard u < 1 else { return target }
        guard u > 0 else { return from }
        let curve = target > from ? up : down
        return from + (target - from) * curve.value(at: u)
    }

    func isSettled(at time: Double) -> Bool { length <= 0 || time - start >= length }

    /// Heads for `newTarget` from wherever the value is at `time`.
    mutating func retarget(_ newTarget: Double, at time: Double) {
        guard newTarget != target else { return }
        let moving = !isSettled(at: time)
        let current = value(at: time)
        let moved = max(0, time - start)
        from = current
        target = newTarget
        start = time
        length = moving ? min(2 * moved, duration) : duration
        if duration <= 0 || current == newTarget { length = 0 }
    }

    /// Jumps straight to `value`, with no motion.
    mutating func set(_ value: Double) {
        target = value
        from = value
        length = 0
    }
}

/// Apple's Dock's timings, measured frame by frame on macOS 27.0.1 (120 Hz built-in display,
/// 58 pt tiles). The raw measurements are in `docs/TESTING.md` under Motion compared with Apple's Dock.
enum DockMotion {
    // MARK: Auto-hide

    /// `com.apple.dock autohide-delay` when unset: how long the pointer rests on the edge first.
    static let defaultRevealDelay: TimeInterval = 0.2
    /// One slide at `autohide-time-modifier` 1 (or unset). The modifier multiplies it: 0.5 → 0.1 s,
    /// 2 → 0.4 s.
    static let slideBase: TimeInterval = 0.2
    /// The slide up, and the slide down (fit with RMS 0.006 of the travel).
    static let showCurve = Easing.bezier(CubicBezier(0.362, 0.213, 0.603, 0.888))
    static let hideCurve = Easing.bezier(CubicBezier(0.391, 0.112, 0.619, 0.756))

    /// How long a slide takes for the user's `autohide-time-modifier` (nil when unset). 0 or less
    /// makes it instant.
    static func slideDuration(modifier: Double?) -> TimeInterval {
        let m = modifier ?? 1
        guard m.isFinite, m > 0 else { return 0 }
        return slideBase * m
    }

    /// The rest on the edge before the dock comes up, for the user's `autohide-delay` (nil when unset).
    static func revealDelay(userValue: Double?) -> TimeInterval {
        guard let v = userValue, v.isFinite else { return defaultRevealDelay }
        return max(0, v)
    }

    // MARK: Icons

    /// Magnification grows and shrinks on a smoothstep over this long.
    static let magnifyDuration: TimeInterval = 0.145
    /// Icons sliding to new places (a reorder, the gap following a drag) move on a smoothstep over this long.
    static let reorderDuration: TimeInterval = 0.27
    /// An app's tile growing in when it opens, and shrinking away when it leaves (smoothstep).
    static let arriveDuration: TimeInterval = 0.30
    static let leaveDuration: TimeInterval = 0.33

    /// What is left of an offset of `from` after `elapsed` of a smoothstep over `duration`.
    static func settle(_ from: Double, elapsed: Double, duration: Double) -> Double {
        guard duration > 0, elapsed < duration else { return 0 }
        return from * (1 - Easing.smoothstep.value(at: elapsed / duration))
    }

    // MARK: Menus

    /// A dock menu shows whole at once; dismissed, it fades out over this long on this curve.
    static let menuFadeDuration: TimeInterval = 0.22
    static let menuFadeCurve = CubicBezier(0.269, 0.122, 0.269, 0.922)

    // MARK: Stacks

    /// The Fan's labels fade in over this long once the items are out (they reach their places at
    /// about 0.12 s, the spring's first peak).
    static let fanLabelDelay: TimeInterval = 0.12
    static let fanLabelFade: TimeInterval = 0.15
    /// The Fan collapses back into its tile, fading, over this long (ease-in).
    static let fanCloseDuration: TimeInterval = 0.2
    /// The Grid zooms up from its tile (ease-out) and back into it.
    static let gridOpenDuration: TimeInterval = 0.2
    static let gridCloseDuration: TimeInterval = 0.15
    /// The Grid's scale at the start of its zoom, about a tile's width (an estimate: not measured).
    static let gridZoomFrom: CGFloat = 0.1
}

/// The launch bounce: parabolic hops with no pause between them. The current hop lands before it stops.
enum LaunchBounce {
    /// Hop height as a fraction of the icon's height (17 pt for a 58 pt icon).
    static let heightRatio: Double = 0.29
    /// One hop, up and down.
    static let period: TimeInterval = 0.70
}

/// Apple's Dock bouncing the icon of an app that asks for attention (`requestUserAttention`), measured
/// on macOS 27.0.1. A group of three parabolic hops, 1.07, 0.53 and 0.27 times the icon's height, over
/// 0.50, 0.33 and 0.22 s. A group starts every 2.0 s for as long as the app wants attention, and one
/// that has started always finishes. An informational request is withdrawn by AppKit after 1 s, so it
/// gets a single group; a critical one repeats until the app is activated. While the Dock is hidden,
/// the icon waits 0.31 of its size below the screen's edge and hops 1.4 times as high, so it comes
/// right out. These fit the recordings within 1.1 px (58 pt icons, Dock shown) and 0.9 px (hidden).
enum AttentionBounce {
    /// Each hop's height, as a fraction of the icon's height.
    static let heights: [Double] = [1.07, 0.53, 0.27]
    /// Each hop, up and down.
    static let durations: [TimeInterval] = [0.50, 0.33, 0.22]
    /// From the start of one group to the start of the next.
    static let period: TimeInterval = 2.0
    static var groupDuration: TimeInterval { durations.reduce(0, +) }
    /// With the Dock hidden: how far below the screen's edge the top of the icon waits, as a fraction
    /// of its size, and how much higher it hops.
    static let hiddenDepth: Double = 0.31
    static let hiddenScale: Double = 1.4

    /// How high the icon is, as a fraction of its height, `time` seconds into a group.
    static func height(at time: TimeInterval, hidden: Bool = false) -> Double {
        guard time > 0 else { return 0 }
        var start = 0.0
        for (h, d) in zip(heights, durations) {
            if time < start + d {
                let u = (time - start) / d
                return 4 * h * u * (1 - u) * (hidden ? hiddenScale : 1)
            }
            start += d
        }
        return 0
    }

    /// One group as keyframes: key times from 0 to 1 and heights (fractions of the icon's height),
    /// `steps` straight pieces per hop. Linear between keyframes, 32 pieces stay within 0.2% of the
    /// icon's height of the parabolas, even the hidden dock's taller ones.
    static func keyframes(hidden: Bool = false, steps: Int = 32) -> (times: [Double], heights: [Double]) {
        var times = [0.0], values = [0.0]
        var start = 0.0
        for d in durations {
            for i in 1...steps {
                let t = start + d * Double(i) / Double(steps)
                times.append(t / groupDuration)
                values.append(i == steps ? 0 : height(at: t, hidden: hidden))
            }
            start += d
        }
        times[times.count - 1] = 1
        return (times, values)
    }
}

/// The spring the Fan's items come out of the tile on: about 10% past their places at 0.12 s,
/// settled by 0.2 s. Built from a damping ratio and natural frequency, for a unit mass.
struct FanSpring: Equatable {
    var dampingRatio: Double
    /// Natural angular frequency, in radians per second.
    var omega: Double

    static let apple = FanSpring(dampingRatio: 0.59, omega: 32.4)

    var mass: Double { 1 }
    var stiffness: Double { omega * omega }
    var damping: Double { 2 * dampingRatio * omega }

    /// Progress from 0 toward 1 at `t` seconds, starting at rest (the step response).
    func value(at t: Double) -> Double {
        guard t > 0 else { return 0 }
        let z = dampingRatio
        guard z < 1 else {
            // Critically damped or slower: no overshoot.
            return 1 - (1 + omega * t) * exp(-omega * t)
        }
        let wd = omega * (1 - z * z).squareRoot()
        return 1 - exp(-z * omega * t) * (cos(wd * t) + z / (1 - z * z).squareRoot() * sin(wd * t))
    }
}

/// When a pointer on the bottom edge brings the hidden dock up. Like Apple's Dock it has to rest
/// there for the reveal delay: moving along the edge starts the wait again. Pushing on into the edge
/// (the mouse moving down while the pointer is pinned) brings it up at once.
struct EdgeDwell: Equatable {
    var delay: TimeInterval
    /// Two pushes this close together bring the dock up.
    var pushWindow: TimeInterval
    private var restingSince: TimeInterval?
    private var lastPush: TimeInterval?

    enum Decision: Equatable {
        case revealNow
        /// Reveal at this time if nothing changes before then.
        case revealAt(TimeInterval)
    }

    init(delay: TimeInterval, pushWindow: TimeInterval) {
        self.delay = delay
        self.pushWindow = pushWindow
    }

    /// The pointer is on the edge at `time`. `delta` is the mouse's movement for a mouse event
    /// (y positive downward, into the edge), nil when no event prompted the check.
    mutating func pointerOnEdge(at time: TimeInterval, delta: (dx: Double, dy: Double)?) -> Decision {
        if let d = delta {
            let pushing = d.dy > 0 && d.dy > abs(d.dx)
            if pushing {
                if let last = lastPush, time - last < pushWindow { return .revealNow }
                lastPush = time
            } else if d.dx != 0 {
                // Moving along the edge: the rest starts again.
                restingSince = time
                lastPush = nil
            }
        }
        let since = restingSince ?? time
        restingSince = since
        return .revealAt(since + delay)
    }

    /// The pointer left the edge, or the dock came up.
    mutating func reset() {
        restingSince = nil
        lastPush = nil
    }
}

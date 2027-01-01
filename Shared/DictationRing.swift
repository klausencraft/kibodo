import UIKit

/// The coloured border that circles the microphone key while dictating, in the chosen palette:
/// it turns slowly and grows with the voice.
final class DictationRing: CALayer {
    private let gradient = CAGradientLayer()
    private let outline = CAShapeLayer()

    var palette: Dictation.Palette = .rainbow {
        didSet {
            let colors = palette.rgb.map { UIColor(red: $0.0, green: $0.1, blue: $0.2, alpha: 1).cgColor }
            gradient.colors = colors + colors.prefix(1)
        }
    }

    override init() {
        super.init()
        gradient.type = .conic
        gradient.startPoint = CGPoint(x: 0.5, y: 0.5)
        gradient.endPoint = CGPoint(x: 0.5, y: 0)
        addSublayer(gradient)
        outline.fillColor = nil
        outline.strokeColor = UIColor.black.cgColor
        outline.lineWidth = 2.5
        mask = outline
    }

    override init(layer: Any) { super.init(layer: layer) }
    required init?(coder: NSCoder) { fatalError() }

    /// Around `rect` (in the superlayer's coordinates).
    func place(around rect: CGRect, cornerRadius: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        frame = rect.insetBy(dx: -2, dy: -2)
        outline.frame = bounds
        outline.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), cornerRadius: cornerRadius).cgPath
        // A square that covers the corners at every angle.
        let side = hypot(bounds.width, bounds.height)
        gradient.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        gradient.position = CGPoint(x: bounds.midX, y: bounds.midY)
        CATransaction.commit()
    }

    /// Core Animation drops animations with the window: call again whenever the ring is shown.
    @MainActor func spin() {
        guard !UIAccessibility.isReduceMotionEnabled, gradient.animation(forKey: "spin") == nil else { return }
        let turn = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = 0
        turn.toValue = 2 * Double.pi
        turn.duration = 2.4
        turn.repeatCount = .infinity
        turn.isRemovedOnCompletion = false
        gradient.add(turn, forKey: "spin")
    }

    /// Loudness 0…1 from the microphone.
    func setLevel(_ level: CGFloat) {
        outline.lineWidth = 2.5 + 2 * min(max(level, 0), 1)
    }
}

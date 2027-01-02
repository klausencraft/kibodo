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
        // Twice the visible width: the layer's own rounded bounds clip the outer half.
        outline.lineWidth = 5
        mask = outline
        masksToBounds = true
    }

    override init(layer: Any) { super.init(layer: layer) }
    required init?(coder: NSCoder) { fatalError() }

    /// Just inside `rect` (in the superlayer's coordinates): outside it, the bottom row's
    /// border was cut off by the edge of the keyboard.
    func place(inside rect: CGRect, cornerRadius: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        frame = rect
        self.cornerRadius = cornerRadius
        outline.frame = bounds
        outline.path = CGPath(roundedRect: bounds, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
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
        outline.lineWidth = 5 + 4 * min(max(level, 0), 1)
    }
}

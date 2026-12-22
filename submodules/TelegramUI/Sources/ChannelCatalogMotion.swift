import UIKit

// The two curves in Catalog-FilmCraft-iOS/source/timeline.js, sampled once.
// Interpolate on the compositor so a 120 Hz screen isn't tied to a timer.
enum CatalogMotion {
    static var enabled: Bool { !UIAccessibility.isReduceMotionEnabled }

    private static let arrival = curve(spring: false)
    private static let bounce = curve(spring: true)

    private static func curve(spring: Bool) -> [CGFloat] {
        (0...60).map { frame in
            let t = Double(frame)/60
            let fade = spring ? 0.73 : 0.72
            let u = max(0, (t-fade)/(1-fade))
            let residual = spring
                ? exp(-7.25*t) * (cos(6.6*t) + (7.25/6.6)*sin(6.6*t))
                : (1+8.8*t)*exp(-8.8*t)
            return CGFloat(1 - residual * (1-u*u*(3-2*u)))
        }
    }

    private static func keys(_ layer: CALayer, _ path: String, _ values: [Any],
                             _ duration: Double, _ delay: Double = 0) {
        let motion = CAKeyframeAnimation(keyPath: path)
        motion.values = values
        motion.duration = duration
        motion.beginTime = layer.convertTime(CACurrentMediaTime(), from: nil) + delay
        motion.fillMode = .backwards
        layer.add(motion, forKey: "catalog." + path)
    }

    static func appear(_ view: UIView, delay: Double = 0, dy: CGFloat = 24,
                       scale: CGFloat = 0.94, duration: Double = 0.74) {
        guard enabled, !view.isHidden else { return }
        let frames = bounce.map { t -> NSValue in
            let size = scale + (1-scale)*t
            var transform = CATransform3DMakeScale(size, size, 1)
            transform.m42 = dy*(1-t)
            return NSValue(caTransform3D: transform)
        }
        keys(view.layer, "transform", frames, duration, delay)
        fadeIn(view, delay: delay)
    }

    static func fadeIn(_ view: UIView, delay: Double = 0, duration: Double = 0.23) {
        guard enabled, !view.isHidden else { return }
        keys(view.layer, "opacity", [0.0,Double(view.alpha)], duration, delay)
    }

    static func press(_ view: UIView, down: Bool, scale: CGFloat = 0.964) {
        guard enabled else { view.transform = .identity; return }
        UIView.animate(withDuration: down ? 0.11 : 0.32, delay: 0, usingSpringWithDamping: down ? 1 : 0.76,
                       initialSpringVelocity: 0, options: [.allowUserInteraction,.beginFromCurrentState], animations: {
            view.transform = down ? CGAffineTransform(scaleX: scale, y: scale) : .identity
        })
    }

    // The destination is already laid out. Only animate the visible media, never scale the type.
    static func move(_ view: UIView, from start: CGRect, duration: Double, delay: Double = 0,
                     spring: Bool = false, horizontalDelay: CGFloat = 0) {
        guard enabled, !start.isEmpty, !view.bounds.isEmpty else { return }
        let end = view.center
        let size = view.bounds.size
        let progress = spring ? bounce : arrival
        let positions = progress.enumerated().map { i, t -> NSValue in
            let x = max(0, (CGFloat(i)/60-horizontalDelay)/(1-horizontalDelay))
            let horizontal = horizontalDelay == 0 ? t : x*x*(3-2*x)
            return NSValue(cgPoint: CGPoint(x: start.midX+(end.x-start.midX)*horizontal,
                                            y: start.midY+(end.y-start.midY)*t))
        }
        keys(view.layer, "position", positions, duration, delay)
        if start.size != size {
            let sizes = progress.map { t in
                NSValue(cgSize: CGSize(width: start.width+(size.width-start.width)*t,
                                       height: start.height+(size.height-start.height)*t))
            }
            keys(view.layer, "bounds.size", sizes, duration, delay)
        }
    }

    static func travel(from source: UIView, to target: UIView, in host: UIView, duration: Double, delay: Double = 0) {
        guard enabled, source.window != nil, target.window != nil, !source.bounds.isEmpty, !target.bounds.isEmpty else { return }
        let start = source.convert(source.bounds, to: host)
        let end = target.convert(target.bounds, to: host)
        guard start.intersects(host.bounds), end.intersects(host.bounds) else { return }
        let image: UIView
        if let original = source as? UIImageView, let content = original.image {
            let copy = UIImageView(image: content)
            copy.contentMode = original.contentMode
            image = copy
        } else if let snapshot = source.snapshotView(afterScreenUpdates: false) {
            image = snapshot
        } else { return }
        image.isUserInteractionEnabled = false
        image.accessibilityElementsHidden = true
        image.clipsToBounds = true
        image.frame = end
        image.layer.cornerRadius = target.layer.cornerRadius
        host.addSubview(image)
        keys(image.layer, "cornerRadius", arrival.map { source.layer.cornerRadius + (target.layer.cornerRadius-source.layer.cornerRadius)*$0 }, duration, delay)
        move(image, from: start, duration: duration, delay: delay)
        fadeIn(target, delay: delay+duration*0.52, duration: 0.16)
        UIView.animate(withDuration: 0.17, delay: delay+duration*0.66, options: [.allowUserInteraction,.curveEaseOut], animations: {
            image.alpha = 0
        }, completion: { _ in image.removeFromSuperview() })
    }

    static func reveal(_ view: UIView, from rect: CGRect, duration: Double) {
        guard enabled, !rect.isEmpty, !view.bounds.isEmpty else { return }
        let mask = CAShapeLayer()
        let end = view.bounds
        mask.path = UIBezierPath(rect: end).cgPath
        view.layer.mask = mask
        let paths = arrival.map { t -> CGPath in
            let frame = CGRect(x: rect.minX+(end.minX-rect.minX)*t, y: rect.minY+(end.minY-rect.minY)*t,
                               width: rect.width+(end.width-rect.width)*t, height: rect.height+(end.height-rect.height)*t)
            return UIBezierPath(roundedRect: frame, cornerRadius: 19*(1-t)+16*sin(.pi*t)).cgPath
        }
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak view, weak mask] in
            if view?.layer.mask === mask { view?.layer.mask = nil }
        }
        keys(mask, "path", paths, duration)
        CATransaction.commit()
    }

    static func dissolve(_ view: UIView, duration: Double, slide: CGFloat = 0) {
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        UIView.animate(withDuration: enabled ? duration : 0, delay: 0, options: [.curveEaseOut, .allowUserInteraction], animations: {
            view.alpha = 0
            view.transform = CGAffineTransform(translationX: slide, y: 0)
        }, completion: { _ in view.removeFromSuperview() })
    }
}

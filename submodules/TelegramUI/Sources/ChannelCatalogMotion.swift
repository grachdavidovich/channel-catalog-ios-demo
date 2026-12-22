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

    private static func ease(_ t: CGFloat, _ start: CGFloat, _ end: CGFloat) -> CGFloat {
        let u = max(0, min(1, (t-start)/(end-start)))
        return u*u*(3-2*u)
    }

    private static func frames(_ view: UIView, _ rects: [CGRect], duration: Double, delay: Double) {
        keys(view.layer, "position", rects.map { NSValue(cgPoint: CGPoint(x: $0.midX, y: $0.midY)) }, duration, delay)
        if rects.first?.size != view.bounds.size {
            keys(view.layer, "bounds.size", rects.map { NSValue(cgSize: $0.size) }, duration, delay)
        }
    }

    static func move(_ view: UIView, from start: CGRect, duration: Double, delay: Double = 0, spring: Bool = false) {
        guard enabled, !start.isEmpty, !view.bounds.isEmpty else { return }
        let end = view.center
        let size = view.bounds.size
        let progress = spring ? bounce : arrival
        let positions = progress.map { t in
            NSValue(cgPoint: CGPoint(x: start.midX+(end.x-start.midX)*t, y: start.midY+(end.y-start.midY)*t))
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

    // FilmCraft categoryRow: shrink before crossing columns, reverse the path on the way back.
    static func reflow(_ media: [UIView], stamp: UIView, from start: CGRect, to end: CGRect,
                       list: Bool, delay: Double) {
        guard enabled, !start.isEmpty, !end.isEmpty else { return }
        let rects: [CGRect] = (0...60).map { frame in
            let t = CGFloat(frame)/60
            func progress(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
                list ? ease(t,a,b) : 1-ease(1-t,a,b)
            }
            let scale = progress(0,0.69)
            return CGRect(x: start.minX+(end.minX-start.minX)*progress(0.22,0.93),
                          y: start.minY+(end.minY-start.minY)*progress(0,0.70),
                          width: start.width+(end.width-start.width)*scale,
                          height: start.height+(end.height-start.height)*scale)
        }
        for item in media where !item.isHidden {
            let dx = (end.width-item.bounds.width)/2
            let dy = (end.height-item.bounds.height)/2
            let path = rects.map { $0.insetBy(dx: dx*$0.width/end.width, dy: dy*$0.height/end.height) }
            frames(item, path, duration: 0.73, delay: delay)
        }
        if !stamp.isHidden {
            let size = stamp.bounds.size
            let badges = rects.map { CGRect(x: $0.maxX-size.width-5, y: $0.maxY-size.height-5,
                                            width: size.width, height: size.height) }
            frames(stamp, badges, duration: 0.73, delay: delay)
        }
    }

    // The top edge follows a slower path than the width, as in feedToHome.
    static func land(_ image: UIView, from start: CGRect, index: Int) {
        let end = image.frame
        let j = CGFloat(index)
        let duration = 0.81 + 0.085*Double(index)
        let rects: [CGRect] = arrival.indices.map { frame -> CGRect in
            let time = CGFloat(frame)/60 * CGFloat(duration)
            let y = ease(time, 0.025+0.06*j, CGFloat(duration))
            let u = max(0, min(1, (time-0.015-0.024*j)/(0.795-0.004*j)))
            let fraction = u*60
            let i = min(59, Int(fraction))
            let shrink = arrival[i] + (arrival[i+1]-arrival[i])*(fraction-CGFloat(i))
            let arc: CGFloat = index == 0 ? -6 : 6
            return CGRect(x: start.minX+(end.minX-start.minX)*shrink+arc*sin(.pi*shrink),
                          y: start.minY+(end.minY-start.minY)*y,
                          width: start.width+(end.width-start.width)*shrink,
                          height: start.height+(end.height-start.height)*shrink)
        }
        frames(image, rects, duration: duration, delay: 0)
    }

    static func copyMedia(_ source: UIView) -> UIView? {
        if let source = source as? UIImageView, let image = source.image {
            let copy = UIImageView(image: image)
            copy.contentMode = source.contentMode
            return copy
        }
        return source.snapshotView(afterScreenUpdates: false)
    }

    static func travel(from source: UIView, to target: UIView, in host: UIView, duration: Double, delay: Double = 0) {
        guard enabled, source.window != nil, target.window != nil, !source.bounds.isEmpty, !target.bounds.isEmpty else { return }
        let start = source.convert(source.bounds, to: host)
        let end = target.convert(target.bounds, to: host)
        guard start.intersects(host.bounds), end.intersects(host.bounds) else { return }
        guard let image = copyMedia(source) else { return }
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

    static func reveal(_ view: UIView, from rect: CGRect, duration: Double, completion: (() -> Void)? = nil) {
        guard enabled, !rect.isEmpty, !view.bounds.isEmpty else { completion?(); return }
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
            completion?()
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

// Keep one opaque source frame until the destination is ready. Remove moving
// elements from that frame so they never appear in two places at once.
final class CatalogHandoff: UIView {
    private let backdrop: UIView
    private let cutouts: UIBezierPath

    init(in parent: UIView, snapshot: UIView) {
        self.backdrop = snapshot
        self.cutouts = UIBezierPath(rect: CGRect(origin: .zero, size: parent.bounds.size))
        super.init(frame: parent.bounds)
        self.isUserInteractionEnabled = false
        self.accessibilityElementsHidden = true
        self.clipsToBounds = true
        snapshot.frame = self.bounds
        self.addSubview(snapshot)
        parent.addSubview(self)
    }

    required init?(coder: NSCoder) { return nil }

    func transfer(_ source: UIView, to target: UIView, recentIndex: Int? = nil, delay: Double = 0) -> Bool {
        guard source.window != nil, target.window != nil else { return false }
        let a = source.convert(source.bounds, to: self)
        let b = target.convert(target.bounds, to: self)
        guard a.intersects(self.bounds), b.intersects(self.bounds), !a.isEmpty, !b.isEmpty else { return false }
        let copy: UIView
        if recentIndex == nil {
            // The editor and catalog use different type sizes. Move the final
            // layout as one surface so its labels never crossfade with the editor.
            target.layoutIfNeeded()
            let image = UIGraphicsImageRenderer(bounds: target.bounds).image { context in
                target.layer.render(in: context.cgContext)
            }
            copy = UIImageView(image: image)
        } else {
            guard let media = CatalogMotion.copyMedia(source) else { return false }
            copy = media
        }
        self.cutouts.append(UIBezierPath(roundedRect: a, cornerRadius: source.layer.cornerRadius))
        copy.clipsToBounds = true
        copy.layer.cornerRadius = target.layer.cornerRadius
        copy.frame = b
        self.addSubview(copy)
        guard let index = recentIndex else {
            let duration = 0.66
            CatalogMotion.move(copy, from: a, duration: duration, delay: delay)
            // Both holds expire in the same compositor frame, including a staggered start.
            let hold = CABasicAnimation(keyPath: "opacity")
            hold.duration = delay + duration
            hold.fromValue = 0
            hold.toValue = 0
            target.layer.add(hold, forKey: "catalog.opacity")
            copy.alpha = 0
            hold.fromValue = 1
            hold.toValue = 1
            copy.layer.add(hold, forKey: "catalog.opacity")
            return true
        }
        CatalogMotion.land(copy, from: a, index: index)
        let fade = 0.73 + Double(index)*0.085
        CatalogMotion.fadeIn(target, delay: fade-0.06, duration: 0.15)
        UIView.animate(withDuration: 0.17, delay: fade, options: [.allowUserInteraction,.curveEaseOut], animations: {
            copy.alpha = 0
        }, completion: { _ in copy.removeFromSuperview() })
        return true
    }

    func finish(duration: Double) {
        let mask = CAShapeLayer()
        mask.fillRule = .evenOdd
        mask.path = self.cutouts.cgPath
        self.backdrop.layer.mask = mask
        CatalogMotion.dissolve(self.backdrop, duration: duration)
        DispatchQueue.main.asyncAfter(deadline: .now()+1.3) { [weak self] in self?.removeFromSuperview() }
    }
}

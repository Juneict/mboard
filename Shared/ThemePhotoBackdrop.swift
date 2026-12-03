import ImageIO
import UIKit

extension ThemePhoto {
    static func thumbnail(at url: URL, maxPixels: Int) -> CGImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                       kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }

    private static let swatches: NSCache<NSUUID, UIImage> = {
        let cache = NSCache<NSUUID, UIImage>()
        cache.countLimit = 48
        return cache
    }()

    func drawSwatch(in bounds: CGRect) {
        let key = id as NSUUID
        let image: UIImage
        if let cached = Self.swatches.object(forKey: key) { image = cached }
        else {
            guard let file, let cg = Self.thumbnail(at: file, maxPixels: 128) else { return }
            image = UIImage(cgImage: cg)
            Self.swatches.setObject(image, forKey: key)
        }
        let rect = crop(image: image.size, viewport: bounds.size)
        let width = bounds.width / rect.width, height = bounds.height / rect.height
        image.draw(in: CGRect(x: -rect.minX * width, y: -rect.minY * height, width: width, height: height))
    }
}

final class ThemePhotoBackdrop: UIView {
    private let shade = UIView()
    private var photo: ThemePhoto?
    private var image: UIImage?

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        isUserInteractionEnabled = false
        shade.frame = bounds
        shade.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(shade)
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    func display(_ theme: KeyboardTheme, draftImage: UIImage? = nil) {
        let custom: CustomColorTheme?
        if case .custom(let value) = theme { custom = value } else { custom = nil }
        let next = custom?.photo
        if photo?.id != next?.id || (draftImage != nil && draftImage !== image) {
            image = draftImage ?? next?.file.flatMap { UIImage(contentsOfFile: $0.path) }
            layer.contents = image?.cgImage
        }
        photo = next
        backgroundColor = theme.palette.canvas
        shade.backgroundColor = custom?.photoShade
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let image, let photo { layer.contentsRect = photo.crop(image: image.size, viewport: bounds.size) }
    }
}

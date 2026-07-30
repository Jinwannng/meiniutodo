import AppKit

/// Resolves semantic colors against the appearance that will actually draw the
/// menu bar status item.
public enum MenuBarAppearance {
    public static func foregroundColor(for appearance: NSAppearance) -> NSColor {
        var resolvedColor = NSColor.labelColor
        appearance.performAsCurrentDrawingAppearance {
            resolvedColor = NSColor.labelColor.usingColorSpace(.deviceRGB)
                ?? NSColor.labelColor
        }
        return resolvedColor
    }
}

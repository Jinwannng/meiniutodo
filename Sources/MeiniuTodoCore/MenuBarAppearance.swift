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

    public static func foregroundColor(
        for applicationAppearance: NSAppearance,
        statusItemAppearance _: NSAppearance
    ) -> NSColor {
        // NSStatusBarButton often reports a vibrant appearance that describes
        // the button's material, not the system contrast used by the menu bar.
        // The application effective appearance is the stable source for the
        // semantic label color in this context.
        foregroundColor(for: applicationAppearance)
    }
}

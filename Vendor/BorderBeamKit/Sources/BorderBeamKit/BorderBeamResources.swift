import Foundation

enum BorderBeamResources {
    static let bundle: Bundle = {
        guard
            let url = Bundle.main.url(
                forResource: "BorderBeamKit_BorderBeamKit",
                withExtension: "bundle"
            ),
            let bundle = Bundle(url: url)
        else {
            return .module
        }

        return bundle
    }()
}

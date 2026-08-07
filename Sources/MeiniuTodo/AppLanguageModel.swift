import MeiniuTodoCore
import SwiftUI

@MainActor
final class AppLanguageModel: ObservableObject {
    @Published private(set) var language: AppLanguage

    private let store: UserDefaultsAppLanguageStore

    init(store: UserDefaultsAppLanguageStore = .init()) {
        self.store = store
        self.language = store.load()
    }

    var text: AppLocalization {
        AppLocalization(language: language)
    }

    func select(_ language: AppLanguage) {
        self.language = language
        store.save(language)
    }
}

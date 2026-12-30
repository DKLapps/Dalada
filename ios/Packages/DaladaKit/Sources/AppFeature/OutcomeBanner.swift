import DesignComponents
import SwiftUI

extension View {
    /// Действие не удалось — красный баннер сверху (`messageBanner` из DesignKit), виден и над
    /// открытым листом: «Не получилось. Нужна сеть…». `titleKey` — что именно не удалось, ключ из
    /// `Localizable.xcstrings`; `detail` — почему и что делать.
    func failureBanner(_ titleKey: String.LocalizationValue = "own.error.title", detail: Binding<String?>) -> some View {
        failureBanner(message: Binding(
            get: { detail.wrappedValue.map { "\(String(localized: titleKey)). \($0)" } },
            set: { detail.wrappedValue = $0 }
        ))
    }

    /// То же, когда в сообщении уже сказано, что не удалось.
    func failureBanner(message: Binding<String?>) -> some View {
        modifier(FailureBannerModifier(message: message))
    }
}

/// Держится шесть секунд: в тексте — что делать дальше. Пока поверх приложения закрывается системный
/// лист (вход через Apple, Google), баннеру негде встать — он ждёт, когда приложение снова активно.
private struct FailureBannerModifier: ViewModifier {
    @Binding var message: String?

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.messageBanner(
            Binding(get: { scenePhase == .inactive ? nil : message }, set: { message = $0 }),
            type: .error,
            duration: .seconds(6)
        )
    }
}

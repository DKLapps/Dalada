import DesignComponents
import SwiftUI

extension View {
    /// Действие не удалось — красный баннер сверху (`messageBanner` из DesignKit), виден и над
    /// открытым листом. Держится шесть секунд: в тексте — что делать дальше.
    func failureBanner(_ message: Binding<String?>) -> some View {
        messageBanner(message, type: .error, duration: .seconds(6))
    }

    /// То же, но сначала — что именно не удалось («Не удалось войти. Проверьте интернет.»).
    /// `titleKey` — ключ строки из `Localizable.xcstrings`.
    func failureBanner(_ titleKey: String.LocalizationValue, _ detail: Binding<String?>) -> some View {
        failureBanner(Binding(
            get: { detail.wrappedValue.map { "\(String(localized: titleKey)). \($0)" } },
            set: { detail.wrappedValue = $0 }
        ))
    }
}

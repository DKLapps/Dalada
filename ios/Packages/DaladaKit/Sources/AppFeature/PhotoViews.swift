import DaladaCore
import DesignComponents
import DesignTokens
import SwiftUI
import UIKit

// MARK: - Фото в формах

/// Превью выбранного, ещё не загруженного фото — `PhotoTile` из DesignKit.
struct PhotoDraftThumbnail: View {
    let photo: PhotoDraft

    var body: some View {
        PhotoTile(image: UIImage(data: photo.thumbnail))
    }
}

/// Ряд выбранных фото с кнопкой удаления на каждом — `PhotoStrip` из DesignKit.
struct PhotoDraftStrip: View {
    let photos: [PhotoDraft]
    let onRemove: @MainActor (UUID) -> Void

    var body: some View {
        PhotoStrip(photos, onRemove: { onRemove($0.id) }) { photo in
            PhotoTileImage(image: UIImage(data: photo.thumbnail))
        }
    }
}

// MARK: - Загруженные фото

/// Кэш картинок в памяти по пути в хранилище. Подписанные ссылки меняются при каждой загрузке
/// отчётов, а путь — нет, поэтому одно и то же фото за сессию скачивается один раз.
@MainActor
final class PhotoCache {
    static let shared = PhotoCache()

    private let images = NSCache<NSString, UIImage>()
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    func cached(_ path: String) -> UIImage? {
        images.object(forKey: path as NSString)
    }

    func image(path: String, url: URL) async -> UIImage? {
        if let image = cached(path) { return image }
        if let task = inFlight[path] { return await task.value }
        let task = Task<UIImage?, Never> {
            guard let result = try? await URLSession.shared.data(from: url),
                  (result.1 as? HTTPURLResponse)?.statusCode == 200,
                  let image = UIImage(data: result.0)
            else { return nil }
            // Декодирование — не на главном потоке.
            return await image.byPreparingForDisplay() ?? image
        }
        inFlight[path] = task
        let image = await task.value
        inFlight[path] = nil
        if let image {
            images.setObject(image, forKey: path as NSString)
        }
        return image
    }
}

/// Фото из хранилища по подписанной ссылке — `RemotePhoto` из DesignKit: пока грузится — скелетон
/// (или превью `placeholderPath`, если оно уже в кэше), потом фото проявляется. Грузит `PhotoCache`
/// через `DesignKitPhotoLoader` (подключён в `AppBootstrap`); ключ — путь в хранилище.
struct RemotePhoto: View {
    let path: String
    let url: URL?
    var contentMode: ContentMode = .fill
    var placeholderPath: String?

    var body: some View {
        DesignComponents.RemotePhoto(key: path, url: url, contentMode: contentMode, placeholderKey: placeholderPath)
    }
}

extension RemotePhoto {
    /// Фото в клетке, из которой оно открывается на весь экран (`zoomSource` из DesignKit). Обрезано по
    /// клетке до пометки: иначе увеличение начиналось бы от полного кадра, а не от видимой части.
    func zoomTile(id: some Hashable, in namespace: Namespace.ID, cornerRadius: CGFloat) -> some View {
        Color.clear
            .overlay { self }
            .clipped()
            .contentShape(Rectangle())
            .zoomSource(id: id, in: namespace, cornerRadius: cornerRadius)
    }
}

/// Ряд фото отчёта (`PhotoStrip` из DesignKit); тап открывает просмотр на весь экран.
struct ReportPhotoStrip: View {
    let media: [ReportMedia]
    let urls: [String: URL]

    @State private var opened: ReportMedia?
    @Namespace private var zoom

    var body: some View {
        PhotoStrip(media, onOpen: { opened = $0 }) { item in
            RemotePhoto(path: item.thumbnailPath, url: urls[item.thumbnailPath])
                .zoomTile(id: item.id, in: zoom, cornerRadius: AppRadius.md)
        }
        .fullScreenCover(item: $opened) { item in
            PhotoViewer(media: media, urls: urls, selection: item.id)
                .zoomDestination(id: item.id, in: zoom)
        }
    }
}

/// Просмотр фото отчёта на весь экран: `PhotoViewer` из DesignKit (листание, масштаб) над
/// загрузкой фото Dalada.
struct PhotoViewer: View {
    let media: [ReportMedia]
    let urls: [String: URL]
    let selection: UUID

    var body: some View {
        DesignComponents.PhotoViewer(media, selection: selection) { item in
            RemotePhoto(
                path: item.path,
                url: urls[item.path],
                contentMode: .fit,
                placeholderPath: item.thumbnailPath
            )
        }
    }
}

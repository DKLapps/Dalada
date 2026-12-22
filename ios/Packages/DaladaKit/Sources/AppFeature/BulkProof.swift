#if DEBUG
import DaladaCore
import Persistence
import SwiftUI

/// ВРЕМЕННО: экран экипировки с вещами в памяти, для снимков кнопок выбора.
public struct BulkProof: View {
    @State private var lists: ListsStore

    public init() {
        _lists = State(initialValue: ListsStore(backend: nil, database: try! LocalDatabase.inMemory()))
    }

    public var body: some View {
        NavigationStack { GearListView() }
            .environment(lists)
            .task {
                for name in ["Спиннинг", "Катушка", "Палатка"] {
                    lists.save(GearItem(name: name, category: .other))
                }
            }
    }
}
#endif

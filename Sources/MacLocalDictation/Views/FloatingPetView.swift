import SwiftUI

/// Корневой вид плавающей панели: переключает пэта по настройке.
struct FloatingPetView: View {
    @ObservedObject var model: DictationController
    let motion: PetMotion
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: () -> Void

    var body: some View {
        switch model.petKind {
        case .knight:
            KnightButtonView(
                model: model,
                motion: motion,
                onDragChanged: onDragChanged,
                onDragEnded: onDragEnded
            )
        case .buddy:
            BuddyButtonView(
                model: model,
                motion: motion,
                onDragChanged: onDragChanged,
                onDragEnded: onDragEnded
            )
        }
    }
}

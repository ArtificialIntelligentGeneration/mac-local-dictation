import SwiftUI

struct FloatingButtonView: View {
    @ObservedObject var model: DictationController
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: () -> Void

    @State private var isHovering = false

    var body: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .overlay {
                    Circle()
                        .strokeBorder(.white.opacity(0.24), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.22), radius: 14, y: 6)

            Circle()
                .fill(model.status.color.gradient)
                .padding(8)

            Image(systemName: model.status.symbol)
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(.white)
                .symbolEffect(.pulse, isActive: model.status == .recording)

            Circle()
                .fill(model.coreRunning ? .green : .gray)
                .frame(width: 10, height: 10)
                .overlay {
                    Circle().stroke(.white.opacity(0.9), lineWidth: 2)
                }
                .offset(x: 23, y: 23)
        }
        .frame(width: 70, height: 70)
        .scaleEffect(isHovering ? 1.06 : 1)
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isHovering)
        .contentShape(Circle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            model.toggleDictation()
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    onDragChanged(value.translation)
                }
                .onEnded { _ in
                    onDragEnded()
                }
        )
        .help(model.status.title)
    }
}

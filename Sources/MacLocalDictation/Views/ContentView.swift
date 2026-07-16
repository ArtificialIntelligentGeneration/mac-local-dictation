import SwiftUI

struct ContentView: View {
    @ObservedObject var model: DictationController

    var body: some View {
        VStack(spacing: 24) {
            statusOrb

            VStack(spacing: 6) {
                Text(model.status.title)
                    .font(.title2.weight(.semibold))

                Text(model.status.detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: model.toggleDictation) {
                Label(primaryActionTitle, systemImage: model.status.symbol)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(model.status == .recording ? .red : .accentColor)

            VStack(spacing: 12) {
                Toggle("Плавающая кнопка поверх окон", isOn: $model.isOverlayVisible)

                Picker("Персонаж", selection: $model.petKind) {
                    ForEach(PetKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Label(
                        model.coreRunning ? "Движок запущен" : "Движок не запущен",
                        systemImage: model.coreRunning
                            ? "checkmark.circle.fill"
                            : "exclamationmark.circle"
                    )
                    .foregroundStyle(model.coreRunning ? .green : .secondary)

                    Spacer()

                    Text("⌘⌃⌥D")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                if !model.accessibilityGranted {
                    Button("Разрешить управление клавиатурой") {
                        model.requestAccessibility()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
        .padding(28)
        .frame(width: 420, height: 480)
    }

    private var statusOrb: some View {
        ZStack {
            Circle()
                .fill(model.status.color.opacity(0.16))
                .frame(width: 112, height: 112)

            Circle()
                .fill(model.status.color.gradient)
                .frame(width: 76, height: 76)
                .shadow(color: model.status.color.opacity(0.35), radius: 18)

            Image(systemName: model.status.symbol)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .symbolEffect(.pulse, isActive: model.status == .recording)
        }
    }

    private var primaryActionTitle: String {
        model.status == .recording
            ? "Завершить и распознать"
            : "Начать диктовку"
    }
}

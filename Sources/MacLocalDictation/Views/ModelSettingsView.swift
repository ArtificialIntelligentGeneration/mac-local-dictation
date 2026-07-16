import SwiftUI

struct ModelSettingsView: View {
    @State private var selectedModel = DictationModel.saved()
    @State private var saveError: String?

    var body: some View {
        Form {
            Picker("Модель распознавания", selection: $selectedModel) {
                ForEach(DictationModel.allCases) { model in
                    Text(model.title).tag(model)
                }
            }

            Text(selectedModel.detail)
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("Новая модель скачается при следующей диктовке. Выбор применяется без перезапуска.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let saveError {
                Text(saveError)
                    .foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 480)
        .onChange(of: selectedModel) { _, model in
            do {
                try model.save()
                saveError = nil
            } catch {
                saveError = "Не удалось сохранить выбор модели."
            }
        }
    }
}

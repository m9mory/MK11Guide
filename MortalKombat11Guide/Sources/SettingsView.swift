import SwiftUI

struct SettingsView: View {
    @AppStorage("controllerPlatform") private var platformRawValue = ControllerPlatform.xbox.rawValue

    private var selectedPlatform: ControllerPlatform {
        ControllerPlatform(rawValue: platformRawValue) ?? .xbox
    }

    var body: some View {
        ZStack {
            BackgroundView()
            Form {
                Section("Платформа") {
                    Picker("Геймпад", selection: $platformRawValue) {
                        ForEach(ControllerPlatform.allCases) { platform in
                            Text(platform.title).tag(platform.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("Обозначения кнопок автоматически меняются во всех комбо и фаталити.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Кнопки ввода") {
                    ForEach(["1", "2", "3", "4"], id: \.self) { notation in
                        HStack {
                            Text(notation)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(selectedPlatform.buttonLabel(for: notation))
                                .font(.headline)
                        }
                    }
                }

                Section {
                    Text("Направления отображаются стрелками: вперёд →, назад ←, вверх ↑, вниз ↓.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }
}


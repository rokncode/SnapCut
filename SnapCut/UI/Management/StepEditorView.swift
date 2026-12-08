import SwiftUI

struct StepEditorView: View {
    @Binding var step: Step
    var onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TextField("Step Label", text: $step.label)
                    .textFieldStyle(.roundedBorder)
                Toggle(isOn: $step.isSensitive) {
                    Image(systemName: step.isSensitive ? "lock.fill" : "lock.open")
                }
                .toggleStyle(.button)
                .help(step.isSensitive ? Text("Sensitive") : Text("Normal"))

                Picker("", selection: $step.copyBehavior) {
                    Text("Immediate").tag(CopyBehavior.immediate)
                    Text("On tap").tag(CopyBehavior.onAction)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
                .labelsHidden()

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }
            if step.isSensitive {
                SecureField("Content", text: $step.content)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
            } else {
                TextField("Content", text: $step.content, axis: .vertical)
                    .lineLimit(2...6)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
            }
        }
        .padding(.vertical, 4)
    }
}

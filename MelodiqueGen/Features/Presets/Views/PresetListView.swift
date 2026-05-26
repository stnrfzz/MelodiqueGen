import SwiftUI

// MARK: - PresetListView

/// Presents built-in and user-created presets in a styled list.
///
/// Built-in presets are read-only. Custom presets support swipe-to-delete.
/// A "Save Current" button at the bottom prompts for a name and persists
/// the active parameters as a new custom preset.
struct PresetListView: View {

    var viewModel: PresetViewModel

    /// The current generator parameters to save as a new preset.
    let currentParameters: GeneratorParameters

    /// Called when the user selects a preset.
    let onSelect: (Preset) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var showSaveAlert = false
    @State private var newPresetName = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient
                    .ignoresSafeArea()

                List {
                    // ── Built-in Presets ─────────────────────────────
                    Section {
                        ForEach(viewModel.builtInPresets) { preset in
                            presetRow(preset)
                        }
                    } header: {
                        Text("Built-in")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .listRowBackground(AppTheme.surface)

                    // ── Custom Presets ───────────────────────────────
                    Section {
                        if viewModel.customPresets.isEmpty {
                            Text("No custom presets yet")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                                .listRowBackground(AppTheme.surface)
                        } else {
                            ForEach(viewModel.customPresets) { preset in
                                presetRow(preset)
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    let preset = viewModel.customPresets[index]
                                    viewModel.deleteCustomPreset(preset)
                                }
                            }
                        }
                    } header: {
                        Text("Custom")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .listRowBackground(AppTheme.surface)

                    // ── Save Current ────────────────────────────────
                    Section {
                        Button(action: {
                            newPresetName = ""
                            showSaveAlert = true
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(AppTheme.primary)
                                Text("Save Current Settings")
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }
                    }
                    .listRowBackground(AppTheme.surface)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Presets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.primary)
                }
            }
            .alert("Save Preset", isPresented: $showSaveAlert) {
                TextField("Preset name", text: $newPresetName)
                Button("Cancel", role: .cancel) { }
                Button("Save") {
                    let trimmed = newPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    viewModel.saveCustomPreset(name: trimmed, parameters: currentParameters)
                }
            } message: {
                Text("Enter a name for your preset.")
            }
            .onAppear {
                viewModel.loadCustomPresets()
            }
        }
    }

    // MARK: - Preset Row

    private func presetRow(_ preset: Preset) -> some View {
        Button(action: {
            HapticService.light()
            onSelect(preset)
            dismiss()
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(preset.name)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    HStack(spacing: AppTheme.Spacing.sm) {
                        parameterBadge(
                            label: ParameterFormatter.formatBPM(preset.parameters.bpm),
                            color: AppTheme.primary
                        )
                        parameterBadge(
                            label: "D: \(ParameterFormatter.formatPercentage(preset.parameters.density))",
                            color: AppTheme.secondary
                        )
                        parameterBadge(
                            label: "C: \(ParameterFormatter.formatPercentage(preset.parameters.chaos))",
                            color: AppTheme.accent
                        )
                    }
                }

                Spacer()

                if viewModel.selectedPresetID == preset.id {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.primary)
                }

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Parameter Badge

    private func parameterBadge(label: String, color: Color) -> some View {
        Text(label)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

import SwiftUI

struct ScaleSelectorView: View {
    @Binding var selectedRoot: NoteName
    @Binding var selectedScale: ScaleType
    
    @State private var showingScaleSheet = false
    
    var body: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            // Root Note Selector
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: AppTheme.Spacing.md) {
                        ForEach(NoteName.allCases, id: \.self) { note in
                            Circle()
                                .fill(AppTheme.noteColors[note.rawValue])
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Text(note.displayName)
                                        .font(.caption.bold())
                                        .foregroundColor(.white)
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: selectedRoot == note ? 2 : 0)
                                )
                                .scaleEffect(selectedRoot == note ? 1.15 : 1.0)
                                .shadow(color: selectedRoot == note ? AppTheme.noteColors[note.rawValue].opacity(0.8) : .clear, radius: 8)
                                .onTapGesture {
                                    withAnimation {
                                        selectedRoot = note
                                        proxy.scrollTo(note, anchor: .center)
                                        HapticService.light()
                                    }
                                }
                                .id(note)
                        }
                    }
                    .padding(.horizontal, AppTheme.Spacing.md)
                }
                .onAppear {
                    proxy.scrollTo(selectedRoot, anchor: .center)
                }
            }
            .accessibilityLabel("Root Note")
            
            // Scale Type Selector
            Button(action: {
                showingScaleSheet = true
            }) {
                HStack {
                    Text(selectedScale.displayName)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding()
                .glassCard()
            }
            .accessibilityLabel("Scale Type, \(selectedScale.displayName)")
            .sheet(isPresented: $showingScaleSheet) {
                NavigationStack {
                    List {
                        ForEach(ScaleType.allCases) { scale in
                            Button(action: {
                                selectedScale = scale
                                showingScaleSheet = false
                            }) {
                                HStack {
                                    Text(scale.displayName)
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    if selectedScale == scale {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(AppTheme.primary)
                                    }
                                }
                            }
                            .listRowBackground(AppTheme.surface)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(AppTheme.backgroundGradient.ignoresSafeArea())
                    .navigationTitle("Select Scale")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Done") {
                                showingScaleSheet = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }
}

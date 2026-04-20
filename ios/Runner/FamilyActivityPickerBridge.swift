// ios/Runner/FamilyActivityPickerBridge.swift
// SwiftUI bridge for the native FamilyActivityPicker.
// Presented as a UIHostingController modal from ScreenTimeManager.

import SwiftUI
import FamilyControls

@available(iOS 16.0, *)
struct ActivityPickerView: View {
    @State var selection: FamilyActivitySelection
    let vaultId: String
    let onDone: (FamilyActivitySelection) -> Void
    let onCancel: () -> Void

    init(
        initialSelection: FamilyActivitySelection,
        vaultId: String,
        onDone: @escaping (FamilyActivitySelection) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self._selection = State(initialValue: initialSelection)
        self.vaultId = vaultId
        self.onDone = onDone
        self.onCancel = onCancel
    }

    var body: some View {
        NavigationView {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle("Select Apps to Block")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            onCancel()
                        }
                        .foregroundColor(.red)
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            onDone(selection)
                        }
                        .fontWeight(.semibold)
                    }
                }
        }
    }
}

import SwiftUI

struct EditModeButton: View {

    @Binding var editMode: EditMode

    var body: some View {
        SectionHeaderButton(title: editMode.isEditing ? .globalDone : .globalEdit) {
            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
        }
    }
}

struct SectionHeaderButton: View {

    let title: LocalizedStringResource
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Text(title)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
        .padding(.vertical, -12)
        .padding(.horizontal, -16)
    }
}

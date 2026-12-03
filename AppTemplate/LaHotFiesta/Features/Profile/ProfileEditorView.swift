import SwiftUI
import PhotosUI
import ImageIO
import UniformTypeIdentifiers

struct ProfileEditorView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let user: UserAccount
    @State private var name: String
    @State private var avatarData: Data?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var error: LocalizedStringResource?
    @FocusState private var nameFocused: Bool

    init(user: UserAccount) {
        self.user = user
        _name = State(initialValue: user.displayName)
        _avatarData = State(initialValue: user.avatarData)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSave: Bool {
        selectedPhoto == nil && !trimmedName.isEmpty && (trimmedName != user.displayName || avatarData != user.avatarData)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(title: "Edit profile")

                VStack(spacing: 14) {
                    ProfileAvatar(name: trimmedName, data: avatarData, size: 104)
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Choose photo", systemImage: "photo")
                    }
                    .buttonStyle(GhostButtonStyle())
                    if selectedPhoto != nil {
                        ProgressView("Loading photo…")
                            .font(.footnote)
                    }
                }
                .frame(maxWidth: .infinity)
                .fiestaCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Display name")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Fiesta.gold)
                    FiestaField(icon: "person.fill") {
                        TextField("Display name", text: $name)
                            .textInputAutocapitalization(.words)
                            .focused($nameFocused)
                            .submitLabel(.done)
                            .onSubmit { nameFocused = false }
                    }
                }

                if let error {
                    Label { Text(error) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(hex: 0xFF6B6B))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button("Save", action: save)
                    .buttonStyle(FiestaButtonStyle())
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.55)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(FiestaBackground())
        .navigationBarTitleDisplayMode(.inline)
        .task(id: selectedPhoto) {
            if let selectedPhoto { await loadPhoto(selectedPhoto) }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) async {
        guard !Task.isCancelled else { return }
        error = nil
        do {
            let avatar = try await item.loadTransferable(type: ProfilePhoto.self)
            guard !Task.isCancelled, selectedPhoto == item else { return }
            if let avatar {
                avatarData = avatar.data
            } else {
                error = "Unable to load the selected photo."
            }
        } catch {
            guard !Task.isCancelled, selectedPhoto == item else { return }
            self.error = "Unable to load the selected photo."
        }
        selectedPhoto = nil
    }

    private func save() {
        do {
            try store.updateProfile(userID: user.id, displayName: trimmedName, avatarData: avatarData)
            dismiss()
        } catch {
            self.error = "Unable to save profile changes. Please try again."
        }
    }
}

struct ProfileAvatar: View {
    let name: String
    let data: Data?
    let size: CGFloat

    private var initials: String {
        String(name.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first)).uppercased()
    }

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(initials)
                    .font(.system(size: size * 0.375, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .background(Fiesta.fireGradient)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Fiesta.goldGradient, lineWidth: 2))
    }
}

private struct ProfilePhoto: Transferable {
    let data: Data

    private enum ImportError: Error { case invalidImage }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { file in
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 512
            ] as CFDictionary
            let encoded = NSMutableData()
            guard let source = CGImageSourceCreateWithURL(file.file as CFURL, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
                  let destination = CGImageDestinationCreateWithData(encoded, UTType.jpeg.identifier as CFString, 1, nil)
            else { throw ImportError.invalidImage }

            let compression = [kCGImageDestinationLossyCompressionQuality: 0.86] as CFDictionary
            CGImageDestinationAddImage(destination, image, compression)
            guard CGImageDestinationFinalize(destination) else { throw ImportError.invalidImage }
            return ProfilePhoto(data: encoded as Data)
        }
    }
}

import SwiftUI

struct AuthView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let closeTitle: LocalizedStringResource

    @State private var isRegister = true
    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now
    @State private var password = ""
    @State private var confirm = ""
    @State private var acceptedRules = false
    @State private var error: String?
    @FocusState private var phoneFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    modeSwitch

                    VStack(spacing: 12) {
                        if isRegister {
                            FiestaField(icon: "person.fill") {
                                TextField("Full name", text: $name)
                                    .textContentType(.name)
                                    .textInputAutocapitalization(.words)
                            }
                        }
                        FiestaField(icon: "envelope.fill") {
                            TextField("Email", text: $email)
                                .keyboardType(.emailAddress)
                                .textContentType(.username)
                                .textInputAutocapitalization(.never)
                        }
                        if isRegister {
                            FiestaField(icon: "phone.fill") {
                                TextField("Phone (optional)", text: $phone)
                                    .keyboardType(.phonePad)
                                    .textContentType(.telephoneNumber)
                                    .focused($phoneFocused)
                            }
                            FiestaField(icon: "calendar") {
                                DatePicker("Date of birth", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
                            }
                        }
                        PasswordField(icon: "lock.fill", placeholder: "Password", text: $password,
                                      contentType: isRegister ? .newPassword : .password)
                            .id(isRegister)
                        if isRegister {
                            PasswordField(icon: "lock.rotation", placeholder: "Confirm password", text: $confirm,
                                          contentType: .newPassword)
                            Button {
                                acceptedRules.toggle()
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: acceptedRules ? "checkmark.square.fill" : "square")
                                        .font(.title3)
                                        .foregroundStyle(Fiesta.gold)
                                    Text("I am 18 or older and accept the club rules and the responsible gaming policy.")
                                        .font(.footnote)
                                        .foregroundStyle(.white.opacity(0.75))
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 4)
                        }
                    }

                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color(hex: 0xFF6B6B))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button(isRegister ? "Join the club" : "Sign in", action: submit)
                        .buttonStyle(FiestaButtonStyle())

                    ResponsibleNote()
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .keyboardDone(when: phoneFocused) { phoneFocused = false }
            .background(FiestaBackground())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Text(closeTitle) }
                }
            }
        }
    }

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach([true, false], id: \.self) { reg in
                Button {
                    withAnimation(.spring(duration: 0.3)) { isRegister = reg; error = nil }
                } label: {
                    Text(reg ? "Sign up" : "Sign in")
                        .font(.system(.subheadline, design: .rounded).weight(.heavy))
                        .foregroundStyle(isRegister == reg ? Color(hex: 0x3A0B00) : .white.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            if isRegister == reg {
                                Capsule().fill(Fiesta.goldGradient)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(Color.black.opacity(0.35)))
        .overlay(Capsule().strokeBorder(Fiesta.gold.opacity(0.4), lineWidth: 1))
    }

    private func submit() {
        do {
            if isRegister {
                try store.register(name: name, email: email, phone: phone, birthDate: birthDate,
                                   password: password, confirm: confirm, acceptedRules: acceptedRules)
            } else {
                try store.login(email: email, password: password)
            }
            dismiss()
        } catch {
            withAnimation { self.error = error.localizedDescription }
        }
    }
}

private struct PasswordField: View {
    let icon: String
    let placeholder: LocalizedStringResource
    @Binding var text: String
    let contentType: UITextContentType

    @State private var isVisible = false

    var body: some View {
        FiestaField(icon: icon) {
            PasswordInput(placeholder: String(localized: placeholder), text: $text,
                          contentType: contentType, isSecure: !isVisible)

            Button {
                isVisible.toggle()
            } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .foregroundStyle(Fiesta.gold)
                    .frame(width: 36, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isVisible ? "Hide password" : "Show password")
        }
    }
}

private struct PasswordInput: UIViewRepresentable {
    let placeholder: String
    @Binding var text: String
    let contentType: UITextContentType
    let isSecure: Bool

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.textContentType = contentType
        field.isSecureTextEntry = isSecure
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = .label
        field.tintColor = UIColor(Fiesta.gold)
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.returnKeyType = .done
        field.delegate = context.coordinator
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged), for: .editingChanged)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.text = $text
        field.placeholder = placeholder
        if field.text != text {
            field.text = text
        }
        guard field.isSecureTextEntry != isSecure else { return }

        let selection = field.selectedTextRange.map {
            (field.offset(from: field.beginningOfDocument, to: $0.start),
             field.offset(from: field.beginningOfDocument, to: $0.end))
        }
        field.isSecureTextEntry = isSecure

        // Reinsert the current value so the next keystroke appends to it in secure mode.
        if field.isFirstResponder, !text.isEmpty {
            let currentText = text
            context.coordinator.isRestoringText = true
            field.text = nil
            field.insertText(currentText)
            context.coordinator.isRestoringText = false

            if let (startOffset, endOffset) = selection,
               let start = field.position(from: field.beginningOfDocument, offset: startOffset),
               let end = field.position(from: field.beginningOfDocument, offset: endOffset) {
                field.selectedTextRange = field.textRange(from: start, to: end)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var text: Binding<String>
        var isRestoringText = false

        init(text: Binding<String>) { self.text = text }

        @objc func editingChanged(_ field: UITextField) {
            guard !isRestoringText else { return }
            text.wrappedValue = field.text ?? ""
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return false
        }
    }
}

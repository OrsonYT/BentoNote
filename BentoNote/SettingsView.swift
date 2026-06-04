import SwiftUI
import LocalAuthentication

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appTheme") private var appTheme = "System"
    @AppStorage("defaultNoteColor") private var defaultNoteColor = "#A2D2FF"
    @AppStorage("faceIDEnabled") private var faceIDEnabled = false
    @State private var biometricStatus = ""
    
    let themes = ["System", "Light", "Dark"]
    let colors = ["#FFADAD", "#FFD6A5", "#FDFFB6", "#CAFFBF", "#9BF6FF", "#A0C4FF", "#BDB2FF", "#FFC6FF"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Sécurité (Face ID)") {
                    Toggle("Activer Face ID", isOn: $faceIDEnabled)
                        .onChange(of: faceIDEnabled) { oldValue, newValue in
                            if newValue {
                                authenticate()
                            }
                        }
                    if !biometricStatus.isEmpty {
                        Text(biometricStatus)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section("Appearance") {
                    Picker("Theme", selection: $appTheme) {
                        ForEach(themes, id: \.self) { theme in
                            Text(theme).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Défauts") {
                    Text("Default Note Color")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(colors, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex) ?? .blue)
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle().stroke(Color.primary, lineWidth: defaultNoteColor == hex ? 2 : 0)
                                    )
                                    .onTapGesture {
                                        defaultNoteColor = hex
                                    }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                
                Section("CloudKit") {
                    HStack {
                        Image(systemName: "icloud.circle.fill")
                            .foregroundColor(.blue)
                        Text("iCloud Sync")
                        Spacer()
                        Text("Active")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Premium & Widgets") {
                    NavigationLink {
                        List {
                            Text("Les widgets iOS sont configurés automatiquement avec vos notes épinglées.")
                            Text("Assurez-vous d'avoir iOS 17+ pour une expérience optimale.")
                        }
                        .navigationTitle("Widgets")
                    } label: {
                        HStack {
                            Image(systemName: "square.grid.2x2.fill")
                                .foregroundColor(.orange)
                            Text("Widgets iOS")
                        }
                    }
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    Text("BentoNote - Organisez vos idées avec style.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Paramètres")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
        .preferredColorScheme(appTheme == "Light" ? .light : appTheme == "Dark" ? .dark : nil)
    }
    
    private func authenticate() {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            let reason = "Activez Face ID pour sécuriser vos notes."

            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, authenticationError in
                DispatchQueue.main.async {
                    if success {
                        biometricStatus = ""
                    } else {
                        faceIDEnabled = false
                        biometricStatus = "Échec de l'authentification."
                    }
                }
            }
        } else {
            faceIDEnabled = false
            biometricStatus = "Biométrie non disponible sur cet appareil."
        }
    }
}

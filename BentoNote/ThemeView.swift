import SwiftUI

// MARK: - Model

struct AppThemeConfig: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var accentColorHex: String
    var backgroundColorHex: String
    var cardColorHex: String
    var textColorHex: String
}

// MARK: - Presets

struct PresetThemes {
    static let all: [AppThemeConfig] = [
        AppThemeConfig(name: "Océan",             accentColorHex: "#0077B6", backgroundColorHex: "#CAF0F8", cardColorHex: "#90E0EF", textColorHex: "#03045E"),
        AppThemeConfig(name: "Forêt",             accentColorHex: "#2D6A4F", backgroundColorHex: "#D8F3DC", cardColorHex: "#95D5B2", textColorHex: "#1B4332"),
        AppThemeConfig(name: "Coucher de soleil", accentColorHex: "#F4845F", backgroundColorHex: "#FFF3E0", cardColorHex: "#FFCCBC", textColorHex: "#BF360C"),
        AppThemeConfig(name: "Lavande",           accentColorHex: "#7B2D8B", backgroundColorHex: "#F3E5F5", cardColorHex: "#CE93D8", textColorHex: "#4A148C"),
        AppThemeConfig(name: "Minuit",            accentColorHex: "#4FC3F7", backgroundColorHex: "#0D1B2A", cardColorHex: "#1B2A3B", textColorHex: "#E0F7FA"),
        AppThemeConfig(name: "Rose Gold",         accentColorHex: "#C9706A", backgroundColorHex: "#FFF0F0", cardColorHex: "#F8C8C8", textColorHex: "#7B2D2D"),
        AppThemeConfig(name: "Menthe",            accentColorHex: "#00897B", backgroundColorHex: "#E0F2F1", cardColorHex: "#80CBC4", textColorHex: "#004D40"),
        AppThemeConfig(name: "Sable",             accentColorHex: "#A1887F", backgroundColorHex: "#EFEBE9", cardColorHex: "#D7CCC8", textColorHex: "#4E342E"),
    ]
}

// MARK: - Color Helpers
// ⚠️ Color(hex:) est dans ContentView.swift — on ajoute uniquement hexString() ici

private extension Color {
    func hexString() -> String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}

// Couleurs "système" de l'app originale
private enum DefaultAppColors {
    // Accent iOS natif (bleu système)
    static var accent: Color     { Color(UIColor.systemBlue) }
    // Fond de l'app
    static var background: Color { Color(UIColor.systemBackground) }
    // Fond secondaire (fond des cartes dans une List/Form)
    static var card: Color       { Color(UIColor.secondarySystemBackground) }
    // Texte principal
    static var text: Color       { Color(UIColor.label) }
}

// MARK: - ThemeView

struct ThemeView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("customThemeData") private var customThemeData: Data = Data()
    @AppStorage("activeThemeData") private var activeThemeData: Data = Data()
    @AppStorage("useCustomTheme")  private var useCustomTheme = false

    @State private var selectedTab  = 0
    @State private var themeName    = "Mon Thème"
    @State private var accentColor  = DefaultAppColors.accent
    @State private var bgColor      = DefaultAppColors.background
    @State private var cardColor    = DefaultAppColors.card
    @State private var textColor    = DefaultAppColors.text
    @State private var showAlert    = false
    @State private var alertMessage = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $selectedTab) {
                    Text("Choisir").tag(0)
                    Text("Créateur").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 10)
                .padding(.bottom, 4)

                if selectedTab == 0 {
                    presetsTab
                } else {
                    creatorTab
                }
            }
            .navigationTitle("Personnalisation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Terminé") { dismiss() }
                }
            }
            .alert(alertMessage, isPresented: $showAlert) {
                Button("OK", role: .cancel) {}
            }
            .onAppear { loadFromActive() }
        }
    }

    // MARK: - Onglet Choisir

    private var presetsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Thème actif
                Text("Thème actuel")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)

                ActiveThemeBanner(
                    useCustomTheme: useCustomTheme,
                    activeThemeData: activeThemeData
                )
                .padding(.horizontal)

                Divider().padding(.horizontal)

                Text("Préréglages")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 12
                ) {
                    // Carte Système — remet l'app à son état original
                    SystemThemeCard(isSelected: !useCustomTheme)
                        .onTapGesture { applySystemTheme() }

                    ForEach(PresetThemes.all) { theme in
                        PresetThemeCard(
                            theme: theme,
                            isSelected: isActivePreset(theme.name)
                        )
                        .onTapGesture { applyPreset(theme) }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .padding(.top, 12)
        }
    }

    // MARK: - Onglet Créateur

    private var creatorTab: some View {
        ScrollView {
            VStack(spacing: 20) {

                // Preview live
                VStack(alignment: .leading, spacing: 6) {
                    Text("Aperçu en temps réel")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    LivePreview(
                        accent: accentColor,
                        bg: bgColor,
                        card: cardColor,
                        text: textColor,
                        isSystem: false
                    )
                }
                .padding(.horizontal)

                Divider()

                // Formulaire couleurs
                VStack(spacing: 14) {
                    HStack {
                        Text("Nom")
                            .frame(width: 130, alignment: .leading)
                        TextField("Mon Thème", text: $themeName)
                            .textFieldStyle(.roundedBorder)
                    }
                    ColorPickerRow(label: "Couleur principale", color: $accentColor)
                    ColorPickerRow(label: "Arrière-plan",       color: $bgColor)
                    ColorPickerRow(label: "Couleur carte",      color: $cardColor)
                    ColorPickerRow(label: "Couleur texte",      color: $textColor)
                }
                .padding(.horizontal)

                // Appliquer
                Button(action: saveCustomTheme) {
                    Label("Appliquer ce thème", systemImage: "paintbrush.fill")
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(accentColor)
                        .cornerRadius(14)
                }
                .padding(.horizontal)

                // Reset vers l'app originale
                Button(action: applySystemTheme) {
                    Label("Revenir au thème original", systemImage: "arrow.counterclockwise")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                        )
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .padding(.top)
        }
    }

    // MARK: - Actions

    /// Désactive tout thème custom → retour au design original de BentoNote
    private func applySystemTheme() {
        withAnimation {
            useCustomTheme  = false
            activeThemeData = Data()
        }
        // Remet les états locaux aux valeurs originales de l'app
        themeName   = "Mon Thème"
        accentColor = DefaultAppColors.accent
        bgColor     = DefaultAppColors.background
        cardColor   = DefaultAppColors.card
        textColor   = DefaultAppColors.text

        alertMessage = "Thème original rétabli ✓"
        showAlert = true
    }

    private func applyPreset(_ theme: AppThemeConfig) {
        guard let data = try? JSONEncoder().encode(theme) else { return }
        withAnimation {
            activeThemeData = data
            useCustomTheme  = true
        }
        themeName   = theme.name
        accentColor = Color(hex: theme.accentColorHex)     ?? DefaultAppColors.accent
        bgColor     = Color(hex: theme.backgroundColorHex) ?? DefaultAppColors.background
        cardColor   = Color(hex: theme.cardColorHex)       ?? DefaultAppColors.card
        textColor   = Color(hex: theme.textColorHex)       ?? DefaultAppColors.text
    }

    private func saveCustomTheme() {
        let theme = AppThemeConfig(
            name:               themeName,
            accentColorHex:     accentColor.hexString(),
            backgroundColorHex: bgColor.hexString(),
            cardColorHex:       cardColor.hexString(),
            textColorHex:       textColor.hexString()
        )
        guard let data = try? JSONEncoder().encode(theme) else { return }
        withAnimation {
            customThemeData = data
            activeThemeData = data
            useCustomTheme  = true
        }
        alertMessage = "Thème « \(themeName) » appliqué ✓"
        showAlert = true
    }

    /// Charge l'état depuis le thème actif, ou remet les valeurs originales de l'app
    private func loadFromActive() {
        guard useCustomTheme,
              !activeThemeData.isEmpty,
              let decoded = try? JSONDecoder().decode(AppThemeConfig.self, from: activeThemeData)
        else {
            // Aucun thème custom → couleurs originales de BentoNote
            themeName   = "Mon Thème"
            accentColor = DefaultAppColors.accent
            bgColor     = DefaultAppColors.background
            cardColor   = DefaultAppColors.card
            textColor   = DefaultAppColors.text
            return
        }
        themeName   = decoded.name
        accentColor = Color(hex: decoded.accentColorHex)     ?? DefaultAppColors.accent
        bgColor     = Color(hex: decoded.backgroundColorHex) ?? DefaultAppColors.background
        cardColor   = Color(hex: decoded.cardColorHex)       ?? DefaultAppColors.card
        textColor   = Color(hex: decoded.textColorHex)       ?? DefaultAppColors.text
    }

    private func isActivePreset(_ name: String) -> Bool {
        guard useCustomTheme,
              !activeThemeData.isEmpty,
              let saved = try? JSONDecoder().decode(AppThemeConfig.self, from: activeThemeData)
        else { return false }
        return saved.name == name
    }
}

// MARK: - SystemThemeCard
// Représente visuellement le thème original de BentoNote

struct SystemThemeCard: View {
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Mini nav — copie du vrai style BentoNote
            HStack {
                Text("Bento Lists")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Color(UIColor.label))
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 9))
                        .foregroundColor(Color(UIColor.systemBlue))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color(UIColor.systemBackground))

            // Mini cartes
            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color(UIColor.secondarySystemBackground))
                        .frame(height: 30)
                }
            }
            .padding(6)
            .background(Color(UIColor.systemBackground))

            // Barre bleu iOS
            Rectangle()
                .fill(Color(UIColor.systemBlue))
                .frame(height: 3)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isSelected ? Color(UIColor.systemBlue) : Color.gray.opacity(0.2),
                    lineWidth: isSelected ? 2 : 1
                )
        )
        .scaleEffect(isSelected ? 1.03 : 1.0)
        .animation(.spring(duration: 0.25), value: isSelected)
        .overlay(
            VStack {
                Spacer()
                Spacer()
                Text("Système (Défaut)")
                    .font(.caption2)
                    .padding(.bottom, 6)
            }
        )
        // Hauteur identique aux PresetThemeCard
        .frame(height: 90)
    }
}

// MARK: - PresetThemeCard

struct PresetThemeCard: View {
    let theme: AppThemeConfig
    let isSelected: Bool

    var accent: Color { Color(hex: theme.accentColorHex)     ?? .blue  }
    var bg:     Color { Color(hex: theme.backgroundColorHex) ?? .white }
    var card:   Color { Color(hex: theme.cardColorHex)       ?? .gray  }
    var text:   Color { Color(hex: theme.textColorHex)       ?? .primary }

    var body: some View {
        VStack(spacing: 0) {
            // Mini nav
            HStack {
                Text(theme.name)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(text)
                    .lineLimit(1)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 9))
                        .foregroundColor(accent)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(bg)

            // Mini cartes
            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 5)
                        .fill(card)
                        .frame(height: 30)
                }
            }
            .padding(6)
            .background(bg)

            // Barre accent
            Rectangle()
                .fill(accent)
                .frame(height: 3)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? accent : Color.gray.opacity(0.2), lineWidth: isSelected ? 2 : 1)
        )
        .scaleEffect(isSelected ? 1.03 : 1.0)
        .animation(.spring(duration: 0.25), value: isSelected)
    }
}

// MARK: - ActiveThemeBanner

struct ActiveThemeBanner: View {
    let useCustomTheme: Bool
    let activeThemeData: Data

    var body: some View {
        Group {
            if !useCustomTheme || activeThemeData.isEmpty {
                // Thème original actif
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(UIColor.systemBlue).opacity(0.15))
                            .frame(width: 36, height: 36)
                        Image(systemName: "iphone")
                            .foregroundColor(Color(UIColor.systemBlue))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Thème d'origine")
                            .font(.subheadline).bold()
                        Text("Couleurs système iOS par défaut")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(UIColor.systemBlue))
                }
                .padding()
                .background(Color(UIColor.systemBlue).opacity(0.08))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(UIColor.systemBlue).opacity(0.3), lineWidth: 1)
                )

            } else if let config = try? JSONDecoder().decode(AppThemeConfig.self, from: activeThemeData) {
                // Thème custom actif
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color(hex: config.accentColorHex) ?? .blue)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Image(systemName: "paintbrush.fill")
                                .font(.caption)
                                .foregroundColor(.white)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(config.name)
                            .font(.subheadline).bold()
                        Text("Thème personnalisé actif")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(hex: config.accentColorHex) ?? .blue)
                }
                .padding()
                .background(
                    (Color(hex: config.backgroundColorHex) ?? .blue).opacity(0.25)
                )
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(hex: config.accentColorHex) ?? .blue, lineWidth: 1)
                )
            }
        }
    }
}

// MARK: - ColorPickerRow

struct ColorPickerRow: View {
    let label: String
    @Binding var color: Color

    var body: some View {
        HStack(spacing: 14) {
            Text(label)
                .font(.subheadline)
                .frame(width: 130, alignment: .leading)

            ColorPicker(selection: $color, supportsOpacity: false) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color)
                        .frame(width: 36, height: 36)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                        )
                    Text("Choisir")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - LivePreview

struct LivePreview: View {
    let accent: Color
    let bg: Color
    let card: Color
    let text: Color
    let isSystem: Bool

    // Quand isSystem = true, on utilise les vraies couleurs UIKit
    private var effectiveAccent: Color { isSystem ? DefaultAppColors.accent     : accent }
    private var effectiveBg:     Color { isSystem ? DefaultAppColors.background : bg     }
    private var effectiveCard:   Color { isSystem ? DefaultAppColors.card       : card   }
    private var effectiveText:   Color { isSystem ? DefaultAppColors.text       : text   }

    var body: some View {
        VStack(spacing: 0) {
            // Nav simulée
            HStack {
                Text("Bento Lists")
                    .font(.headline)
                    .foregroundColor(effectiveText)
                Spacer()
                Image(systemName: "plus")
                    .foregroundColor(effectiveAccent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(effectiveBg)

            Divider()

            // Grille de cartes simulées
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 8
            ) {
                ForEach(["Courses", "Idées", "Travail", "Projets"], id: \.self) { label in
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: "doc.fill")
                            .font(.caption)
                            .foregroundColor(effectiveAccent)
                        Text(label)
                            .font(.caption).bold()
                            .foregroundColor(effectiveText)
                        Capsule()
                            .fill(effectiveText.opacity(0.15))
                            .frame(height: 4)
                    }
                    .padding(10)
                    .background(effectiveCard)
                    .cornerRadius(10)
                }
            }
            .padding(10)
            .background(effectiveBg)

            Divider()

            // Bottom bar simulée
            HStack {
                Spacer()
                Image(systemName: "paintpalette.fill")
                    .foregroundColor(effectiveAccent)
                Spacer()
                Image(systemName: "gearshape.fill")
                    .foregroundColor(effectiveAccent)
                Spacer()
            }
            .padding(.vertical, 8)
            .background(effectiveBg)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Preview

#Preview {
    ThemeView()
}

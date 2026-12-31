import SwiftUI

struct FighterListView: View {
    @StateObject private var store = DataStore.shared
    @State private var searchText = ""

    private var filtered: [Fighter] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return store.characters }
        return store.characters.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundView()
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if let error = store.loadError {
                            Text(error)
                                .foregroundStyle(.red)
                                .padding()
                        }
                        ForEach(filtered) { fighter in
                            NavigationLink(value: fighter) {
                                FighterRow(fighter: fighter)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("MK11 Guide")
            .navigationDestination(for: Fighter.self) { fighter in
                FighterDetailView(fighter: fighter)
            }
            .searchable(text: $searchText, prompt: "Поиск бойца")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Настройки")
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct FighterRow: View {
    let fighter: Fighter

    var body: some View {
        HStack(spacing: 14) {
            RemoteImageView(urlString: fighter.image)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(fighter.name)
                    .font(.headline)
                    .foregroundStyle(.white)
                HStack(spacing: 8) {
                    Text("\(fighter.combos.count) комбо")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("•")
                        .foregroundStyle(.secondary)
                    Text("\(fighter.fatalities.count) фаталити")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.red.opacity(0.25), lineWidth: 1)
        )
    }
}

struct FighterDetailView: View {
    let fighter: Fighter
    @State private var difficultyFilter: String = "all"

    private var filteredCombos: [Combo] {
        let sorted = fighter.combos.sorted { $0.difficultyRank < $1.difficultyRank || ($0.difficultyRank == $1.difficultyRank && $0.buttons < $1.buttons) }
        if difficultyFilter == "all" { return sorted }
        return sorted.filter { $0.difficulty == difficultyFilter }
    }

    var body: some View {
        ZStack {
            BackgroundView()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    fatalitySection
                    comboSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle(fighter.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack(spacing: 16) {
            RemoteImageView(urlString: fighter.image)
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 6) {
                Text(fighter.name)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("Фаталити и комбо из лёгких в сложные")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.top, 8)
    }

    private var fatalitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Фаталити", subtitle: "\(fighter.fatalities.count) шт.")
            ForEach(fighter.fatalities) { fatality in
                FatalityCard(fatality: fatality)
            }
        }
    }

    private var comboSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Комбо", subtitle: "\(fighter.combos.count) шт.")
            difficultyPicker
            ForEach(filteredCombos) { combo in
                ComboCard(combo: combo)
            }
        }
    }

    private var difficultyPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterButton("all", "Все")
                filterButton("easy", "Лёгкие")
                filterButton("medium", "Средние")
                filterButton("hard", "Сложные")
            }
        }
    }

    private func filterButton(_ value: String, _ title: String) -> some View {
        Button {
            difficultyFilter = value
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    difficultyFilter == value ? Color.red.opacity(0.85) : Color.white.opacity(0.08),
                    in: Capsule()
                )
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

struct FatalityCard: View {
    let fatality: Fatality
    @AppStorage("controllerPlatform") private var platformRawValue = ControllerPlatform.xbox.rawValue
    @State private var copied = false

    private var platform: ControllerPlatform {
        ControllerPlatform(rawValue: platformRawValue) ?? .xbox
    }

    private var displayedSequence: String {
        InputNotation.display(fatality.sequence, for: platform)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(fatality.name)
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(fatality.isStage ? "STAGE" : "FATALITY")
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.red.opacity(0.3), in: Capsule())
                    .foregroundStyle(.white)
            }
            HStack(spacing: 6) {
                Image(systemName: "location.fill")
                    .font(.caption2)
                Text(fatality.positionTitle)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)

            Text(displayedSequence)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .padding(.vertical, 6)

            Button {
                UIPasteboard.general.string = displayedSequence
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
            } label: {
                Label(copied ? "Скопировано" : "Копировать ввод", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1), in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.red.opacity(0.35), lineWidth: 1)
        )
    }
}

struct ComboCard: View {
    let combo: Combo
    @AppStorage("controllerPlatform") private var platformRawValue = ControllerPlatform.xbox.rawValue
    @State private var copied = false

    private var platform: ControllerPlatform {
        ControllerPlatform(rawValue: platformRawValue) ?? .xbox
    }

    private var displayedSequence: String {
        InputNotation.display(combo.sequence, for: platform)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(combo.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Spacer()
                Text(combo.difficultyTitle)
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(difficultyColor.opacity(0.28), in: Capsule())
                    .foregroundStyle(.white)
                if combo.source != nil {
                    Text("Комьюнити")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.cyan.opacity(0.2), in: Capsule())
                        .foregroundStyle(.cyan)
                }
            }
            Text(displayedSequence)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)
                .padding(.vertical, 2)
            if combo.sequence.contains("~") {
                Text("↷ — отмена в следующий приём: вводи его сразу")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if combo.sequence.localizedCaseInsensitiveContains("AMP") {
                Text("\(platform.amplifyButton) — усиление спецприёма")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Вводов: \(combo.buttons)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if let damage = combo.damage {
                    Text("\(damage) урона")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Button {
                    UIPasteboard.general.string = displayedSequence
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(Color.white.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)
            }
            if let meter = combo.meter, let position = combo.position {
                Text("\(meter) · \(position)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if let source = combo.source, let url = URL(string: source) {
                Link("Источник комбо", destination: url)
                    .font(.caption2)
                    .tint(.cyan)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private var difficultyColor: Color {
        switch combo.difficulty.lowercased() {
        case "easy": return .green
        case "medium": return .orange
        case "hard": return .red
        default: return .gray
        }
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.white)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Rectangle()
                .fill(Color.red.opacity(0.5))
                .frame(height: 2)
                .frame(maxWidth: 60)
        }
    }
}

struct BackgroundView: View {
    var body: some View {
        LinearGradient(
            colors: [Color(red: 0.06, green: 0.06, blue: 0.08), Color(red: 0.12, green: 0.02, blue: 0.02)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct RemoteImageView: View {
    let urlString: String?

    var body: some View {
        if let urlString, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                case .failure:
                    placeholder
                case .empty:
                    placeholder
                @unknown default:
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Image(systemName: "person.fill")
            .font(.title2)
            .foregroundStyle(.secondary)
    }
}





import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var settings: AppSettings
    @Binding var selection: AppSection?
    @State private var searchText = ""

    private func sections(in group: AppSection.Group) -> [AppSection] {
        guard !searchText.isEmpty else { return group.sections }
        return group.sections.filter { section in
            settings.t(section.titleKey).localizedCaseInsensitiveContains(searchText) || section.matches(query: searchText)
        }
    }

    var body: some View {
        // Lista nativa con evidenziazione di sistema: un tentativo precedente di
        // disegnare le righe a mano (per far coincidere lo sfondo della selezione con
        // il colore d'accento scelto) rompeva il layout del testo su macOS. Lo sfondo
        // della selezione resta quindi quello di sistema; il colore d'accento scelto
        // si vede comunque sulle icone.
        // Anche lo sfondo è quello di sistema: uno sfondo nostro coprirebbe il vetro.
        let groups = AppSection.Group.allCases.filter { !sections(in: $0).isEmpty }
        Group {
            if groups.isEmpty {
                ContentUnavailableView.search(text: searchText)
            } else {
                List(selection: $selection) {
                    ForEach(groups) { group in
                        if let titleKey = group.titleKey {
                            Section(settings.t(titleKey)) { rows(in: group) }
                        } else {
                            Section { rows(in: group) }
                        }
                    }
                }
                .listStyle(.sidebar)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("DiskWand")
        .searchable(text: $searchText, placement: .sidebar, prompt: settings.t("sidebar.search_prompt"))
        .navigationSplitViewColumnWidth(min: 235, ideal: 250, max: 320)
    }

    private func rows(in group: AppSection.Group) -> some View {
        ForEach(sections(in: group)) { section in
            Label {
                Text(settings.t(section.titleKey))
                    .lineLimit(1)
            } icon: {
                Image(systemName: section.systemImage)
                    // Sulla riga selezionata il colore di sistema resta leggibile.
                    .foregroundStyle(section == selection ? AnyShapeStyle(.primary) : AnyShapeStyle(settings.accentTheme.color))
            }
            .tag(section)
        }
    }
}

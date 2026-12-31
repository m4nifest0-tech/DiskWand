import Testing
@testable import DiskWand

@MainActor
struct AppSectionTests {
    @Test func allSectionsHaveTitleKeys() {
        for section in AppSection.allCases {
            #expect(!section.titleKey.isEmpty)
        }
    }

    @Test func allSectionTitleKeysAreLocalized() {
        for section in AppSection.allCases {
            for language in AppLanguage.allCases {
                #expect(Localization.string(section.titleKey, language: language) != section.titleKey)
            }
        }
    }

    /// Una sezione nuova dimenticata nei gruppi sparirebbe dalla sidebar.
    @Test func everySectionIsInExactlyOneSidebarGroup() {
        let grouped = AppSection.Group.allCases.flatMap(\.sections)
        #expect(grouped.count == AppSection.allCases.count)
        #expect(Set(grouped) == Set(AppSection.allCases))
    }

    @Test func sidebarGroupsAndQuickAccessAreLocalized() {
        let keys = AppSection.Group.allCases.compactMap(\.titleKey) + DashboardView.quickAccess.map(\.hintKey)
        for key in keys {
            for language in AppLanguage.allCases {
                #expect(Localization.string(key, language: language) != key)
            }
        }
    }

    @Test func keyboardShortcutsAreUniqueAndSequential() {
        let assigned = AppSection.allCases.compactMap(\.keyboardShortcutKey)
        #expect(Set(assigned).count == assigned.count, "Ogni scorciatoia numerica deve comparire una sola volta")
        #expect(assigned == Array("123456789".prefix(assigned.count)))
    }

    @Test func dashboardIsAlwaysCmd1() {
        #expect(AppSection.dashboard.keyboardShortcutKey == "1")
    }

    @Test func everySectionHasNonEmptySearchKeywords() {
        for section in AppSection.allCases {
            #expect(!section.searchKeywords.isEmpty)
        }
    }

    @Test func matchesFindsSectionBySynonym() {
        #expect(AppSection.duplicateFinder.matches(query: "doppi"))
        #expect(AppSection.mailAttachments.matches(query: "posta"))
        #expect(!AppSection.mailAttachments.matches(query: "duplicati"))
    }

    @Test func matchesIsCaseInsensitive() {
        #expect(AppSection.updateManager.matches(query: "HOMEBREW"))
    }
}

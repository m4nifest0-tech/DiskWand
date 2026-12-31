import Foundation

/// Dizionario di stringhe statiche IT/EN. Le stringhe con parti dinamiche (conteggi,
/// dimensioni, nomi di file) restano nelle view come ternari su `settings.language`,
/// per evitare la fragilità di un motore di formattazione generico.
enum Localization {
    struct Entry {
        let it: String
        let en: String
    }

    static func string(_ key: String, language: AppLanguage) -> String {
        guard let entry = table[key] else { return key }
        return language == .italian ? entry.it : entry.en
    }

    private static let table: [String: Entry] = [
        // MARK: Sidebar / sezioni
        "sidebar.dashboard": Entry(it: "Panoramica", en: "Overview"),
        "sidebar.group.cleaning": Entry(it: "Pulizia", en: "Cleaning"),
        "sidebar.group.space": Entry(it: "Spazio", en: "Space"),
        "sidebar.group.apps": Entry(it: "App", en: "Apps"),
        "sidebar.group.mac": Entry(it: "Mac", en: "Mac"),
        "sidebar.smartClean": Entry(it: "Pulizia Automatica", en: "Smart Clean"),
        "sidebar.diskExplorer": Entry(it: "Esplora Disco", en: "Disk Explorer"),
        "sidebar.storage": Entry(it: "Spazio Nascosto", en: "Hidden Space"),
        "sidebar.systemData": Entry(it: "Dati di Sistema", en: "System Data"),
        "sidebar.diskHealth": Entry(it: "Salute SSD", en: "SSD Health"),
        "sidebar.memoryCleaner": Entry(it: "Memoria", en: "Memory"),
        "sidebar.browserCleaner": Entry(it: "Browser", en: "Browsers"),
        "sidebar.mailAttachments": Entry(it: "Allegati Mail", en: "Mail Attachments"),
        "sidebar.cacheCleaner": Entry(it: "Cache e File Temporanei", en: "Cache & Temp Files"),
        "sidebar.restore": Entry(it: "Ripristina", en: "Restore"),
        "sidebar.archScanner": Entry(it: "App Intel su ARM", en: "Intel Apps on ARM"),
        "sidebar.duplicateFinder": Entry(it: "File Duplicati", en: "Duplicate Files"),
        "sidebar.largeFiles": Entry(it: "File di Grandi Dimensioni", en: "Large Files"),
        "sidebar.uninstaller": Entry(it: "Disinstallatore", en: "Uninstaller"),
        "sidebar.loginItems": Entry(it: "Elementi di Avvio", en: "Login Items"),
        "sidebar.updateManager": Entry(it: "Aggiornamenti", en: "Updates"),
        "sidebar.settings": Entry(it: "Impostazioni", en: "Settings"),

        "content.select_section": Entry(it: "Seleziona una sezione", en: "Select a section"),
        "sidebar.search_prompt": Entry(it: "Cerca funzionalità…", en: "Search features…"),
        "sidebar.search_no_results": Entry(it: "Nessun risultato", en: "No results"),
        "menu.goto": Entry(it: "Vai a", en: "Go to"),

        // MARK: Comuni
        "common.cancel": Entry(it: "Annulla", en: "Cancel"),
        "common.reveal_finder": Entry(it: "Rivela nel Finder", en: "Reveal in Finder"),
        "common.preview": Entry(it: "Anteprima", en: "Preview"),
        "common.delete": Entry(it: "Elimina", en: "Delete"),
        "common.move_to_trash": Entry(it: "Sposta nel Cestino", en: "Move to Trash"),
        "common.stop": Entry(it: "Interrompi", en: "Stop"),
        "common.scan_stopped": Entry(it: "Analisi interrotta", en: "Scan stopped"),
        "common.open_system_settings": Entry(it: "Apri Impostazioni di Sistema", en: "Open System Settings"),

        // MARK: Categorie cache
        "category.appCaches": Entry(it: "Cache delle app", en: "App Caches"),
        "category.logs": Entry(it: "Log", en: "Logs"),
        "category.trash": Entry(it: "Cestino", en: "Trash"),
        "category.developer": Entry(it: "File sviluppatore (Xcode/Homebrew/npm/pip)", en: "Developer Files (Xcode/Homebrew/npm/pip)"),
        "category.downloadsInstallers": Entry(it: "Installer scaricati", en: "Downloaded Installers"),
        "category.mailAttachments": Entry(it: "Allegati Mail", en: "Mail Attachments"),

        // MARK: Cache Cleaner
        "cache.scan": Entry(it: "Scansiona", en: "Scan"),
        "cache.clean_selected": Entry(it: "Pulisci selezionati", en: "Clean Selected"),
        "cache.scanning": Entry(it: "Scansione in corso…", en: "Scanning…"),
        "cache.empty": Entry(it: "Nessuna cache o file temporaneo rilevante trovato", en: "No relevant cache or temp files found"),

        // MARK: Ripristino dal Cestino
        "restore.explanation": Entry(
            it: "Elementi spostati nel Cestino da DiskWand: puoi riportarli dove si trovavano finché il Cestino non viene svuotato. Se in quella posizione c'è già altro, non viene mai sovrascritto.",
            en: "Items DiskWand moved to the Trash: you can put them back where they were until the Trash is emptied. Anything already in that location is never overwritten."
        ),
        "restore.empty": Entry(it: "Nessun elemento da ripristinare", en: "Nothing to restore"),
        "restore.refresh_button": Entry(it: "Aggiorna elenco", en: "Refresh list"),
        "restore.select_all": Entry(it: "Seleziona tutto", en: "Select all"),
        "restore.deselect_all": Entry(it: "Deseleziona tutto", en: "Deselect all"),
        "restore.button": Entry(it: "Ripristina selezionati", en: "Restore Selected"),
        "restore.rename_button": Entry(it: "Ripristina con un altro nome", en: "Restore with Another Name"),
        "restore.rename_suffix": Entry(it: "ripristinato", en: "restored"),
        "restore.conflict_badge": Entry(it: "Posizione occupata", en: "Location in use"),
        "restore.conflict_tooltip": Entry(
            it: "Nella posizione originale c'è già un elemento con lo stesso nome, per esempio una cache ricreata dall'app.",
            en: "The original location already has an item with the same name, such as a cache the app has recreated."
        ),
        "restore.error_missing": Entry(it: "L'elemento non è più nel Cestino.", en: "The item is no longer in the Trash."),

        // MARK: Simulazione
        "dryrun.button": Entry(it: "Simula", en: "Dry Run"),
        "dryrun.button_help": Entry(
            it: "Mostra ed esporta l'elenco di ciò che verrebbe pulito, senza toccare nulla.",
            en: "Shows and exports the list of what would be cleaned, without touching anything."
        ),
        "dryrun.title": Entry(it: "Simulazione", en: "Dry Run"),
        "dryrun.subtitle": Entry(it: "Nessun file è stato modificato.", en: "No files were changed."),
        "dryrun.to_trash": Entry(it: "Nel Cestino, ripristinabili", en: "To the Trash, restorable"),
        "dryrun.permanent": Entry(it: "Eliminati definitivamente", en: "Permanently deleted"),
        "dryrun.dns": Entry(it: "La cache DNS di sistema verrebbe svuotata.", en: "The system DNS cache would be flushed."),
        "dryrun.export_csv": Entry(it: "Esporta CSV…", en: "Export CSV…"),
        "dryrun.export_json": Entry(it: "Esporta JSON…", en: "Export JSON…"),
        "dryrun.close": Entry(it: "Chiudi", en: "Close"),

        // MARK: Permission banner (Full Disk Access)
        "permission.steps": Entry(
            it: "In Impostazioni di Sistema → Privacy e Sicurezza → Accesso completo al disco attiva DiskWand, o aggiungila con + se non c'è. Poi esci da DiskWand e riaprila.",
            en: "In System Settings → Privacy & Security → Full Disk Access, turn on DiskWand, or add it with + if it isn't listed. Then quit DiskWand and open it again."
        ),
        "permission.steps_manual_add": Entry(
            it: "In Impostazioni di Sistema → Privacy e Sicurezza → Accesso completo al disco premi +, scegli DiskWand e conferma i passaggi per l'accesso completo. Se scegli solo alcune cartelle, DiskWand analizza solo quelle. Poi esci da DiskWand e riaprila.",
            en: "In System Settings → Privacy & Security → Full Disk Access, click +, choose DiskWand and confirm the steps for full access. If you choose only some folders, DiskWand scans only those. Then quit DiskWand and open it again."
        ),
        "permission.lost_body": Entry(
            it: "Il permesso c'era, ma ora macOS non lo applica: succede dopo un aggiornamento. Se DiskWand è già in elenco, toglila con − e aggiungila di nuovo.",
            en: "The permission was there, but macOS no longer applies it: this happens after an update. If DiskWand is already listed, remove it with − and add it again."
        ),
        "permission.missing_title": Entry(it: "Accesso completo al disco non attivo", en: "Full Disk Access is off"),
        "permission.lost_title": Entry(it: "Accesso completo al disco da concedere di nuovo", en: "Full Disk Access needs to be granted again"),
        "permission.why": Entry(
            it: "Serve ad analizzare Cestino, Safari, Mail e altre cartelle protette. Senza, DiskWand funziona ma le salta.",
            en: "Needed to scan the Trash, Safari, Mail and other protected folders. Without it, DiskWand still works but skips them."
        ),
        "permission.still_protected": Entry(
            it: "Accesso completo al disco è già attivo: macOS protegge comunque queste cartelle, e DiskWand le salta. Non devi fare nulla.",
            en: "Full Disk Access is already on: macOS still protects these folders, and DiskWand skips them. There's nothing you need to do."
        ),
        "permission.reveal_app": Entry(it: "Mostra DiskWand nel Finder", en: "Show DiskWand in Finder"),
        "permission.not_now": Entry(it: "Non ora", en: "Not Now"),
        "permission.full_disk_access": Entry(it: "Accesso completo al disco", en: "Full Disk Access"),
        "permission.status_granted": Entry(it: "Attivo", en: "On"),
        "permission.status_missing": Entry(it: "Non attivo", en: "Off"),
        "permission.status_unknown": Entry(it: "Non verificabile", en: "Can't be checked"),
        "permission.app_management": Entry(it: "Gestione app", en: "App Management"),
        "permission.app_management_why": Entry(
            it: "Serve solo per disinstallare altre app o rimuoverne la parte Intel. Puoi concederlo quando macOS blocca una di queste operazioni.",
            en: "Needed only to uninstall other apps or remove their Intel part. You can grant it when macOS blocks one of these operations."
        ),
        "permission.admin_password": Entry(it: "Password di amministratore", en: "Administrator password"),
        "permission.admin_password_why": Entry(
            it: "La chiede macOS solo per le operazioni sul sistema o su file di altri proprietari, indicando ogni volta il motivo. DiskWand non la vede e non la conserva.",
            en: "macOS asks for it only for operations on the system or on files with another owner, stating the reason each time. DiskWand never sees or stores it."
        ),

        // MARK: Motivo mostrato nella richiesta di password
        "elevation.flushDNS": Entry(it: "DiskWand vuole svuotare la cache DNS.", en: "DiskWand wants to flush the DNS cache."),
        "elevation.purgeMemory": Entry(it: "DiskWand vuole liberare la memoria inattiva.", en: "DiskWand wants to free inactive memory."),
        "elevation.rebuildSpotlight": Entry(it: "DiskWand vuole ricostruire l'indice di Spotlight.", en: "DiskWand wants to rebuild the Spotlight index."),
        "elevation.uninstall": Entry(it: "DiskWand vuole rimuovere l'app e i file scelti che non appartengono al tuo utente.", en: "DiskWand wants to remove the app and the selected files that your user doesn't own."),
        "elevation.forgetReceipts": Entry(it: "DiskWand vuole eliminare le ricevute di installazione dell'app rimossa.", en: "DiskWand wants to delete the removed app's installation receipts."),
        "elevation.disableLoginItem": Entry(it: "DiskWand vuole disattivare un elemento di avvio di sistema.", en: "DiskWand wants to disable a system login item."),
        "elevation.restore": Entry(it: "DiskWand vuole riportare gli elementi scelti nella posizione originale.", en: "DiskWand wants to put the selected items back in their original location."),
        "elevation.thinApp": Entry(it: "DiskWand vuole rimuovere la parte Intel da un'app installata per tutti gli utenti.", en: "DiskWand wants to remove the Intel part from an app installed for all users."),

        // MARK: Arch Scanner
        "arch.scan_button": Entry(it: "Scansiona app installate", en: "Scan installed apps"),
        "arch.filter_intel": Entry(it: "Solo Intel (Rosetta)", en: "Intel only (Rosetta)"),
        "arch.filter_universal": Entry(it: "Universali (Intel + ARM)", en: "Universal (Intel + ARM)"),
        "arch.filter_all": Entry(it: "Tutte", en: "All"),
        "arch.explanation": Entry(
            it: "Le app senza slice arm64 girano solo tramite la traduzione Rosetta 2, più lenta della modalità nativa. Le app universali contengono sia Intel sia ARM: puoi rimuovere la parte Intel per risparmiare spazio, tenendo solo il nativo Apple Silicon.",
            en: "Apps without an arm64 slice only run through Rosetta 2 translation, which is slower than native. Universal apps contain both Intel and ARM: you can remove the Intel part to save space, keeping only the native Apple Silicon build."
        ),
        "arch.empty_intel": Entry(it: "Nessuna app Intel-only trovata: tutto nativo su Apple Silicon 🎉", en: "No Intel-only apps found: everything's native on Apple Silicon 🎉"),
        "arch.empty_universal": Entry(it: "Nessuna app universale trovata", en: "No universal apps found"),
        "arch.empty_all": Entry(it: "Nessuna app trovata", en: "No apps found"),
        "arch.analyzing": Entry(it: "Analisi delle app installate…", en: "Analyzing installed apps…"),
        "arch.badge_intel": Entry(it: "Intel-only", en: "Intel-only"),
        "arch.badge_universal": Entry(it: "Universale", en: "Universal"),
        "arch.mas_unavailable": Entry(it: "Non disponibile (Mac App Store)", en: "Not available (Mac App Store)"),
        "arch.mas_unavailable_help": Entry(
            it: "Le app del Mac App Store verificano la propria firma originale all'avvio: ri-firmarle le romperebbe quasi certamente.",
            en: "Mac App Store apps verify their original signature at launch: re-signing them would almost certainly break them."
        ),
        "arch.remove_intel_button": Entry(it: "Rimuovi Intel", en: "Remove Intel"),
        "arch.app_management_hint": Entry(
            it: "Vai in Impostazioni di Sistema → Privacy e Sicurezza → Gestione app e abilita DiskWand (potrebbe comparire nell'elenco solo dopo questo tentativo).",
            en: "Go to System Settings → Privacy & Security → App Management and enable DiskWand (it may only appear in the list after this attempt)."
        ),

        // MARK: Duplicate Finder
        "dup.folders_header": Entry(it: "Cartelle da analizzare", en: "Folders to scan"),
        "dup.add_folder": Entry(it: "Aggiungi cartella…", en: "Add folder…"),
        "dup.search_button": Entry(it: "Cerca duplicati", en: "Find duplicates"),
        "dup.analyzing": Entry(it: "Analisi dei file in corso…", en: "Analyzing files…"),
        "dup.choose_folder": Entry(it: "Scegli una cartella e avvia la ricerca", en: "Choose a folder and start the search"),
        "dup.hardlink": Entry(it: "Hardlink", en: "Hard link"),
        "dup.hardlink_tooltip": Entry(
            it: "Altri percorsi puntano a questo stesso file: eliminarlo da qui non libera spazio.",
            en: "Other paths point to this same file: deleting it here frees no space."
        ),
        "dup.clone": Entry(it: "Clone APFS", en: "APFS clone"),
        "dup.clone_tooltip": Entry(
            it: "Condivide lo spazio su disco con un'altra copia di questo gruppo: lo spazio si libera solo eliminando tutti i cloni.",
            en: "Shares its disk space with another copy in this group: space is freed only by deleting every clone."
        ),
        "dup.auto_select": Entry(it: "Selezione automatica", en: "Auto-select"),
        "dup.keep_oldest": Entry(it: "Tieni la copia più vecchia", en: "Keep the oldest copy"),
        "dup.keep_newest": Entry(it: "Tieni la copia più recente", en: "Keep the newest copy"),
        "dup.deselect_all": Entry(it: "Deseleziona tutto", en: "Deselect all"),
        "dup.auto_select_tooltip": Entry(
            it: "Seleziona le copie in più in base alla data di modifica, lasciandone sempre almeno una per gruppo. Non elimina nulla: controlla la selezione prima di pulire.",
            en: "Selects the extra copies by modification date, always leaving at least one per group. It deletes nothing: review the selection before cleaning."
        ),
        "dup.no_duplicates": Entry(it: "Nessun duplicato trovato", en: "No duplicates found"),

        // MARK: Uninstaller
        "uninstall.search_placeholder": Entry(it: "Cerca app…", en: "Search apps…"),
        "uninstall.select_app": Entry(it: "Seleziona un'app da disinstallare", en: "Select an app to uninstall"),
        "uninstall.leftovers_header": Entry(it: "File residui trovati", en: "Leftover files found"),
        "uninstall.searching_leftovers": Entry(it: "Ricerca residui…", en: "Searching for leftovers…"),
        "uninstall.no_leftovers": Entry(it: "Nessun file residuo noto trovato.", en: "No known leftover files found."),
        "uninstall.button": Entry(it: "Disinstalla (sposta nel Cestino)", en: "Uninstall (move to Trash)"),
        "uninstall.confirm_button": Entry(it: "Disinstalla", en: "Uninstall"),
        "uninstall.confirm_message": Entry(
            it: "Alcune app (soprattutto quelle del Mac App Store) sono di proprietà di root: se serve, macOS chiederà la password di amministratore per completare la rimozione.",
            en: "Some apps (especially Mac App Store ones) are owned by root: if needed, macOS will ask for the administrator password to complete the removal."
        ),

        "uninstall.confidence.shared": Entry(
            it: "Contenitore di gruppo: può essere usato anche da altre app dello stesso sviluppatore",
            en: "Group container: other apps from the same developer may use it too"
        ),
        "uninstall.confidence.system": Entry(
            it: "In /Library: riguarda tutti gli utenti e può richiedere la password",
            en: "In /Library: affects every user and may require the password"
        ),
        "uninstall.confidence.possible": Entry(
            it: "Nome simile: verifica che appartenga a questa app",
            en: "Similar name: check that it belongs to this app"
        ),
        "uninstall.confidence.receipt": Entry(
            it: "Installato dallo stesso pacchetto .pkg dell'app",
            en: "Installed by the same .pkg package as the app"
        ),
        "uninstall.review_hint": Entry(
            it: "Sono già selezionati solo i residui certi. Quelli con una nota vanno controllati e scelti a mano.",
            en: "Only certain leftovers are preselected. Review the ones with a note and pick them by hand."
        ),
        "uninstall.other_copy": Entry(
            it: "È installata un'altra copia di questa app, che usa gli stessi file: nessun residuo è preselezionato.",
            en: "Another copy of this app is installed and uses the same files: no leftovers are preselected."
        ),
        "uninstall.not_a_leftover": Entry(
            it: "Percorso non riconosciuto come residuo: non è stato toccato.",
            en: "Path not recognized as a leftover: it was left untouched."
        ),
        "uninstall.forget_failed": Entry(
            it: "App rimossa, ma le ricevute di installazione non sono state eliminate.",
            en: "App removed, but its installation receipts couldn't be deleted."
        ),

        // MARK: Update Manager
        "updates.check_button": Entry(it: "Controlla aggiornamenti", en: "Check for updates"),
        "updates.none_available": Entry(it: "Tutto aggiornato", en: "Everything is up to date"),
        "updates.checking": Entry(it: "Controllo aggiornamenti…", en: "Checking for updates…"),
        "updates.none_tools_title": Entry(it: "Homebrew e mas-cli non sono installati", en: "Homebrew and mas-cli aren't installed"),
        "updates.none_tools_desc": Entry(
            it: "DiskWand può controllare gli aggiornamenti solo per pacchetti Homebrew e app dal Mac App Store (tramite mas-cli). Per tutte le altre app, controlla direttamente nel loro menu \"Cerca aggiornamenti\".",
            en: "DiskWand can only check updates for Homebrew packages and Mac App Store apps (via mas-cli). For all other apps, check directly in their own \"Check for Updates\" menu."
        ),
        "updates.mas_missing": Entry(
            it: "mas-cli non installato: gli aggiornamenti da Mac App Store non vengono controllati.",
            en: "mas-cli not installed: Mac App Store updates aren't checked."
        ),
        "updates.install_mas_button": Entry(it: "Installa mas-cli", en: "Install mas-cli"),
        "updates.install_mas_confirm_title": Entry(it: "Installare mas-cli con Homebrew? (brew install mas)", en: "Install mas-cli with Homebrew? (brew install mas)"),
        "updates.install_mas_confirm_message": Entry(
            it: "Serve per controllare e aggiornare le app del Mac App Store. Verrà eseguito il comando 'brew install mas'.",
            en: "Needed to check and update Mac App Store apps. The command 'brew install mas' will be run."
        ),
        "updates.install_button": Entry(it: "Installa", en: "Install"),
        "updates.install_error": Entry(
            it: "Installazione non riuscita. Prova da Terminale con: brew install mas",
            en: "Installation failed. Try from Terminal with: brew install mas"
        ),
        "updates.update_button": Entry(it: "Aggiorna", en: "Update"),

        // MARK: Avvisi e versione di DiskWand
        "lowspace.title": Entry(it: "Spazio su disco in esaurimento", en: "Low disk space"),
        "appupdate.available": Entry(it: "Nuova versione disponibile", en: "New version available"),
        "appupdate.up_to_date": Entry(it: "È l'ultima versione", en: "This is the latest version"),
        "appupdate.not_checked": Entry(it: "Aggiornamenti non ancora controllati", en: "Updates not checked yet"),
        "appupdate.install": Entry(it: "Aggiorna e riavvia", en: "Update and relaunch"),
        "appupdate.retry": Entry(it: "Riprova", en: "Try again"),
        "appupdate.downloading": Entry(it: "Download in corso…", en: "Downloading…"),
        "appupdate.preparing": Entry(it: "Verifica e installazione in corso…", en: "Verifying and installing…"),
        "appupdate.ready": Entry(it: "pronta, si installa alla chiusura dell'app", en: "ready, installs when you quit the app"),
        "appupdate.failed": Entry(it: "Impossibile controllare le nuove versioni su GitHub", en: "Couldn't check for new versions on GitHub"),
        "appupdate.failed_permission": Entry(
            it: "macOS ha bloccato la sostituzione dell'app: abilita DiskWand in Gestione app, poi riprova",
            en: "macOS blocked replacing the app: enable DiskWand in App Management, then try again"
        ),
        "appupdate.failed_location": Entry(
            it: "Sposta DiskWand in Applicazioni e riaprila per poterla aggiornare",
            en: "Move DiskWand to Applications and reopen it to update"
        ),
        "appupdate.failed_cancelled": Entry(it: "Aggiornamento annullato", en: "Update cancelled"),
        "appupdate.failed_install": Entry(
            it: "Aggiornamento non riuscito: resta installata la versione in uso",
            en: "Update failed: the current version is still installed"
        ),
        "appupdate.unsupported": Entry(
            it: "Questa build non può aggiornarsi da sola",
            en: "This build can't update itself"
        ),
        "appupdate.open_release": Entry(it: "Apri pagina di download", en: "Open download page"),

        // MARK: Barra dei menù
        "menubar.open_app": Entry(it: "Apri DiskWand", en: "Open DiskWand"),
        "menubar.open_smart_clean": Entry(it: "Pulizia Automatica…", en: "Smart Clean…"),
        "menubar.quit": Entry(it: "Esci", en: "Quit"),

        // MARK: Dashboard
        "dashboard.disk_usage": Entry(it: "Spazio su disco", en: "Disk Usage"),
        "dashboard.free_space": Entry(it: "Spazio libero", en: "Free space"),
        "dashboard.start_clean": Entry(it: "Avvia Pulizia Automatica", en: "Start Smart Clean"),
        "dashboard.hint.smartClean": Entry(it: "Cache, log e installer", en: "Caches, logs and installers"),
        "dashboard.hint.diskExplorer": Entry(it: "Cosa occupa spazio", en: "What takes up space"),
        "dashboard.hint.duplicateFinder": Entry(it: "Copie identiche", en: "Identical copies"),
        "dashboard.hint.uninstaller": Entry(it: "App e file rimasti", en: "Apps and leftovers"),
        "dashboard.hint.storage": Entry(it: "Backup, Xcode, Docker", en: "Backups, Xcode, Docker"),
        "dashboard.hint.updateManager": Entry(it: "App e DiskWand", en: "Apps and DiskWand"),
        "dashboard.used": Entry(it: "Usati", en: "Used"),
        "dashboard.free": Entry(it: "Liberi", en: "Free"),
        "dashboard.total_freed": Entry(it: "Spazio liberato da DiskWand", en: "Space freed by DiskWand"),
        "dashboard.quick_access": Entry(it: "Accesso rapido", en: "Quick Access"),
        "dashboard.export_button": Entry(it: "Esporta report", en: "Export Report"),
        "dashboard.system_info": Entry(it: "Informazioni di sistema", en: "System Information"),
        "dashboard.processor": Entry(it: "Processore", en: "Processor"),
        "dashboard.memory": Entry(it: "Memoria", en: "Memory"),
        "dashboard.battery": Entry(it: "Batteria", en: "Battery"),
        "dashboard.network": Entry(it: "Rete", en: "Network"),
        "dashboard.battery_charging": Entry(it: "in carica", en: "charging"),
        "dashboard.cores_performance": Entry(it: "Performance", en: "Performance"),
        "dashboard.cores_efficiency": Entry(it: "Efficienza", en: "Efficiency"),
        "dashboard.network_unavailable": Entry(it: "Non connesso", en: "Not connected"),
        "report.title": Entry(it: "Riepilogo pulizia", en: "Cleanup Summary"),
        "report.generated_on": Entry(it: "Generato il", en: "Generated on"),
        "report.footer": Entry(it: "Generato da DiskWand", en: "Generated by DiskWand"),
        "report.export_error": Entry(it: "Impossibile creare il PDF.", en: "Couldn't create the PDF."),
        "report.system_info": Entry(it: "Informazioni sistema", en: "System Information"),
        "report.computer_name": Entry(it: "Nome computer", en: "Computer Name"),
        "report.mac_model": Entry(it: "Modello", en: "Model"),
        "report.macos_version": Entry(it: "Versione macOS", en: "macOS Version"),
        "report.total_capacity": Entry(it: "Capacità totale disco", en: "Total Disk Capacity"),
        "report.contact": Entry(it: "Contatti", en: "Contact"),
        "report.preview_title": Entry(it: "Anteprima report", en: "Report Preview"),
        "report.save_button": Entry(it: "Salva…", en: "Save…"),
        "report.export_success": Entry(it: "PDF esportato con successo.", en: "PDF exported successfully."),

        // MARK: Pulizia automatica
        "smartclean.explanation": Entry(
            it: "Analizza in automatico le categorie sicure (cache app, log, file sviluppatore, installer scaricati), selezionando già tutto tranne il Cestino. Puoi aggiungere la cache DNS, che richiede la password. Controlla l'elenco e conferma: nessuna cancellazione permanente senza il tuo consenso.",
            en: "Automatically scans the safe categories (app caches, logs, developer files, downloaded installers), pre-selecting everything except Trash. You can add the DNS cache, which requires your password. Review the list and confirm: nothing is permanently deleted without your consent."
        ),
        "smartclean.clean_button": Entry(it: "Pulisci Ora", en: "Clean Now"),
        "smartclean.dns_row_title": Entry(it: "Cache DNS di sistema", en: "System DNS Cache"),
        "smartclean.dns_row_subtitle": Entry(
            it: "Risolve problemi di rete legati a indirizzi DNS obsoleti. Richiede la password di amministratore.",
            en: "Fixes network issues caused by stale DNS records. Requires the administrator password."
        ),
        "smartclean.empty": Entry(it: "Niente da pulire: tutto già ottimizzato 🎉", en: "Nothing to clean: already optimized 🎉"),
        "smartclean.dns_success": Entry(it: "Cache DNS svuotata.", en: "DNS cache flushed."),

        // MARK: Allegati Mail
        "mailattachments.explanation": Entry(
            it: "Copie in cache degli allegati aperti o scaricati da Mail. Gli allegati veri restano nei messaggi: rimuovere questa cache non cancella nessuna email.",
            en: "Cached copies of attachments opened or downloaded from Mail. The real attachments stay in your messages: removing this cache doesn't delete any email."
        ),
        "mailattachments.empty": Entry(it: "Nessun allegato Mail in cache", en: "No cached Mail attachments"),

        // MARK: Esplora Disco
        "diskexplorer.up": Entry(it: "Su", en: "Up"),
        "diskexplorer.view_list": Entry(it: "Elenco", en: "List"),
        "diskexplorer.view_graphic": Entry(it: "Grafica", en: "Graphic"),
        "diskexplorer.total_label": Entry(it: "Totale", en: "Total"),
        "diskexplorer.shortcut_home": Entry(it: "Home", en: "Home"),
        "diskexplorer.shortcut_applications": Entry(it: "Applicazioni", en: "Applications"),
        "diskexplorer.shortcut_documents": Entry(it: "Documenti", en: "Documents"),
        "diskexplorer.shortcut_downloads": Entry(it: "Download", en: "Downloads"),
        "diskexplorer.shortcut_desktop": Entry(it: "Scrivania", en: "Desktop"),
        "diskexplorer.loading": Entry(it: "Analisi della cartella…", en: "Analyzing folder…"),
        "diskexplorer.empty": Entry(it: "Cartella vuota", en: "Empty folder"),
        "diskexplorer.excluded_tooltip": Entry(it: "Cartella esclusa: non selezionabile", en: "Excluded folder: not selectable"),

        // MARK: Dati di sistema
        "systemdata.explanation": Entry(
            it: "Voci che macOS raggruppa sotto \"Dati di Sistema\" in Informazioni su questo Mac: snapshot locali, indici e cache che non sono file dell'utente.",
            en: "Items macOS groups under \"System Data\" in About This Mac: local snapshots, indexes, and caches that aren't user files."
        ),
        "systemdata.scan_button": Entry(it: "Analizza", en: "Analyze"),
        "systemdata.scanning": Entry(it: "Analisi in corso…", en: "Analyzing…"),
        "systemdata.snapshots_header": Entry(it: "Snapshot locali APFS", en: "Local APFS Snapshots"),
        "systemdata.snapshots_explanation": Entry(
            it: "Backup incrementali locali creati automaticamente da Time Machine, anche senza un disco esterno collegato. macOS li elimina da solo quando serve spazio, ma puoi rimuoverli subito per liberarlo immediatamente.",
            en: "Incremental local backups created automatically by Time Machine, even without an external disk connected. macOS deletes them on its own when space is needed, but you can remove them now to free space immediately."
        ),
        "systemdata.snapshots_empty": Entry(it: "Nessuno snapshot locale presente", en: "No local snapshots present"),
        "systemdata.delete_snapshots": Entry(it: "Elimina snapshot selezionati", en: "Delete selected snapshots"),
        "systemdata.confirm_delete_snapshots": Entry(it: "Eliminare gli snapshot selezionati?", en: "Delete the selected snapshots?"),
        "systemdata.delete_snapshots_failed": Entry(it: "Non è stato possibile eliminare alcuni snapshot.", en: "Some snapshots couldn't be deleted."),
        "systemdata.caches_header": Entry(it: "Cache di sistema", en: "System Caches"),
        "systemdata.quicklook_cache": Entry(it: "Cache anteprime QuickLook", en: "QuickLook Thumbnail Cache"),
        "systemdata.coresimulator_cache": Entry(it: "Cache CoreSimulator (Xcode)", en: "CoreSimulator Cache (Xcode)"),
        "systemdata.cache_not_present": Entry(it: "Non presente", en: "Not present"),
        "systemdata.spotlight_header": Entry(it: "Indice di Spotlight", en: "Spotlight Index"),
        "systemdata.spotlight_explanation": Entry(
            it: "L'indice di ricerca di Spotlight non si elimina come un file: si ricostruisce. La ricostruzione richiede privilegi di amministratore e per un po' la ricerca sarà incompleta mentre l'indice si rigenera.",
            en: "The Spotlight search index isn't deleted like a file: it's rebuilt. Rebuilding requires administrator privileges, and search will be incomplete for a while as the index regenerates."
        ),
        "systemdata.spotlight_rebuild": Entry(it: "Ricostruisci indice", en: "Rebuild Index"),
        "systemdata.spotlight_unavailable": Entry(it: "Dimensione non disponibile", en: "Size unavailable"),
        "systemdata.spotlight_rebuild_started": Entry(it: "Ricostruzione dell'indice avviata", en: "Index rebuild started"),

        // MARK: Salute SSD
        "diskhealth.explanation": Entry(
            it: "Stato dell'unità interna: alcuni dati (temperatura, TBW, ore di accensione) richiedono smartctl (smartmontools) e potrebbero non essere disponibili sull'SSD interno dei Mac Apple Silicon, che usa un'interconnessione proprietaria non standard.",
            en: "Internal drive status: some data (temperature, TBW, power-on hours) requires smartctl (smartmontools) and may be unavailable on Apple Silicon Macs' internal SSD, which uses a non-standard proprietary interconnect."
        ),
        "diskhealth.refresh": Entry(it: "Aggiorna", en: "Refresh"),
        "diskhealth.checking": Entry(it: "Lettura dello stato del disco…", en: "Reading disk status…"),
        "diskhealth.unavailable": Entry(it: "Informazioni sul disco non disponibili", en: "Disk information unavailable"),
        "diskhealth.status_good": Entry(it: "Ottima", en: "Good"),
        "diskhealth.status_warning": Entry(it: "Attenzione", en: "Warning"),
        "diskhealth.status_critical": Entry(it: "Critica", en: "Critical"),
        "diskhealth.smart_verified": Entry(it: "SMART verificato", en: "SMART verified"),
        "diskhealth.smart_failing": Entry(it: "SMART in errore", en: "SMART failing"),
        "diskhealth.smart_not_supported": Entry(it: "SMART non supportato", en: "SMART not supported"),
        "diskhealth.smart_unknown": Entry(it: "Stato SMART sconosciuto", en: "Unknown SMART status"),
        "diskhealth.model": Entry(it: "Modello", en: "Model"),
        "diskhealth.temperature": Entry(it: "Temperatura", en: "Temperature"),
        "diskhealth.tbw": Entry(it: "Totale scritto (TBW)", en: "Total Written (TBW)"),
        "diskhealth.power_on_hours": Entry(it: "Ore di accensione", en: "Power-On Hours"),
        "diskhealth.available_space": Entry(it: "Spazio disponibile", en: "Available Space"),
        "diskhealth.wear": Entry(it: "Usura stimata", en: "Estimated Wear"),
        "diskhealth.trim": Entry(it: "TRIM", en: "TRIM"),
        "diskhealth.trim_enabled": Entry(it: "Attivo", en: "Enabled"),
        "diskhealth.trim_disabled": Entry(it: "Non attivo", en: "Disabled"),
        "diskhealth.not_available_metric": Entry(it: "Non disponibile", en: "Not available"),
        "diskhealth.extra_data_hint": Entry(
            it: "Installa smartmontools (`brew install smartmontools`) per provare a leggere temperatura, TBW e ore di accensione — non garantito sull'SSD interno.",
            en: "Install smartmontools (`brew install smartmontools`) to try reading temperature, TBW, and power-on hours — not guaranteed on the internal SSD."
        ),

        // MARK: Memoria
        "memory.explanation": Entry(
            it: "Panoramica della memoria RAM. \"Libera memoria\" chiede al sistema di svuotare la cache su disco riutilizzabile: l'effetto varia in base a cosa è davvero inattivo in quel momento.",
            en: "RAM overview. \"Free Memory\" asks the system to empty reusable disk cache: the effect depends on what's actually inactive at that moment."
        ),
        "memory.refresh": Entry(it: "Aggiorna", en: "Refresh"),
        "memory.loading": Entry(it: "Lettura della memoria…", en: "Reading memory…"),
        "memory.unavailable": Entry(it: "Informazioni sulla memoria non disponibili", en: "Memory information unavailable"),
        "memory.used": Entry(it: "Usata", en: "Used"),
        "memory.wired": Entry(it: "Wired (sistema)", en: "Wired (system)"),
        "memory.active": Entry(it: "Attiva", en: "Active"),
        "memory.inactive": Entry(it: "Inattiva (riutilizzabile)", en: "Inactive (reusable)"),
        "memory.compressed": Entry(it: "Compressa", en: "Compressed"),
        "memory.free": Entry(it: "Libera", en: "Free"),
        "memory.purge_button": Entry(it: "Libera memoria inattiva", en: "Free Inactive Memory"),
        "memory.purge_success": Entry(it: "Memoria liberata", en: "Memory freed"),

        // MARK: Browser
        "browser.explanation": Entry(
            it: "Cache dei browser installati (non cronologia, cookie, password o preferiti: solo le cartelle che il browser stesso può ricreare).",
            en: "Cache of the installed browsers (not history, cookies, passwords, or bookmarks: only the folders the browser itself can recreate)."
        ),
        "browser.empty": Entry(it: "Nessun browser con cache trovato", en: "No browser cache found"),

        "browser.privacy.toggle": Entry(
            it: "Privacy: mostra cronologia e cookie",
            en: "Privacy: show history and cookies"
        ),
        "browser.privacy.explanation": Entry(
            it: "Disattivata di default. Password, preferiti e schede non vengono mai toccati. La cronologia di Firefox non è inclusa perché sta nello stesso file dei segnalibri: cancellala da Firefox.",
            en: "Off by default. Passwords, bookmarks and tabs are never touched. Firefox history isn't included because it shares a file with bookmarks: clear it from Firefox."
        ),
        "browser.privacy.history": Entry(
            it: "Cronologia",
            en: "History"
        ),
        "browser.privacy.cookies": Entry(
            it: "Cookie",
            en: "Cookies"
        ),
        "browser.privacy.running": Entry(
            it: "Aperto: chiudilo per continuare",
            en: "Open: quit it to continue"
        ),
        "browser.privacy.empty": Entry(
            it: "Nessuna cronologia o cookie trovati",
            en: "No history or cookies found"
        ),
        "browser.privacy.confirm_message": Entry(
            it: "Senza cookie dovrai accedere di nuovo ai siti. I dati restano nel Cestino finché non lo svuoti. Se la sincronizzazione è attiva (iCloud, Google…), la cronologia può tornare dal cloud: in quel caso cancellala dal browser.",
            en: "Without cookies you'll have to sign in to websites again. The data stays in the Trash until you empty it. If sync is on (iCloud, Google…), history may come back from the cloud: in that case clear it from the browser."
        ),

        // MARK: Spazio nascosto
        "storage.explanation": Entry(
            it: "Dati voluminosi che le altre sezioni non toccano. Niente è preselezionato: scegli tu cosa rimuovere.",
            en: "Large data the other sections don't touch. Nothing is preselected: you choose what to remove."
        ),
        "storage.personal_toggle": Entry(
            it: "Analizza anche i dati personali",
            en: "Also scan personal data"
        ),
        "storage.personal_hint": Entry(
            it: "Backup di iPhone e iPad, Mail e Messaggi. Disattivato di default.",
            en: "iPhone and iPad backups, Mail and Messages. Off by default."
        ),
        "storage.empty": Entry(
            it: "Nessun dato voluminoso trovato",
            en: "No large data found"
        ),
        "storage.remove_selected": Entry(
            it: "Rimuovi selezionati",
            en: "Remove Selected"
        ),
        "storage.remove_button": Entry(
            it: "Rimuovi",
            en: "Remove"
        ),
        "storage.report_only": Entry(
            it: "Solo segnalazione: DiskWand non modifica questi file",
            en: "Report only: DiskWand doesn't change these files"
        ),
        "storage.confirm_backup": Entry(
            it: "Un backup rimosso non serve più a ripristinare il dispositivo: verifica di averne un altro, per esempio su iCloud.",
            en: "A removed backup can no longer restore the device: make sure you have another one, for example on iCloud."
        ),
        "storage.confirm_trash": Entry(
            it: "Gli altri elementi vengono spostati nel Cestino: lo spazio si libera quando lo svuoti.",
            en: "Other items are moved to the Trash: space is freed when you empty it."
        ),
        "storage.simulator_failed": Entry(
            it: "Il simulatore non è stato eliminato: chiudi Xcode e Simulator e riprova.",
            en: "The simulator wasn't deleted: quit Xcode and Simulator and try again."
        ),
        "storage.messages_title": Entry(
            it: "Allegati di Messaggi",
            en: "Messages attachments"
        ),
        "storage.group.iosBackups": Entry(
            it: "Backup di iPhone e iPad",
            en: "iPhone and iPad Backups"
        ),
        "storage.group.deviceSupport": Entry(
            it: "Supporto dispositivi di Xcode",
            en: "Xcode Device Support"
        ),
        "storage.group.simulators": Entry(
            it: "Simulatori di Xcode",
            en: "Xcode Simulators"
        ),
        "storage.group.developerCaches": Entry(
            it: "Cache dei gestori di pacchetti",
            en: "Package Manager Caches"
        ),
        "storage.group.containers": Entry(
            it: "Docker e macchine virtuali",
            en: "Docker and Virtual Machines"
        ),
        "storage.group.messaging": Entry(
            it: "Mail e Messaggi",
            en: "Mail and Messages"
        ),
        "storage.note.iosBackups": Entry(
            it: "Possono essere l'unica copia dei dati del dispositivo.",
            en: "They may be the only copy of the device's data."
        ),
        "storage.note.deviceSupport": Entry(
            it: "Xcode li ricrea quando colleghi un dispositivo con quella versione di sistema.",
            en: "Xcode recreates them when you connect a device running that system version."
        ),
        "storage.note.simulators": Entry(
            it: "App e dati nei simulatori vengono eliminati definitivamente. ⚠︎ indica un runtime non più installato.",
            en: "Apps and data in simulators are permanently deleted. ⚠︎ marks a runtime that is no longer installed."
        ),
        "storage.note.developerCaches": Entry(
            it: "I pacchetti vengono riscaricati quando servono. Il repository Maven può contenere anche artefatti installati solo in locale.",
            en: "Packages are downloaded again when needed. The Maven repository may also hold artifacts installed only locally."
        ),
        "storage.note.containers": Entry(
            it: "Solo segnalazione: contengono immagini, container e volumi. Per Docker usa \"docker system prune\" dal Terminale.",
            en: "Report only: they hold images, containers and volumes. For Docker, use \"docker system prune\" in Terminal."
        ),
        "storage.note.messaging": Entry(
            it: "Solo segnalazione: elimina messaggi e allegati dalle rispettive app, per non danneggiare gli archivi.",
            en: "Report only: delete messages and attachments from their own apps, so the archives aren't damaged."
        ),

        // MARK: File di grandi dimensioni
        "largefiles.threshold_header": Entry(it: "Dimensione minima", en: "Minimum size"),
        "largefiles.search_button": Entry(it: "Cerca file grandi", en: "Find large files"),
        "largefiles.no_results": Entry(it: "Nessun file trovato sopra la soglia scelta", en: "No files found above the chosen threshold"),

        // MARK: Elementi di avvio
        "loginitems.refresh_button": Entry(it: "Aggiorna elenco", en: "Refresh list"),
        "loginitems.explanation": Entry(
            it: "Elenca gli agenti di avvio (LaunchAgents) registrati per l'utente e per il sistema: coprono la maggior parte degli helper in background installati dalle app. I classici \"Elementi di Login\" di Impostazioni di Sistema non sono elencabili da un'app di terze parti perché usano un formato interno non documentato da Apple.",
            en: "Lists login agents (LaunchAgents) registered for the user and for the system: they cover most of the background helpers apps install. The classic \"Login Items\" in System Settings can't be listed by a third-party app because they use an internal format Apple doesn't document."
        ),
        "loginitems.empty": Entry(it: "Nessun agente di avvio trovato", en: "No login agents found"),
        "loginitems.system_badge": Entry(it: "Sistema", en: "System"),
        "loginitems.disable_button": Entry(it: "Disattiva", en: "Disable"),

        // MARK: Impostazioni
        "settings.language_header": Entry(it: "Lingua", en: "Language"),
        "settings.appearance_header": Entry(it: "Aspetto", en: "Appearance"),
        "settings.appearance_system": Entry(it: "Sistema", en: "System"),
        "settings.appearance_light": Entry(it: "Chiaro", en: "Light"),
        "settings.appearance_dark": Entry(it: "Scuro", en: "Dark"),
        "settings.accent_header": Entry(it: "Colore accento", en: "Accent Color"),
        "settings.exclusions_header": Entry(it: "Cartelle escluse", en: "Excluded Folders"),
        "settings.exclusions_explanation": Entry(
            it: "Le cartelle qui sotto non vengono mai proposte dalla scansione cache, duplicati o file di grandi dimensioni.",
            en: "The folders below are never suggested by the cache, duplicate, or large-file scans."
        ),
        "settings.exclusions_empty": Entry(it: "Nessuna cartella esclusa", en: "No excluded folders"),
        "settings.permissions_header": Entry(it: "Permessi", en: "Permissions"),
        "settings.menubar_header": Entry(it: "Barra dei menù", en: "Menu Bar"),
        "settings.hide_dock_icon": Entry(it: "Nascondi icona dal Dock a finestra chiusa", en: "Hide Dock icon when the window is closed"),
        "settings.hide_dock_icon_hint": Entry(
            it: "L'app resta attiva e accessibile dalla sua icona nella barra dei menù, da cui puoi riaprire la finestra. Finché la finestra è aperta l'icona nel Dock resta visibile: senza, macOS non mostra i menù dell'app.",
            en: "The app stays running and accessible from its menu bar icon, where you can reopen the window. While the window is open the Dock icon stays visible: without it, macOS does not show the app's menus."
        ),

        "settings.notices_header": Entry(it: "Avvisi", en: "Alerts"),
        "settings.low_space_alert": Entry(it: "Avvisa quando lo spazio libero è poco", en: "Alert when free space is low"),
        "settings.low_space_threshold": Entry(it: "Soglia di spazio libero", en: "Free space threshold"),
        "settings.low_space_hint": Entry(
            it: "Controllo ogni 10 minuti, finché DiskWand è aperta anche solo nella barra dei menù. Al primo avviso macOS chiede il permesso per le notifiche.",
            en: "Checked every 10 minutes while DiskWand is open, even just in the menu bar. On the first alert, macOS asks for permission to send notifications."
        ),
        "settings.app_updates_header": Entry(it: "Aggiornamenti di DiskWand", en: "DiskWand updates"),
        "settings.install_app_updates": Entry(it: "Scarica e installa da sola le nuove versioni", en: "Download and install new versions automatically"),
        "settings.check_app_updates": Entry(it: "Controlla ogni giorno le nuove versioni di DiskWand", en: "Check daily for new DiskWand versions"),
        "settings.check_app_updates_hint": Entry(
            it: "Legge le Release da GitHub, senza inviare dati sul Mac, e accetta solo versioni con la firma di DiskWand. L'installazione automatica avviene quando chiudi l'app.",
            en: "Reads Releases from GitHub, without sending data about your Mac, and only accepts versions carrying DiskWand's signature. Automatic installation happens when you quit the app."
        ),

        // MARK: Colori accento
        "theme.accent.m4nifest0": Entry(it: "m4nifest0", en: "m4nifest0"),
        "theme.accent.blue": Entry(it: "Blu", en: "Blue"),
        "theme.accent.orange": Entry(it: "Arancione", en: "Orange"),
        "theme.accent.purple": Entry(it: "Viola", en: "Purple"),
        "theme.accent.green": Entry(it: "Verde", en: "Green"),
        "theme.accent.pink": Entry(it: "Rosa", en: "Pink"),
        "theme.accent.red": Entry(it: "Rosso", en: "Red"),
        "theme.accent.teal": Entry(it: "Turchese", en: "Teal"),
        "theme.accent.graphite": Entry(it: "Grafite", en: "Graphite"),

        // MARK: Servizi (messaggi tecnici)
        "svc.mas_excluded": Entry(it: "App del Mac App Store: esclusa per sicurezza.", en: "Mac App Store app: excluded for safety."),
        "svc.resign_failed": Entry(it: "Ri-firma fallita.", en: "Re-signing failed."),
        "svc.thin_failed_resign": Entry(
            it: "Binari alleggeriti ma la ri-firma è fallita: l'app potrebbe non avviarsi più.",
            en: "Binaries were thinned but re-signing failed: the app may no longer launch."
        ),
        "svc.elevation_prepare_failed": Entry(
            it: "Impossibile preparare l'operazione con privilegi di amministratore.",
            en: "Couldn't prepare the operation with administrator privileges."
        ),
        "svc.elevation_cancelled": Entry(
            it: "Operazione annullata: richiede la password di amministratore.",
            en: "Operation cancelled: it requires the administrator password."
        ),
        "svc.app_management_required": Entry(
            it: "A DiskWand manca il permesso \"Gestione app\": anche con privilegi di amministratore, macOS blocca la modifica dei file di altre app finché non lo concedi esplicitamente.",
            en: "DiskWand is missing the \"App Management\" permission: even with administrator privileges, macOS blocks changes to other apps' files until you explicitly grant it."
        ),
        "svc.elevation_failed": Entry(it: "Operazione con privilegi di amministratore non riuscita.", en: "Operation with administrator privileges failed.")
    ]
}

# Changelog

Tutte le modifiche rilevanti a questo progetto sono documentate qui. Il formato
segue [Keep a Changelog](https://keepachangelog.com/it/1.0.0/).

## [Non rilasciato]

## [1.10.0] - 2026-12-31

### Aggiunte
- **Icona dell'app** — le sezioni che liberano spazio, Ripristina e l'anteprima di Simula mostrano l'icona dell'app a cui appartiene ogni voce. Se l'app non è riconoscibile con certezza, resta l'icona del file o della cartella.
- **Nome dell'app** — in Pulizia Automatica e in Cache il nome dell'app sostituisce sigle come "com.azienda.app"; il percorso completo resta sotto.

### Modificate
- **Grafica Liquid Glass** — su macOS 26 e successivi barra laterale, barra degli strumenti e pulsanti usano il vetro di macOS. Colori e accenti restano quelli di m4nifest0 Design; titoli e numeri usano il font di sistema, i percorsi JetBrains Mono. Su macOS 14 e 15 l'app usa i materiali di quelle versioni.
- **Barra laterale** — sezioni divise in gruppi, con i nomi per intero.
- **Panoramica** — spazio libero in primo piano con accesso diretto a Pulizia Automatica, informazioni di sistema allineate e accesso rapido alle sei sezioni più usate.
- **Barra delle azioni** — nelle sezioni di pulizia, selezione, Simula e Pulisci sono in una barra flottante sotto l'elenco. Il pulsante per ripetere l'analisi è nella barra degli strumenti.

## [1.9.1] - 2026-12-31

### Corrette
- **Chiusura improvvisa della 1.9.0** — l'app si chiudeva da sola aprendo le sezioni con le caselle di selezione, appena comparivano dei risultati. Prima di ogni Release un nuovo controllo cerca questo errore in tutte le schermate e disegna i componenti comuni con dati finti.

## [1.9.0] - 2026-12-31

### Aggiunte
- **DiskWand si aggiorna da sola** — "Aggiorna e riavvia", in Panoramica, Aggiornamenti e barra dei menù, scarica la nuova versione, ne verifica la firma, sostituisce l'app e la riapre. Dalle Impostazioni si può attivare l'installazione automatica alla chiusura dell'app. Dalla 1.8.0 a questa versione si passa ancora a mano.
- **Permessi nelle Impostazioni** — mostra se Accesso completo al disco è attivo, a cosa servono i permessi e quando vengono chiesti. Un promemoria in Panoramica, che si può chiudere, spiega i passaggi giusti per la versione di macOS in uso, compresa la 27.3 che li ha cambiati.
- **Permesso perso dopo un aggiornamento** — DiskWand se ne accorge e spiega come concederlo di nuovo.

### Modificate
- **Nuova grafica** — colori, bordi, titoli e percorsi seguono m4nifest0 Design, in chiaro e in scuro. Titoli, percorsi e dimensioni usano JetBrains Mono, incluso nell'app.
- **Accento m4nifest0** — nuovo colore predefinito per chi non ne ha mai scelto uno; gli altri restano nelle Impostazioni.
- **Contrasto** — se in macOS è attivo Aumenta contrasto, testi secondari e bordi diventano più marcati. In Salute SSD lo stato ha un'icona diversa per ogni livello, non solo un colore.
- **Firma stabile** — le Release sono firmate sempre con lo stesso certificato, così macOS riconosce DiskWand e conserva Accesso completo al disco tra una versione e l'altra. Passando a questa versione va concesso di nuovo un'ultima volta: togli DiskWand dall'elenco con − e aggiungila di nuovo.
- **Meno richieste di password** — in Pulizia Automatica la cache DNS non è più selezionata in partenza, il disinstallatore chiede la password una volta sola anche quando elimina le ricevute, e se il blocco dipende da Gestione app la password, inutile, non viene più chiesta.
- **Motivo delle richieste** — la finestra della password e quelle per Scrivania, Documenti, Download e dischi esterni dicono perché DiskWand chiede l'accesso.

### Corrette
- **Avviso sulle cartelle non accessibili** — con Accesso completo al disco già attivo, l'app chiedeva comunque di concederlo.

## [1.8.0] - 2026-12-30

### Modificate
- **L'app ora si chiama DiskWand** — prima si chiamava PuliziaMac. Impostazioni, statistiche ed elenco di Ripristina restano. Per aggiornare: esci da PuliziaMac, anche dalla barra dei menù, sposta `PuliziaMac.app` nel Cestino e metti `DiskWand.app` in Applicazioni. Controlla poi che DiskWand sia abilitata in Accesso completo al disco.
- **Inglese come lingua predefinita** — vale per chi non ha mai scelto una lingua; chi l'ha scelta mantiene la propria. L'italiano resta disponibile nelle Impostazioni.
- **Il repository ora si chiama DiskWand** — i vecchi indirizzi portano a quello nuovo, anche per il controllo aggiornamenti della versione 1.7.0.
- **Nascondi icona dal Dock** — ora vale a finestra chiusa: finché la finestra è aperta l'icona resta nel Dock, perché senza macOS non mostra i menù dell'app.

### Corrette
- **Barra dei menù di un'altra app** — con l'icona nel Dock nascosta, in alto restavano nome e menù dell'app precedente, e cliccandoli si tornava a quell'app.

## [1.7.0] - 2026-12-30

### Aggiunte
- **Interrompi** — le scansioni di File Duplicati ed Esplora Disco si possono interrompere, e si fermano da sole quando si cambia cartella o sezione.
- **Nuove versioni di PuliziaMac** — Aggiornamenti confronta la versione in uso con l'ultima Release su GitHub, e la segnala anche in Panoramica e nella barra dei menù. Il controllo giornaliero si disattiva dalle Impostazioni; download e installazione restano manuali.
- **Selezione automatica dei duplicati** — propone le copie da eliminare tenendo la più vecchia o la più recente, e ne lascia sempre almeno una per gruppo. Non elimina nulla da sola. Se selezioni a mano tutte le copie di un file, la conferma lo segnala.
- **Avviso di spazio in esaurimento** — notifica quando lo spazio libero scende sotto una soglia (20 GB, modificabile o disattivabile dalle Impostazioni).
- **Ripristina** — nuova sezione che riporta nella posizione originale ciò che PuliziaMac ha spostato nel Cestino, finché non viene svuotato. Non sovrascrive mai: se la posizione è occupata si può ripristinare con un altro nome. Vale per gli elementi puliti da questa versione in poi.
- **Simula** — nelle sezioni di pulizia mostra cosa verrebbe spostato nel Cestino o eliminato definitivamente, senza toccare nulla, ed esporta l'elenco in CSV o JSON.
- **Spazio Nascosto** — nuova sezione con backup di iPhone e iPad, supporto dispositivi e simulatori di Xcode, cache dei gestori di pacchetti (Gradle, Maven, Cargo, pnpm…). Docker, Mail e Messaggi sono solo segnalati. Niente è preselezionato, e i dati personali si analizzano solo se li attivi.
- **Privacy del browser** — nella sezione Browser, cronologia e cookie di Safari, Chrome, Brave ed Edge e cookie di Firefox. Disattivata di default e disponibile solo a browser chiuso.
- **Disinstallatore completo** — trova anche contenitori di gruppo, script, cookie, preferenze ByHost, servizi di avvio, strumenti con privilegi, file in `/Library` e quelli installati dallo stesso pacchetto `.pkg`. Sono preselezionati solo i residui certi: gli altri hanno una nota che spiega perché controllarli.

### Modificate
- **File Duplicati più veloce** — i file della stessa dimensione vengono confrontati prima sui primi 64 KB e letti per intero solo se questi coincidono.
- **Scansioni più leggere** — duplicati, Esplora Disco, app, cache e allegati Mail analizzano pochi elementi alla volta e con priorità più bassa, per non rallentare l'interfaccia.
- **Licenza** — la licenza proprietaria ora dice con precisione cosa è permesso: consultare il codice e usare le release ufficiali per scopi personali e non commerciali. Uso commerciale, modifica, riuso e ridistribuzione richiedono un'autorizzazione scritta.
- **README in inglese** — il README è ora in inglese ed elenca le azioni che non si possono annullare dal Cestino. La nuova `SECURITY.md` spiega come segnalare una vulnerabilità in privato.

### Corrette
- **Hardlink e cloni APFS nei duplicati** — più hardlink allo stesso file risultavano copie da eliminare, gonfiando lo spazio recuperabile. Ora contano come un file solo; i cloni APFS restano in elenco, segnalati, ma non sono più contati come spazio recuperabile.
- **File duplicato di sé stesso** — scegliendo una cartella e una sua sottocartella, ogni file in comune risultava duplicato. Anche i file con errori di lettura potevano risultare uguali tra loro: ora vengono ignorati.
- **Blocchi con i comandi esterni** — un comando con molto output (es. un aggiornamento Homebrew) poteva restare bloccato per sempre. I comandi di sola lettura ora hanno anche un tempo massimo.
- **Esplora Disco** — cambiando cartella durante un'analisi, potevano comparire le voci della cartella precedente.
- **Dimensioni dei pacchetti** — il calcolo delle dimensioni delle cartelle ignorava il contenuto dei pacchetti (`.app`, `.xcarchive`, `.photoslibrary`…), che risultavano di 0 byte: cache, Cestino, Archivi Xcode e file residui apparivano più piccoli del reale.
- **Svuota Cestino** — selezionando la voce "Cestino" in Pulizia Automatica o Cache e File Temporanei, `~/.Trash` veniva "spostato nel Cestino" (senza svuotarlo) ma contato comunque come spazio liberato. Ora il Cestino viene davvero svuotato (eliminazione permanente, con avviso nella conferma) e lo spazio liberato conta solo i byte effettivamente eliminati.
- **Cache eliminate insieme al Cestino** — selezionando il Cestino insieme ad altre voci, queste venivano prima spostate nel Cestino e poi eliminate definitivamente con il resto. Ora il Cestino viene svuotato per primo e le altre voci restano recuperabili.
- **Spazio liberato contato due volte** — ciò che PuliziaMac sposta nel Cestino è contato una sola volta, non di nuovo quando il Cestino viene svuotato dall'app.
- **Errori e permessi del Cestino** — in Pulizia Automatica e Cache e File Temporanei gli elementi non eliminati e l'esito della cache DNS sparivano subito, azzerati dalla nuova scansione. Se manca Accesso completo al disco, ora il Cestino viene segnalato come non leggibile invece di non comparire.
- **Omonimi nel Cestino** — disinstallando un'app o disattivando un elemento di avvio con privilegi di amministratore, un elemento con lo stesso nome già nel Cestino veniva eliminato definitivamente. Ora vengono tenuti entrambi.
- **Residui di app con identificatore non valido** — un'app con identificatore vuoto o contenente un percorso poteva far proporre come residuo un'intera cartella, per esempio tutta `~/Library/Caches`.
- **Versione dell'app** — il bundle riportava sempre la versione 1.0: ora `Scripts/build_app.sh` usa quella dell'ultima release nel CHANGELOG.

## [1.6.0] - 2026-10-15

### Aggiunte
- **Memoria** — nuova sezione: panoramica della RAM (wired/attiva/compressa/inattiva/libera) e azione "Libera memoria inattiva" (`purge`, con privilegi di amministratore).
- **Browser** — nuova sezione: cache di Safari, Chrome, Brave, Firefox ed Edge (solo le cartelle ricreabili dal browser stesso, mai cronologia/cookie/password/preferiti).

## [1.5.0] - 2026-09-09

### Aggiunte
- **Dati di Sistema** — nuova sezione: snapshot locali APFS (Time Machine) con eliminazione immediata, cache anteprime QuickLook e CoreSimulator, ricostruzione dell'indice di Spotlight.
- **Salute SSD** — nuova sezione: stato dell'unità interna con semaforo verde/giallo/rosso basato su SMART, modello, TRIM e spazio disponibile; temperatura, TBW e ore di accensione se `smartctl` (smartmontools) è installato.

## [1.4.0] - 2026-09-02

### Aggiunte
- **Informazioni di sistema** (Panoramica) — nuova sezione con processore (modello e core Performance/Efficienza), memoria, capacità di archiviazione, batteria e rete.

### Corrette
- "Apri PuliziaMac" dalla barra dei menù apriva una seconda finestra invece di riportare in primo piano quella già aperta, quando l'icona Dock era nascosta.
- Il pannello della barra dei menù non mostrava alcuna evidenziazione al passaggio del mouse sulle voci.

## [1.3.0] - 2026-09-02

### Aggiunte
- **Anteprima Quick Look** — pulsante di anteprima (occhio) accanto ai file in Allegati Mail, File di Grandi Dimensioni, File Duplicati ed Esplora Disco: apre il pannello Quick Look nativo di macOS per vedere il contenuto del file prima di deciderne l'eliminazione.

## [1.2.0] - 2026-09-02

### Aggiunte
- **Ricerca nella sidebar** — trova rapidamente una sezione digitando il nome o un sinonimo (es. "duplicati", "copie").
- **Esporta report PDF** (Panoramica) — anteprima del PDF prima del salvataggio, con logo, spazio disco, totale liberato e info di sistema (modello Mac, versione macOS); notifica in-app al termine dell'esportazione.
- **Ricerca in App Intel su ARM** — filtra l'elenco delle app per nome.

### Modificate
- **Esplora Disco** — la vista Grafica ora mostra un anello proporzionale con estremità arrotondate e legenda interattiva (selezione/navigazione), al posto del treemap a rettangoli.

## [1.1.0] - 2026-09-02

### Aggiunte
- **Esplora Disco** — navigazione del disco cartella per cartella, vista Elenco o Grafica (treemap: rettangoli con area proporzionale alla dimensione).
- **Allegati Mail** — sezione dedicata (prima categoria dentro Cache) per la cache degli allegati Mail.app.
- **Barra dei menù** — spazio libero/liberato a colpo d'occhio, accesso rapido alla finestra principale o a Pulizia Automatica.
- **Nascondi icona dal Dock** (Impostazioni) — l'app resta accessibile dalla barra dei menù.
- **Scorciatoie da tastiera** — ⌘1–⌘9 per le sezioni, ⌘, per Impostazioni.

## [1.0.3] - 2026-08-31

### Aggiunte
- **Panoramica** — spazio su disco (usato/libero), spazio totale liberato da PuliziaMac nel tempo, accesso rapido a tutte le sezioni.
- **Pulizia Automatica** — la stessa scansione sicura della Cache (più il flush della cache DNS di sistema), con tutto già selezionato tranne il Cestino: basta controllare e confermare una volta.
- **File di Grandi Dimensioni** — trova i file più pesanti in cartelle a scelta, con soglia minima selezionabile (100MB–5GB).
- **Elementi di Avvio** — elenca e disattiva gli agenti di avvio (LaunchAgents utente e sistema).
- **Cartelle escluse** (in Impostazioni) — cartelle che cache/duplicati/file grandi non toccano mai.

### Corrette
- Il Disinstallatore falliva silenziosamente sulle app di proprietà di root (comuni tra quelle scaricate dal Mac App Store), senza errore visibile e senza un modo per completare l'operazione. Ora, se lo spostamento normale fallisce per permessi, ritenta con privilegi di amministratore — e il messaggio d'errore resta visibile invece di sparire subito.
- Diverse sezioni (Aggiornamenti, Cache, Duplicati, File Grandi, App Intel, Elementi di Avvio) centravano l'intero contenuto — inclusa la barra dei pulsanti in alto — invece di ancorare i pulsanti in alto e centrare solo il contenuto sottostante.
- La larghezza della sidebar è ora vincolata esplicitamente, così una sezione con un layout interno largo (es. il Disinstallatore) non può più schiacciarla sotto una larghezza leggibile.
- Il controllo aggiornamenti mostra una percentuale reale di avanzamento (controlli completati/totali), non un'animazione indeterminata.

## [1.0.2] - 2026-08-31

### Corrette
- L'aspetto (Sistema/Chiaro/Scuro) restava bloccato sull'ultimo valore forzato quando si tornava su "Sistema", per un conflitto tra `.preferredColorScheme()` (SwiftUI) e `NSApp.appearance` (AppKit) che gestivano entrambi lo stesso stato.

## [1.0.1] - 2026-08-31

### Corrette
- Cambiare l'aspetto (Sistema/Chiaro/Scuro) dalle Impostazioni non applicava davvero il tema: ora viene impostato a livello di sistema (`NSApp.appearance`).
- Il colore d'accento scelto non si rifletteva nella selezione della sidebar, che restava sempre blu (colore di sistema).

## [1.0.0] - 2026-08-31

### Aggiunte
- Prima release: app nativa macOS (SwiftUI, Apple Silicon) per liberare spazio e mantenere pulito il Mac.
- **Cache e file temporanei** — cache per-app, log, Cestino, DerivedData/Archives Xcode, cache npm/pip, installer scaricati.
- **App Intel su ARM** — trova le app senza slice `arm64` e permette di rimuovere la parte Intel dalle app universali per risparmiare spazio.
- **File duplicati** — rilevamento tramite hash SHA256 in cartelle a scelta.
- **Disinstallatore** — rimuove un'app e i suoi file residui noti.
- **Aggiornamenti** — controllo/applicazione per pacchetti Homebrew e app Mac App Store (via `mas-cli`).
- **Impostazioni** — lingua (Italiano/English) e tema (Sistema/Chiaro/Scuro + colore d'accento).
- Nessuna cancellazione permanente automatica: ogni pulizia sposta gli elementi nel Cestino.

[1.8.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.8.0
[1.7.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.7.0
[1.6.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.6.0
[1.5.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.5.0
[1.4.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.4.0
[1.3.0]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.3.0
[1.2.0]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.2.0
[1.1.0]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.1.0
[1.0.3]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.0.3
[1.0.2]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.0.2
[1.0.1]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.0.1
[1.0.0]: https://github.com/m4nifest0-tech/PuliziaMac/releases/tag/v1.0.0

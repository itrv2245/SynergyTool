# Synergy Tool Cleaner

**Il tuo PC Windows pulito, veloce e in salute, con un clic.**

Synergy Tool Cleaner è la cassetta degli attrezzi che ogni PC Windows dovrebbe avere. Analizza il computer, libera spazio, ripara e ottimizza il sistema, e ti lascia un report grafico chiaro con lo stato di salute della macchina. Tutto da un'unica finestra, in **italiano o inglese**, scegliendo cosa fare passo passo o lasciando fare tutto a lui.

> *"Synergy Tool" è il marchio; "Cleaner" è questo prodotto.*

---

## ⚠️ Antivirus e falsi positivi (da leggere)

Synergy Tool Cleaner è un programma **gratuito e non firmato** con un certificato a pagamento. Per questo alcuni antivirus — e a volte Windows Defender — possono segnalarlo o **cancellarlo per errore** come sospetto. **Non è un virus.**

Il motivo è tecnico: l'app è compilata con uno strumento (ps2exe) che "impacchetta" lo script, e questo tipo di file assomiglia, agli occhi delle euristiche, ai programmi usati dai malware. Si chiama **falso positivo**.

A riprova:
- 🔎 **Scansione pubblica su VirusTotal** (~70 antivirus): [vedi il risultato](https://www.virustotal.com/gui/file/f275154886dd301bce25d5d9ce43a4f4ff3b06c5ef2d098f9a025f32c2a7b211) — solo pochi motori lo segnalano, tutti di tipo "machine learning / anomalous" (il profilo classico del falso positivo). I principali (Microsoft, Avast, Kaspersky, Bitdefender…) lo danno **pulito**.
- 📖 **Il codice sorgente è pubblico qui su GitHub**, quindi chiunque può verificare cosa fa.

**La soluzione più semplice:** non usare l'exe. Puoi lanciare l'app **direttamente dallo script sorgente** (`avvia.bat` + `Manutenzione_GUI.ps1`) — non è un file "impacchettato", quindi Defender non lo segnala. Vedi **Metodo 2** più sotto. Fa esattamente le stesse cose dell'exe.

**Se invece usi l'exe e Defender lo blocca o lo cancella:**
1. Apri **Sicurezza di Windows → Protezione da virus e minacce → Cronologia protezione** e, se l'hai appena scaricato, **ripristina** il file.
2. Oppure aggiungi un'esclusione: **Protezione da virus e minacce → Gestisci impostazioni → Esclusioni → Aggiungi → Cartella**, e indica la cartella dell'app.
3. Al primo avvio, se compare **SmartScreen** ("Windows ha protetto il PC"), clicca **Ulteriori informazioni → Esegui comunque**.

---

## ⚙️ Va eseguito come amministratore

Synergy Tool Cleaner lavora in profondità su Windows (disco, sistema, servizi, registro), quindi **ha bisogno dei diritti di amministratore**. All'avvio comparirà la richiesta di Windows ("Controllo account utente"): basta premere **Sì**.

---

## Cosa fa

- 🧹 **Pulizia** — file temporanei, cache, Cestino, cache dei browser, Windows Update: recupera spesso diversi GB.
- 🔧 **Riparazione di Windows** — controllo del disco, file di sistema e immagine del sistema, con gli strumenti ufficiali Microsoft (chkdsk, SFC, DISM).
- 🚀 **Ottimizzazione** — TRIM/deframmentazione dischi, servizi e impostazioni per un sistema più reattivo.
- 🩺 **Diagnostica hardware completa** — processore, RAM, dischi (con stato SMART), scheda video, audio, rete, batteria e periferiche.
- 📊 **Report grafico** — con "Indice di salute" del PC, stampabile o salvabile in PDF da lasciare al cliente.
- ⌨️ **Scorciatoie da tastiera** — una guida rapida integrata a Windows 10 e 11.
- 🌍 **Bilingue** — interfaccia in italiano o inglese, a scelta all'avvio.
- ✅ **Conferma ad ogni passo** — in modalità guidata non fa nulla a tua insaputa. Oppure modalità automatica per lasciargli fare tutto.

---

## Come si usa

Ci sono due modi. Il **Metodo 2 (da script)** è consigliato se Windows Defender ti dà problemi con l'exe.

### Metodo 1 — eseguibile (comodo)

1. Scarica il file **SynergyTool.exe** dalla sezione **[Releases](../../releases)**.
2. Fai doppio clic e premi **Sì** alla richiesta di Windows (amministratore). Se Defender lo blocca, vedi la sezione **Antivirus e falsi positivi** qui sopra.
3. Scegli la **lingua**, poi le operazioni (o premi **Consigliate**) e premi **Avvia**.
4. Al termine trovi il report nella cartella **Interventi**, accanto al programma.

### Metodo 2 — da script sorgente (nessun problema antivirus)

1. In alto in questa pagina, clicca il pulsante verde **Code → Download ZIP** (oppure scarica singolarmente i due file `avvia.bat` e `Manutenzione_GUI.ps1`).
2. Estrai lo ZIP e assicurati che **`avvia.bat`** e **`Manutenzione_GUI.ps1`** siano nella **stessa cartella**.
3. Fai **doppio clic su `avvia.bat`** e premi **Sì** alla richiesta di amministratore.
4. Da qui è identico al Metodo 1: scegli lingua, operazioni, **Avvia**.

> Questo metodo non usa file compilati, quindi non fa scattare i falsi positivi degli antivirus.

---

## Requisiti

- Windows 10 o Windows 11
- Diritti di amministratore

---

## Sostieni il progetto

Synergy Tool Cleaner è **gratuito e senza pubblicità**. Se ti è stato utile, puoi offrirmi un caffè:

☕ **[Dona con PayPal](https://paypal.me/RenatoSynergyTool)**

---

## Avvertenze

Il programma include anche operazioni avanzate (segnate come *avanzato*) che modificano impostazioni di sistema. Sono spente di default e ognuna spiega cosa fa. Il programma crea un punto di ripristino e un backup delle impostazioni modificate, ma usalo con buon senso: le operazioni di manutenzione di sistema sono sotto la responsabilità dell'utente.

---

© Synergy Tool — Renato

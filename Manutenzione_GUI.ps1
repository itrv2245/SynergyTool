# ==============================================================================
#  SUITE DIAGNOSI E MANUTENZIONE WINDOWS - INTERFACCIA GRAFICA (WPF)
#  Avvio: doppio clic su avvia.bat (chiede da solo i permessi di amministratore)
# ==============================================================================

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# --- Qualsiasi errore bloccante viene mostrato a video e salvato in Errore_Avvio.txt ---
trap {
    $dettaglio = ($_ | Out-String) + "`n" + $_.ScriptStackTrace
    try { $dettaglio | Out-File -FilePath (Join-Path $PSScriptRoot 'Errore_Avvio.txt') -Encoding UTF8 } catch { }
    Write-Host $dettaglio -ForegroundColor Red
    try { [System.Windows.MessageBox]::Show("Si è verificato un errore:`n`n$($_.Exception.Message)`n`nDettagli salvati in Errore_Avvio.txt", "Synergy Tool Cleaner", 'OK', 'Error') | Out-Null } catch { }
    exit 1
}

# --- Riavvio automatico come Amministratore (e in modalita' STA, richiesta da WPF) ---
$Principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
$IsAdmin = $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$IsSta = ([System.Threading.Thread]::CurrentThread.ApartmentState -eq 'STA')
if (-not $IsAdmin -or -not $IsSta) {
    try {
        Start-Process -FilePath powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
    }
    catch {
        [System.Windows.MessageBox]::Show("Per eseguire la manutenzione servono i privilegi di amministratore.", "Synergy Tool Cleaner", 'OK', 'Error') | Out-Null
    }
    exit
}

# Cartella dello script/eseguibile: $PSScriptRoot è vuoto nel .exe creato con ps2exe,
# quindi in quel caso si ricava dal percorso del processo in esecuzione.
$RootDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($RootDir)) {
    try { $RootDir = [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) } catch { }
}
if ([string]::IsNullOrWhiteSpace($RootDir)) {
    try { $RootDir = Split-Path -Parent ([System.Reflection.Assembly]::GetEntryAssembly().Location) } catch { }
}
if ([string]::IsNullOrWhiteSpace($RootDir)) { $RootDir = (Get-Location).Path }

# ==============================================================================
#  LINGUA / LANGUAGE  (Tappa 1: IT / EN)
# ==============================================================================
$Lang = 'it'

$Str = @{
    it = @{
        'win_title'   = 'Synergy Tool Cleaner'
        'eyebrow'     = 'SUITE PROFESSIONALE  ·  ver. 1.40'
        'app_title'   = 'Synergy Tool Cleaner'
        'btn_hw'      = 'Configurazione PC'
        'btn_sc'      = 'Scorciatoie tastiera'
        'badge_admin' = 'Amministratore'
        'lbl_azienda' = 'AZIENDA / TECNICO'
        'def_azienda' = 'Assistenza Tecnica IT'
        'lbl_cliente' = 'CLIENTE / POSTAZIONE'
        'lbl_mod'     = 'MODALITÀ'
        'rb_completa' = 'Manutenzione e ottimizzazione'
        'rb_diagnosi' = 'Solo diagnosi (nessuna modifica al PC)'
        'lbl_op'      = 'OPERAZIONI'
        'btn_cons'    = 'Consigliate'
        'btn_tutte'   = 'Tutte'
        'btn_nessuna' = 'Nessuna'
        'chk_conf'    = 'Chiedi conferma prima di ogni operazione '
        'chk_conf2'   = '(modalità guidata)'
        'lbl_nota'    = 'NOTA PER IL REPORT (facoltativa)'
        'kpi_ram'     = 'MEMORIA RAM'
        'kpi_smart'   = 'SALUTE DISCHI (SMART)'
        'kpi_sys'     = 'SISTEMA'
        'lbl_dischi'  = 'UNITÀ DISCO INTERNE'
        'st_pronto'   = 'PRONTO'
        'st_seleziona'= 'Seleziona le operazioni e premi Avvia'
        'st_opcorr'   = 'Operazione corrente'
        'lbl_log'     = 'REGISTRO ATTIVITÀ'
        'btn_report'  = 'Apri report HTML'
        'btn_cartella'= 'Apri cartella'
        'btn_stop'    = 'Interrompi'
        'btn_dona'    = 'Dona'
        'btn_exit'    = 'Uscita'
    }
    en = @{
        'win_title'   = 'Synergy Tool Cleaner'
        'eyebrow'     = 'PROFESSIONAL SUITE  ·  ver. 1.40'
        'app_title'   = 'Synergy Tool Cleaner'
        'btn_hw'      = 'PC configuration'
        'btn_sc'      = 'Keyboard shortcuts'
        'badge_admin' = 'Administrator'
        'lbl_azienda' = 'COMPANY / TECHNICIAN'
        'def_azienda' = 'IT Support'
        'lbl_cliente' = 'CLIENT / WORKSTATION'
        'lbl_mod'     = 'MODE'
        'rb_completa' = 'Maintenance and optimization'
        'rb_diagnosi' = 'Diagnostics only (no changes to the PC)'
        'lbl_op'      = 'OPERATIONS'
        'btn_cons'    = 'Recommended'
        'btn_tutte'   = 'All'
        'btn_nessuna' = 'None'
        'chk_conf'    = 'Ask for confirmation before each operation '
        'chk_conf2'   = '(guided mode)'
        'lbl_nota'    = 'NOTE FOR THE REPORT (optional)'
        'kpi_ram'     = 'RAM MEMORY'
        'kpi_smart'   = 'DISK HEALTH (SMART)'
        'kpi_sys'     = 'SYSTEM'
        'lbl_dischi'  = 'INTERNAL DISK DRIVES'
        'st_pronto'   = 'READY'
        'st_seleziona'= 'Select the operations and press Start'
        'st_opcorr'   = 'Current operation'
        'lbl_log'     = 'ACTIVITY LOG'
        'btn_report'  = 'Open HTML report'
        'btn_cartella'= 'Open folder'
        'btn_stop'    = 'Stop'
        'btn_dona'    = 'Donate'
        'btn_exit'    = 'Exit'
    }
}

# Nomi/descrizioni operazioni in inglese (in italiano restano nell'array $Operazioni)
$OpT = @{
    'diag'          = @{ n = 'Check devices and drivers'; d = 'Detects faulty devices and saves the full list of installed drivers (versions and dates).' }
    'driverstore'   = @{ n = 'List leftover drivers (DriverStore)'; d = 'Lists third-party driver packages in the DriverStore (even from devices removed years ago) and saves the list. Read-only: it deletes nothing, removal stays manual.' }
    'ripristino'    = @{ n = 'System restore point'; d = 'Creates the ''before optimization'' restore point so you can roll back.' }
    'chkdsk'        = @{ n = 'File system check (chkdsk /scan)'; d = 'Online scan of all internal drives, no reboot.' }
    'dism'          = @{ n = 'Repair Windows image (DISM)'; d = 'DISM /RestoreHealth: repairs Windows components using Windows Update.' }
    'sfc'           = @{ n = 'Verify system files (SFC)'; d = 'sfc /scannow: checks and restores damaged system files.' }
    'winget'        = @{ n = 'Update programs (winget)'; d = 'Updates every installed program that has a newer version available.' }
    'mrt'           = @{ n = 'Malware scan (MRT)'; d = 'Microsoft Malicious Software Removal Tool (quick and silent, no prompts).' }
    'temp'          = @{ n = 'Temporary files and Prefetch'; d = '%TEMP%, C:\Windows\Temp and C:\Windows\Prefetch.' }
    'cestino'       = @{ n = 'Empty the Recycle Bin'; d = 'Empties the Recycle Bin on all drives.' }
    'browser'       = @{ n = 'Browser caches'; d = 'Clears ONLY the cache of Chrome, Edge and Firefox (keeps passwords and logins). Browsers must be closed.' }
    'gpucache'      = @{ n = 'GPU shader cache'; d = 'Clears NVIDIA, AMD and DirectX (D3DSCache) caches.' }
    'updatecache'   = @{ n = 'Windows Update cache'; d = 'Stops wuauserv, bits and cryptsvc and clears SoftwareDistribution and catroot2: frees space and unblocks stuck or corrupted updates.' }
    'cleanmgr'      = @{ n = 'Windows Disk Cleanup'; d = 'Cleanmgr: update leftovers, thumbnails, logs. With confirmations it opens the selection window.' }
    'eventlog'      = @{ n = 'Clear event logs'; d = 'Saves an .evtx copy and clears Application, System and Setup.' }
    'winsxs'        = @{ n = 'Deep WinSxS cleanup (/ResetBase)'; d = 'Compresses the Component Store (WinSxS) and removes old component versions: often frees 3-8 GB. Afterwards you can no longer uninstall cumulative updates already installed.' }
    'compactos'     = @{ n = 'System compression (CompactOS)'; d = 'Compresses Windows system files to free disk space, with no performance impact on modern CPUs. Reversible with ''compact /compactos:never''.' }
    'optimize'      = @{ n = 'Optimize drives (TRIM / defrag)'; d = 'Uses the Windows tool: TRIM on SSDs, defragmentation on HDDs. On mechanical disks it can take a while.' }
    'appraiser'     = @{ n = 'Disable Compatibility Appraiser'; d = 'Scheduled compatibility telemetry task.' }
    'recall'        = @{ n = 'Disable Windows Recall'; d = 'Removes the Recall feature (only on Copilot+ PCs).' }
    'servizi'       = @{ n = 'Disable non-essential services'; d = 'SysMain, lfsvc, TermService (Remote Desktop!), MapsBroker, RemoteRegistry.' }
    'ultimateperf'  = @{ n = 'Ultimate Performance plan'; d = 'Enables and activates the hidden ''Ultimate Performance'' power plan: removes CPU, PCIe and disk micro-latencies. Uses more power: best on desktops or plugged-in laptops.' }
    'vbs'           = @{ n = 'Disable VBS / Memory Integrity'; d = 'Disables virtualization-based security (Core Isolation/HVCI): recovers 5 to 15% performance but LOWERS the PC security. Needs a reboot. Avoid on company PCs.' }
    'qos'           = @{ n = 'QoS reservable bandwidth to 0'; d = 'Sets NonBestEffortLimit = 0 in the network policy.' }
    'dodownload'    = @{ n = 'Updates only from Microsoft'; d = 'DODownloadMode = 0: no update exchange with other PCs.' }
    'resetrete'     = @{ n = 'Network reset (DNS, Winsock, IP)'; d = 'First aid when the Internet misbehaves: flushes DNS and resets Winsock/IP. Needs a reboot; on PCs with a static IP or VPN check the configuration.' }
    'powercfg'      = @{ n = 'Power options'; d = 'Opens the panel to choose the power plan.' }
    'perf'          = @{ n = 'Visual effects and performance'; d = 'Opens Advanced Performance to adjust graphics effects.' }
    'msconfig'      = @{ n = 'System Configuration (msconfig)'; d = 'Opens msconfig to check startup and services.' }
    'godmode'       = @{ n = 'Create GodMode folder on Desktop'; d = 'Creates the ''GodMode'' folder on the Desktop gathering 200+ Windows admin settings in one list. Changes nothing on the system.' }
    'removeclipchamp'= @{ n = 'Remove Clipchamp from the system'; d = 'Removes the Clipchamp app from the system image (not just for the current user), so it does not come back for new users or after updates. Reinstallable from the Microsoft Store.' }
    'debloat1'      = @{ n = 'Windows10Debloater (git.io/debloat)'; d = 'Script downloaded from the Internet, opens in a separate window. Designed for Windows 10.' }
    'debloat2'      = @{ n = 'Win11Debloat (debloat.raphi.re)'; d = 'Script downloaded from the Internet, opens in a separate window.' }
}

# Nomi dei gruppi in inglese
$CatT = @{
    'Diagnosi' = 'Diagnostics'
    'Sicurezza e ripristino' = 'Security and restore'
    'Integrità del sistema' = 'System integrity'
    'Aggiornamenti e malware' = 'Updates and malware'
    'Pulizia e spazio su disco' = 'Cleanup and disk space'
    'Ottimizzazione e prestazioni' = 'Optimization and performance'
    'Rete' = 'Network'
    'Strumenti manuali' = 'Manual tools'
    'Debloat e rimozione app' = 'Debloat and app removal'
}

function T([string]$k) { $v = $Str[$Lang][$k]; if ($null -eq $v) { $v = $Str['it'][$k] }; return $v }
function L2([string]$it, [string]$en) { if ($Lang -eq 'en') { return $en } else { return $it } }
function OpNome($op) { if ($Lang -eq 'en' -and $OpT[$op.Id]) { return $OpT[$op.Id].n } else { return $op.Nome } }
function OpDesc($op) { if ($Lang -eq 'en' -and $OpT[$op.Id]) { return $OpT[$op.Id].d } else { return $op.Desc } }
function CatTr([string]$c) { if ($Lang -eq 'en' -and $CatT[$c]) { return $CatT[$c] } else { return $c } }

# ---------- Selettore di lingua all'avvio ----------
$XamlLang = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Synergy Tool Cleaner" SizeToContent="WidthAndHeight" ResizeMode="NoResize"
        WindowStartupLocation="CenterScreen" Background="#0B1120" FontFamily="Segoe UI" Foreground="#E2E8F0">
  <StackPanel Margin="34,26,34,26">
    <TextBlock Text="Synergy Tool Cleaner" FontSize="20" FontWeight="Bold" Foreground="White" HorizontalAlignment="Center"/>
    <TextBlock Text="Scegli la lingua  /  Choose your language" FontSize="13" Foreground="#CBD5E1" Margin="0,6,0,18" HorizontalAlignment="Center"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
      <Button x:Name="BtnIt" Content="Italiano" Width="150" Height="46" Margin="0,0,10,0" Background="#2563EB" Foreground="White" FontSize="14" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>
      <Button x:Name="BtnEn" Content="English" Width="150" Height="46" Background="#16A34A" Foreground="White" FontSize="14" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>
    </StackPanel>
  </StackPanel>
</Window>
"@
try {
    $lw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$XamlLang)))
    $lw.FindName('BtnIt').Add_Click({ $script:Lang = 'it'; $lw.Close() })
    $lw.FindName('BtnEn').Add_Click({ $script:Lang = 'en'; $lw.Close() })
    [void]$lw.ShowDialog()
}
catch { $Lang = 'it' }

# ==============================================================================
#  ELENCO OPERAZIONI (ordine di esecuzione)
# ==============================================================================
$Operazioni = @(
    # --- Diagnosi ---
    [pscustomobject]@{ Id = 'diag';       Cat = 'Diagnosi';                   Nome = 'Verifica dispositivi e driver';        Desc = "Rileva le periferiche con errori e salva l'elenco completo dei driver (versioni e date)."; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'driverstore'; Cat = 'Diagnosi';                   Nome = 'Elenca driver residui (DriverStore)'; Desc = "Elenca i pacchetti driver di terze parti nel DriverStore (anche di periferiche rimosse anni fa) e salva la lista. Sola lettura: non elimina nulla, la rimozione resta manuale."; Default = $false; Avanzato = $false }

    # --- Sicurezza e ripristino ---
    [pscustomobject]@{ Id = 'ripristino'; Cat = 'Sicurezza e ripristino';     Nome = 'Punto di ripristino';                  Desc = "Crea il punto 'prima dell'ottimizzazione' per poter tornare indietro."; Default = $true;  Avanzato = $false }

    # --- Integrita del sistema ---
    [pscustomobject]@{ Id = 'chkdsk';     Cat = 'Integrità del sistema';      Nome = 'Controllo file system (chkdsk /scan)'; Desc = 'Analisi online di tutte le unità interne, senza riavvio.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'dism';       Cat = 'Integrità del sistema';      Nome = 'Riparazione immagine Windows (DISM)';  Desc = 'DISM /RestoreHealth: ripara i componenti di Windows usando Windows Update.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'sfc';        Cat = 'Integrità del sistema';      Nome = 'Verifica file di sistema (SFC)';       Desc = 'sfc /scannow: controlla e ripristina i file di sistema danneggiati.'; Default = $true;  Avanzato = $false }

    # --- Aggiornamenti e malware ---
    [pscustomobject]@{ Id = 'winget';     Cat = 'Aggiornamenti e malware';    Nome = 'Aggiorna programmi (winget)';          Desc = 'Aggiorna tutti i programmi installati per cui esiste una versione più recente.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'mrt';        Cat = 'Aggiornamenti e malware';    Nome = 'Scansione malware (MRT)';              Desc = 'Strumento Microsoft di rimozione software dannoso (rapida e silenziosa senza conferme).'; Default = $true;  Avanzato = $false }

    # --- Pulizia e spazio su disco ---
    [pscustomobject]@{ Id = 'temp';       Cat = 'Pulizia e spazio su disco';  Nome = 'File temporanei e Prefetch';           Desc = '%TEMP%, C:\Windows\Temp e C:\Windows\Prefetch.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'cestino';    Cat = 'Pulizia e spazio su disco';  Nome = 'Svuota il Cestino';                    Desc = 'Svuota il Cestino di tutte le unità.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'browser';    Cat = 'Pulizia e spazio su disco';  Nome = 'Cache dei browser';                    Desc = 'Svuota SOLO la cache di Chrome, Edge e Firefox (mantiene password e accessi). I browser devono essere chiusi.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'gpucache';   Cat = 'Pulizia e spazio su disco';  Nome = 'Cache shader GPU';                     Desc = 'Svuota le cache NVIDIA, AMD e DirectX (D3DSCache).'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'updatecache'; Cat = 'Pulizia e spazio su disco'; Nome = 'Cache di Windows Update';              Desc = 'Ferma wuauserv, bits e cryptsvc e svuota SoftwareDistribution e catroot2: recupera spazio e sblocca gli update bloccati o corrotti.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'cleanmgr';   Cat = 'Pulizia e spazio su disco';  Nome = 'Pulizia disco di Windows';             Desc = 'Cleanmgr: residui di aggiornamenti, miniature, log. Con conferme apre la finestra di scelta.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'eventlog';   Cat = 'Pulizia e spazio su disco';  Nome = 'Svuota registri eventi';               Desc = 'Salva una copia .evtx e svuota Application, System e Setup.'; Default = $false; Avanzato = $true }
    [pscustomobject]@{ Id = 'winsxs';     Cat = 'Pulizia e spazio su disco';  Nome = 'Pulizia profonda WinSxS (/ResetBase)'; Desc = "Comprime il Component Store (WinSxS) e rimuove le vecchie versioni dei componenti: recupera spesso 3-8 GB. Dopo, non si potranno piu' disinstallare gli aggiornamenti cumulativi gia' installati."; Default = $false; Avanzato = $true }
    [pscustomobject]@{ Id = 'compactos';  Cat = 'Pulizia e spazio su disco';  Nome = 'Compressione sistema (CompactOS)'; Desc = "Comprime i file di sistema di Windows per liberare spazio su disco, senza impatto sulle prestazioni sulle CPU moderne. Reversibile con 'compact /compactos:never'."; Default = $false; Avanzato = $true }

    # --- Ottimizzazione e prestazioni ---
    [pscustomobject]@{ Id = 'optimize';   Cat = 'Ottimizzazione e prestazioni'; Nome = 'Ottimizza dischi (TRIM / deframmenta)'; Desc = 'Usa lo strumento di Windows: TRIM sugli SSD, deframmentazione sugli HDD. Sui dischi meccanici può richiedere parecchio tempo.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'appraiser';  Cat = 'Ottimizzazione e prestazioni'; Nome = 'Disattiva Compatibility Appraiser';  Desc = 'Attività pianificata di telemetria sulla compatibilità.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'recall';     Cat = 'Ottimizzazione e prestazioni'; Nome = 'Disattiva Windows Recall';           Desc = 'Rimuove la funzionalità Recall (presente solo sui PC Copilot+).'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'servizi';    Cat = 'Ottimizzazione e prestazioni'; Nome = 'Disattiva servizi non essenziali';   Desc = 'SysMain, lfsvc, TermService (Desktop remoto!), MapsBroker, RemoteRegistry.'; Default = $false; Avanzato = $true }
    [pscustomobject]@{ Id = 'ultimateperf'; Cat = 'Ottimizzazione e prestazioni'; Nome = 'Piano Prestazioni eccellenti'; Desc = "Rende disponibile e attiva il piano energetico nascosto 'Prestazioni eccellenti' (Ultimate Performance): elimina le micro-latenze di CPU, PCIe e dischi. Consuma piu' energia: ideale su PC fissi o portatili collegati alla corrente."; Default = $false; Avanzato = $false }
    [pscustomobject]@{ Id = 'vbs';        Cat = 'Ottimizzazione e prestazioni'; Nome = 'Disattiva VBS / Integrita memoria'; Desc = "Disattiva la sicurezza basata su virtualizzazione (Core Isolation/HVCI): recupera dal 5 al 15% di prestazioni ma ABBASSA la sicurezza del PC. Richiede riavvio. Da evitare su PC aziendali."; Default = $false; Avanzato = $true }

    # --- Rete ---
    [pscustomobject]@{ Id = 'qos';        Cat = 'Rete';                       Nome = 'Banda QoS riservabile a 0';            Desc = 'Imposta NonBestEffortLimit = 0 nei criteri di rete.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'dodownload'; Cat = 'Rete';                       Nome = 'Aggiornamenti solo da Microsoft';      Desc = 'DODownloadMode = 0: niente scambio di aggiornamenti con altri PC.'; Default = $true;  Avanzato = $false }
    [pscustomobject]@{ Id = 'resetrete';  Cat = 'Rete';                       Nome = 'Reset rete (DNS, Winsock, IP)';        Desc = "Pronto soccorso quando Internet non va: svuota il DNS e azzera Winsock/IP. Richiede riavvio; su PC con IP fisso o VPN va verificata la configurazione."; Default = $false; Avanzato = $true }

    # --- Strumenti manuali ---
    [pscustomobject]@{ Id = 'powercfg';   Cat = 'Strumenti manuali';          Nome = 'Opzioni risparmio energia';            Desc = 'Apre il pannello per scegliere la combinazione di alimentazione.'; Default = $false; Avanzato = $false }
    [pscustomobject]@{ Id = 'perf';       Cat = 'Strumenti manuali';          Nome = 'Effetti visivi e prestazioni';         Desc = 'Apre Prestazioni avanzate per regolare gli effetti grafici.'; Default = $false; Avanzato = $false }
    [pscustomobject]@{ Id = 'msconfig';   Cat = 'Strumenti manuali';          Nome = 'Configurazione di sistema (msconfig)'; Desc = 'Apre msconfig per controllare avvio e servizi.'; Default = $false; Avanzato = $false }
    [pscustomobject]@{ Id = 'godmode';    Cat = 'Strumenti manuali';          Nome = 'Crea cartella GodMode sul Desktop'; Desc = "Crea sul Desktop la cartella 'GodMode' che raccoglie oltre 200 impostazioni amministrative di Windows in un unico elenco. Non modifica nulla nel sistema."; Default = $false; Avanzato = $false }

    # --- Script esterni ---
    [pscustomobject]@{ Id = 'removeclipchamp'; Cat = 'Debloat e rimozione app'; Nome = 'Rimuovi Clipchamp dal sistema'; Desc = "Rimuove l'app Clipchamp dall'immagine di sistema (non solo per l'utente attuale), cosi' non ricompare creando nuovi utenti o dopo gli aggiornamenti. Reinstallabile dal Microsoft Store."; Default = $false; Avanzato = $true }
    [pscustomobject]@{ Id = 'debloat1';   Cat = 'Debloat e rimozione app';             Nome = 'Windows10Debloater (git.io/debloat)';  Desc = 'Script scaricato da Internet, si apre in una finestra separata. Pensato per Windows 10.'; Default = $false; Avanzato = $true }
    [pscustomobject]@{ Id = 'debloat2';   Cat = 'Debloat e rimozione app';             Nome = 'Win11Debloat (debloat.raphi.re)';      Desc = 'Script scaricato da Internet, si apre in una finestra separata.'; Default = $false; Avanzato = $true }
)

# ==============================================================================
#  SCORCIATOIE TASTIERA (Categoria|Scorciatoia|Azione|Compatibilita')
# ==============================================================================
$DatiScorciatoieEn = @'
System Management and Technical Tools|Win + X|Opens the quick system menu (Terminal, Device Manager, Disk Management, Task Manager)|Win 10 / 11
System Management and Technical Tools|Ctrl + Shift + Esc|Opens Task Manager directly|Win 10 / 11
System Management and Technical Tools|Win + R|Opens the Run dialog|Win 10 / 11
System Management and Technical Tools|Win + I|Opens Settings|Win 10 / 11
System Management and Technical Tools|Win + Pause|Opens system information (About this PC)|Win 10 / 11
System Management and Technical Tools|Win + L|Locks the PC or switches account|Win 10 / 11
System Management and Technical Tools|Ctrl + Alt + Del|Opens the security screen (Lock, Sign out, Task Manager, Restart)|Win 10 / 11
System Management and Technical Tools|Win + Ctrl + Shift + B|Instantly restarts the graphics driver (useful if the screen freezes)|Win 10 / 11
Windows, Desktop and Multitasking|Alt + Tab|Quickly switch between open windows|Win 10 / 11
Windows, Desktop and Multitasking|Win + Tab|Opens Task View (windows and virtual desktops overview)|Win 10 / 11
Windows, Desktop and Multitasking|Win + D|Shows or hides the Desktop (minimizes everything)|Win 10 / 11
Windows, Desktop and Multitasking|Win + M|Minimizes all windows|Win 10 / 11
Windows, Desktop and Multitasking|Win + Shift + M|Restores minimized windows on the desktop|Win 10 / 11
Windows, Desktop and Multitasking|Win + Left / Right Arrow|Snaps the active window to the left or right of the screen|Win 10 / 11
Windows, Desktop and Multitasking|Win + Up / Down Arrow|Maximizes, restores or minimizes the active window|Win 10 / 11
Windows, Desktop and Multitasking|Win + Z|Opens Snap Layouts on the active window|Win 11 only
Windows, Desktop and Multitasking|Win + Home|Minimizes all windows except the active one|Win 10 / 11
Windows, Desktop and Multitasking|Alt + F4|Closes the active app (or opens the shutdown/restart menu on the Desktop)|Win 10 / 11
Virtual Desktops|Win + Ctrl + D|Creates a new virtual desktop|Win 10 / 11
Virtual Desktops|Win + Ctrl + Left / Right Arrow|Switches between the virtual desktops created|Win 10 / 11
Virtual Desktops|Win + Ctrl + F4|Closes the current virtual desktop|Win 10 / 11
File Explorer|Win + E|Opens File Explorer|Win 10 / 11
File Explorer|Ctrl + Shift + N|Creates a new folder|Win 10 / 11
File Explorer|Alt + Enter|Opens Properties of the selected file or folder|Win 10 / 11
File Explorer|F2|Renames the selected item|Win 10 / 11
File Explorer|Shift + Del|Permanently deletes the item without using the Recycle Bin|Win 10 / 11
File Explorer|Alt + Left / Right Arrow|Go back or forward in the folder history|Win 10 / 11
File Explorer|Alt + Up Arrow|Go up to the parent folder|Win 10 / 11
File Explorer|Ctrl + L (or Alt + D)|Selects the address bar|Win 10 / 11
File Explorer|Ctrl + Shift + E|Expands all folders in the left navigation pane|Win 10 / 11
Clipboard, Text and Screen Capture|Ctrl + C / X / V|Copy / Cut / Paste|Win 10 / 11
Clipboard, Text and Screen Capture|Win + V|Opens Clipboard History (to paste previously copied items)|Win 10 / 11
Clipboard, Text and Screen Capture|Ctrl + Shift + V|Pastes as plain text without formatting (in supported apps and Win 11)|Win 10 / 11
Clipboard, Text and Screen Capture|Ctrl + Z / Y|Undo / Redo the last action|Win 10 / 11
Clipboard, Text and Screen Capture|Ctrl + A|Select all|Win 10 / 11
Clipboard, Text and Screen Capture|Win + Shift + S|Opens the Snipping Tool (area, window or full screen screenshot)|Win 10 / 11
Clipboard, Text and Screen Capture|Win + PrtScn|Saves a full screenshot directly in the Pictures\Screenshots folder|Win 10 / 11
Clipboard, Text and Screen Capture|Win + Alt + R|Starts or stops screen video recording (Xbox Game Bar)|Win 10 / 11
Clipboard, Text and Screen Capture|Win + . (dot)|Opens the Emoji, symbols and GIF panel|Win 10 / 11
Search and Quick Panels|Win + S (or Win + Q)|Opens Windows Search|Win 10 / 11
Search and Quick Panels|Win + A|Opens Quick Settings (Wi-Fi, Bluetooth, Volume, Brightness) in Win 11 / Action Center in Win 10|Win 10 / 11
Search and Quick Panels|Win + N|Opens the Notification Center and calendar|Win 11 only
Search and Quick Panels|Win + W|Opens the Widgets panel|Win 11 only
Search and Quick Panels|Win + C|Opens Copilot (on keyboards without a dedicated Copilot key, if enabled)|Win 11 only
Search and Quick Panels|Win + K|Opens the Cast panel (wireless displays and audio devices)|Win 10 / 11
Search and Quick Panels|Win + P|Chooses the screen projection mode (PC only, Duplicate, Extend, Second screen only)|Win 10 / 11
Search and Quick Panels|Win + 1 ... 9|Opens or brings to front the app at the matching position on the taskbar|Win 10 / 11
Accessibility and Visual Tools|Win + + (plus)|Turns on Magnifier and zooms in|Win 10 / 11
Accessibility and Visual Tools|Win + - (minus)|Zooms out the Magnifier|Win 10 / 11
Accessibility and Visual Tools|Win + Esc|Closes the Magnifier|Win 10 / 11
Accessibility and Visual Tools|Win + H|Starts Voice Typing (text dictation)|Win 10 / 11
Accessibility and Visual Tools|Win + Ctrl + C|Turns color filters on or off (e.g. grayscale)|Win 10 / 11
Accessibility and Visual Tools|Win + Ctrl + Enter|Turns Narrator on or off|Win 10 / 11
Terminal, CMD and PowerShell|Ctrl + Shift + Enter|In the Run dialog (Win + R) or Start search, runs the selected program as Administrator|Win 10 / 11
Terminal, CMD and PowerShell|Ctrl + C|Stops the command currently running|Win 10 / 11
Terminal, CMD and PowerShell|F7 (in CMD)|Shows the history of commands typed in the session|Win 10 / 11
Terminal, CMD and PowerShell|Ctrl + Shift + T|Reopens the last closed tab in Windows Terminal|Win 11 only
'@

$DatiScorciatoie = @'
Gestione Sistema e Strumenti Tecnici|Win + X|Apre il menu rapido di sistema (Terminale, Gestione dispositivi, Gestione disco, Gestione attività)|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Ctrl + Maiusc + Esc|Apre direttamente Gestione attività (Task Manager)|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Win + R|Apre la finestra Esegui|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Win + I|Apre Impostazioni|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Win + Pausa|Apre le informazioni di sistema (Informazioni sul PC)|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Win + L|Blocca il PC o cambia account|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Ctrl + Alt + Canc|Apre la schermata di sicurezza (Blocco, Disconnessione, Gestione attività, Riavvio)|Win 10 / 11
Gestione Sistema e Strumenti Tecnici|Win + Ctrl + Maiusc + B|Riavvia istantaneamente il driver della scheda video (utile se lo schermo si blocca)|Win 10 / 11
Finestre, Desktop e Multitasking|Alt + Tab|Passa rapidamente da una finestra aperta all'altra|Win 10 / 11
Finestre, Desktop e Multitasking|Win + Tab|Apre Visualizzazione attività (panoramica finestre e desktop virtuali)|Win 10 / 11
Finestre, Desktop e Multitasking|Win + D|Mostra o nasconde il Desktop (riduce a icona tutto)|Win 10 / 11
Finestre, Desktop e Multitasking|Win + M|Riduce a icona tutte le finestre|Win 10 / 11
Finestre, Desktop e Multitasking|Win + Maiusc + M|Ripristina le finestre ridotte a icona sul desktop|Win 10 / 11
Finestre, Desktop e Multitasking|Win + Freccia Sinistra / Destra|Affianca la finestra attiva a sinistra o a destra dello schermo|Win 10 / 11
Finestre, Desktop e Multitasking|Win + Freccia Su / Giù|Ingrandisce, riduce o minimizza la finestra attiva|Win 10 / 11
Finestre, Desktop e Multitasking|Win + Z|Apre i Layout di affiancamento (Snap Layouts) nella finestra attiva|Solo Win 11
Finestre, Desktop e Multitasking|Win + Home|Riduce a icona tutte le finestre tranne quella attiva|Win 10 / 11
Finestre, Desktop e Multitasking|Alt + F4|Chiude l'app attiva (o apre il menu di arresto/riavvio se sei sul Desktop)|Win 10 / 11
Desktop Virtuali|Win + Ctrl + D|Crea un nuovo desktop virtuale|Win 10 / 11
Desktop Virtuali|Win + Ctrl + Freccia Sinistra / Destra|Passa tra i desktop virtuali creati|Win 10 / 11
Desktop Virtuali|Win + Ctrl + F4|Chiude il desktop virtuale corrente|Win 10 / 11
Esplora File|Win + E|Apre Esplora file|Win 10 / 11
Esplora File|Ctrl + Maiusc + N|Crea una nuova cartella|Win 10 / 11
Esplora File|Alt + Invio|Apre le Proprietà del file o della cartella selezionata|Win 10 / 11
Esplora File|F2|Rinomina l'elemento selezionato|Win 10 / 11
Esplora File|Maiusc + Canc|Elimina definitivamente l'elemento senza passare dal Cestino|Win 10 / 11
Esplora File|Alt + Freccia Sinistra / Destra|Torna indietro o avanza nella cronologia delle cartelle|Win 10 / 11
Esplora File|Alt + Freccia Su|Sale alla cartella superiore|Win 10 / 11
Esplora File|Ctrl + L (o Alt + D)|Seleziona la barra dell'indirizzo|Win 10 / 11
Esplora File|Ctrl + Maiusc + E|Espande tutte le cartelle nel riquadro di spostamento sinistro|Win 10 / 11
Appunti, Testo e Cattura Schermo|Ctrl + C / X / V|Copia / Taglia / Incolla|Win 10 / 11
Appunti, Testo e Cattura Schermo|Win + V|Apre la Cronologia degli Appunti (per incollare elementi copiati in precedenza)|Win 10 / 11
Appunti, Testo e Cattura Schermo|Ctrl + Maiusc + V|Incolla solo testo semplice senza formattazione (nelle app supportate e Win 11)|Win 10 / 11
Appunti, Testo e Cattura Schermo|Ctrl + Z / Y|Annulla / Ripete l'ultima azione|Win 10 / 11
Appunti, Testo e Cattura Schermo|Ctrl + A|Seleziona tutto|Win 10 / 11
Appunti, Testo e Cattura Schermo|Win + Maiusc + S|Apre lo Strumento di cattura (screenshot di area, finestra o schermo intero)|Win 10 / 11
Appunti, Testo e Cattura Schermo|Win + Stamp|Salva uno screenshot completo direttamente nella cartella Immagini\Screenshot|Win 10 / 11
Appunti, Testo e Cattura Schermo|Win + Alt + R|Avvia o ferma la registrazione video dello schermo (Xbox Game Bar)|Win 10 / 11
Appunti, Testo e Cattura Schermo|Win + . (punto)|Apre il pannello Emoji, simboli e GIF|Win 10 / 11
Ricerca e Pannelli Rapidi|Win + S (oppure Win + Q)|Apre la Ricerca di Windows|Win 10 / 11
Ricerca e Pannelli Rapidi|Win + A|Apre Impostazioni rapide (Wi-Fi, Bluetooth, Volume, Luminosità) in Win 11 / Centro notifiche in Win 10|Win 10 / 11
Ricerca e Pannelli Rapidi|Win + N|Apre il Centro notifiche e il calendario|Solo Win 11
Ricerca e Pannelli Rapidi|Win + W|Apre il pannello Widget|Solo Win 11
Ricerca e Pannelli Rapidi|Win + C|Apre Copilot (su tastiere senza tasto Copilot dedicato, se abilitato)|Solo Win 11
Ricerca e Pannelli Rapidi|Win + K|Apre il pannello Trasmetti (schermi wireless e dispositivi audio)|Win 10 / 11
Ricerca e Pannelli Rapidi|Win + P|Sceglie la modalità di proiezione schermo (Solo PC, Duplica, Estendi, Solo secondo schermo)|Win 10 / 11
Ricerca e Pannelli Rapidi|Win + 1 ... 9|Apre o porta in primo piano l'applicazione nella posizione corrispondente sulla barra delle applicazioni|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + + (più)|Attiva la Lente di ingrandimento e aumenta lo zoom|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + - (meno)|Riduce lo zoom della Lente di ingrandimento|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + Esc|Chiude la Lente di ingrandimento|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + H|Avvia la Digitazione vocale (dettatura testo)|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + Ctrl + C|Attiva o disattiva i filtri colore (es. scala di grigi)|Win 10 / 11
Accessibilità e Strumenti Visivi|Win + Ctrl + Invio|Attiva o disattiva l'Assistente vocale|Win 10 / 11
Terminale, CMD e PowerShell|Ctrl + Maiusc + Invio|Nella finestra Esegui (Win + R) o nella ricerca Start, avvia il programma selezionato come Amministratore|Win 10 / 11
Terminale, CMD e PowerShell|Ctrl + C|Interrompe il comando attualmente in esecuzione|Win 10 / 11
Terminale, CMD e PowerShell|F7 (in CMD)|Mostra la cronologia dei comandi digitati nella sessione|Win 10 / 11
Terminale, CMD e PowerShell|Ctrl + Maiusc + T|Riapre l'ultima scheda chiusa nel Terminale Windows|Solo Win 11
'@

function Leggi-Scorciatoie {
    param([string]$Testo)
    $ordine = [System.Collections.Generic.List[string]]::new()
    $map = @{}
    foreach ($riga in ($Testo -split "`n")) {
        $riga = $riga.Trim(); if (-not $riga) { continue }
        $parti = $riga -split '\|', 4
        if ($parti.Count -lt 4) { continue }
        $cat = $parti[0]
        if (-not $map.ContainsKey($cat)) { $map[$cat] = [System.Collections.Generic.List[object]]::new(); $ordine.Add($cat) }
        $map[$cat].Add([pscustomobject]@{ K = $parti[1]; A = $parti[2]; C = $parti[3] })
    }
    foreach ($c in $ordine) { [pscustomobject]@{ Cat = $c; Items = $map[$c] } }
}

# ==============================================================================
#  CODICE DI LAVORO (gira in background, cosi' la finestra resta reattiva)
# ==============================================================================
$WorkerScript = {
    $ErrorActionPreference = 'Continue'
    $Lang = $cfg.Lang
    function L2([string]$it, [string]$en) { if ($Lang -eq 'en') { return $en } else { return $it } }
    $Stato = @{ Confermati = 0; Saltati = 0; Errori = 0; DriverOk = 0; DriverKo = 0; Passo = 0 }
    $VociLog = [System.Collections.Generic.List[string]]::new()
    $ModificheBackup = [System.Collections.Generic.List[string]]::new()

    $DataOraFile = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    # Ogni intervento in una cartella propria: Interventi\<Cliente>_<data>
    $NomeCartella = (($cfg.Cliente -replace '[\\/:*?"<>|]', '_').Trim()) + "_$DataOraFile"
    $RootDir = Join-Path -Path (Join-Path -Path $cfg.RootDir -ChildPath 'Interventi') -ChildPath $NomeCartella
    New-Item -ItemType Directory -Path $RootDir -Force | Out-Null
    $sync.OutDir = $RootDir
    $LogPath = Join-Path -Path $RootDir -ChildPath "Log_Manutenzione_$DataOraFile.txt"
    $HtmlPath = Join-Path -Path $RootDir -ChildPath "Report_Grafico_$DataOraFile.html"
    $BackupPath = Join-Path -Path $RootDir -ChildPath "Backup_Impostazioni_$DataOraFile.txt"
    $DriverFile = Join-Path -Path $RootDir -ChildPath "Driver_Report_$DataOraFile.txt"
    $OemEnc = [System.Text.Encoding]::GetEncoding([System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)

    # ---------- Comunicazione con la finestra ----------
    function Invia {
        param([string]$Livello, [string]$Testo)
        $sync.Queue.Enqueue([pscustomobject]@{ Tipo = $Livello; Testo = $Testo })
    }

    function Scrivi-Log {
        param([string]$Testo, [string]$Livello = 'info')
        $Riga = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Testo"
        Add-Content -Path $LogPath -Value $Riga -Encoding UTF8
        $VociLog.Add($Riga)
        Invia $Livello $Riga
    }

    function Registra-Backup {
        param([string]$Testo)
        $ModificheBackup.Add("[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Testo")
    }

    function Imposta-Sub {
        param([double]$Perc)
        $sync.SubPerc = $Perc
    }

    function Inizia-Passo {
        param([string]$Titolo)
        $Stato.Passo++
        $sync.Step = $Stato.Passo
        $sync.StepTitle = $Titolo
        $sync.SubPerc = -1
        Invia 'step' "$(L2 'PASSO' 'STEP') $($Stato.Passo)/$($sync.TotalSteps)  -  $Titolo"

        if ($cfg.Conferma) {
            $sync.ConfirmAnswer = $null
            $sync.ConfirmText = $Titolo
            $sync.ConfirmPending = $true
            while ($null -eq $sync.ConfirmAnswer) { Start-Sleep -Milliseconds 150 }
            if (-not $sync.ConfirmAnswer) {
                $Stato.Saltati++
                Scrivi-Log (L2 "SALTATO DALL'OPERATORE: $Titolo" "SKIPPED BY OPERATOR: $Titolo") 'skip'
                return $false
            }
            $Stato.Confermati++
            Scrivi-Log (L2 "CONFERMATO DALL'OPERATORE: $Titolo" "CONFIRMED BY OPERATOR: $Titolo") 'info'
            return $true
        }
        $Stato.Confermati++
        Scrivi-Log (L2 "ESEGUITO IN AUTOMATICO: $Titolo" "RUN AUTOMATICALLY: $Titolo") 'info'
        return $true
    }

    # ---------- Esecuzione comandi esterni con lettura dell'avanzamento ----------
    function Gestisci-Riga {
        param([string]$Riga)
        $r = $Riga.Replace("`0", '').Trim()
        if ($r.Length -lt 3) { return }
        if ($r -match '^[\-\\\|/\s]+$') { return }                 # spinner di winget
        if ($r -match '[\u2588\u2592\u2591]') { return }           # barre di download di winget
        $ms = [regex]::Matches($r, '(\d{1,3}(?:[.,]\d+)?)\s?%')
        if ($ms.Count -gt 0) {
            # Righe di avanzamento (DISM, SFC, chkdsk): aggiornano la barra, non il registro
            [double]$num = 0
            $val = $ms[$ms.Count - 1].Groups[1].Value.Replace(',', '.')
            if ([double]::TryParse($val, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$num) -and $num -le 100) {
                $sync.SubPerc = $num
            }
            return
        }
        Invia 'out' $r
    }

    function Esegui-Comando {
        param([string]$File, [string]$Argomenti, [System.Text.Encoding]$Codifica = $null)
        if ($null -eq $Codifica) { $Codifica = $OemEnc }
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $File
        $psi.Arguments = $Argomenti
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.StandardOutputEncoding = $Codifica
        $psi.StandardErrorEncoding = $Codifica
        $p = [System.Diagnostics.Process]::Start($psi)
        $erroriTask = $p.StandardError.ReadToEndAsync()
        $sb = New-Object System.Text.StringBuilder
        $reader = $p.StandardOutput
        while (($c = $reader.Read()) -ne -1) {
            $ch = [char]$c
            if ($ch -eq "`r" -or $ch -eq "`n") {
                if ($sb.Length -gt 0) { Gestisci-Riga $sb.ToString(); [void]$sb.Clear() }
            }
            else { [void]$sb.Append($ch) }
        }
        if ($sb.Length -gt 0) { Gestisci-Riga $sb.ToString() }
        $p.WaitForExit()
        $testoErr = $erroriTask.Result
        if ($testoErr) {
            foreach ($l in ($testoErr -split "`r?`n")) {
                $t = $l.Replace("`0", '').Trim()
                if ($t) { Invia 'warn' $t }
            }
        }
        return $p.ExitCode
    }

    function Valore-Pulito($v) {
        $t = "$v".Trim()
        if ($t -match '^[\s\(\)/,\-:%]*$' -or $t -match '^del\s*$' -or $t -eq '0 MT/s') { return $null }
        return ($t -replace '\s+del\s*$', '')
    }

    # ---------- Metriche (dal tuo script originale) ----------
    function Ottieni-MetricheSistema {
        $LiberoBytes = [double]0
        $TotaleBytes = [double]0
        try {
            $UnitaC = New-Object System.IO.DriveInfo -ArgumentList 'C'
            $LiberoBytes = [double]$UnitaC.AvailableFreeSpace
            $TotaleBytes = [double]$UnitaC.TotalSize
        }
        catch {
            $DiscoC = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'" -ErrorAction SilentlyContinue
            if ($DiscoC) {
                $LiberoBytes = [double]$DiscoC.FreeSpace
                $TotaleBytes = [double]$DiscoC.Size
            }
        }
        $Processi = (Get-Process -ErrorAction SilentlyContinue | Measure-Object).Count
        return [PSCustomObject]@{
            LiberoBytes = $LiberoBytes
            TotaleBytes = $TotaleBytes
            LiberoGB    = [math]::Round($LiberoBytes / 1GB, 2)
            TotaleGB    = [math]::Round($TotaleBytes / 1GB, 2)
            UsatoGB     = [math]::Round(($TotaleBytes - $LiberoBytes) / 1GB, 2)
            PercUsato   = [math]::Round((($TotaleBytes - $LiberoBytes) / [math]::Max([double]1, [double]$TotaleBytes)) * 100, 1)
            Processi    = $Processi
        }
    }

    function Ottieni-VolumiInterni {
        $Risultato = @()
        $DischiInt = @(Get-Disk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -notin @('USB', 'SD', 'MMC') })
        foreach ($disk in $DischiInt) {
            $Partizioni = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object { "$($_.DriveLetter)" -match '^[A-Za-z]$' })
            foreach ($part in $Partizioni) {
                $vol = Get-Volume -DriveLetter $part.DriveLetter -ErrorAction SilentlyContinue
                if ($vol -and $vol.Size -gt 0) {
                    $Risultato += [PSCustomObject]@{
                        Lettera   = "$($part.DriveLetter):"
                        Etichetta = $vol.FileSystemLabel
                        Disco     = $disk.FriendlyName
                        LiberoGB  = [math]::Round($vol.SizeRemaining / 1GB, 2)
                        TotaleGB  = [math]::Round($vol.Size / 1GB, 2)
                        PercUsato = [math]::Round((($vol.Size - $vol.SizeRemaining) / $vol.Size) * 100, 1)
                        Salute    = "$($vol.HealthStatus)"
                    }
                }
            }
        }
        return ($Risultato | Sort-Object -Property Lettera)
    }

    # ---------- Report HTML (dal tuo script originale) ----------
    function Genera-ReportGraficoHTML {
        param(
            [string]$PercorsoHtml, [string]$NomeAzienda, [string]$RiferimentoCliente, [string]$ModalitaTesto, [string]$NoteTecnico,
            [int]$Confermati, [int]$Saltati, [int]$Errori, [int]$DriverOk, [int]$DriverKo,
            $MetrichePrima, $MetricheDopo, $InfoHardware, [array]$Volumi, [array]$StartupApps, [array]$LogList, [array]$Hardware, [string]$Scorciatoie
        )

        $TotaleOp = [math]::Max(1, ($Confermati + $Saltati + $Errori))
        $PercConf = [math]::Round(($Confermati / $TotaleOp) * 100, 1)
        $PercSalt = [math]::Round(($Saltati / $TotaleOp) * 100, 1)
        $PercErr  = [math]::Round(($Errori / $TotaleOp) * 100, 1)

        $Circ = 502.65
        $DashConf = [math]::Round(($Confermati / $TotaleOp) * $Circ, 2)
        $DashSalt = [math]::Round(($Saltati / $TotaleOp) * $Circ, 2)
        $DashErr  = [math]::Round(($Errori / $TotaleOp) * $Circ, 2)
        $OffsetSalt = -$DashConf
        $OffsetErr  = -($DashConf + $DashSalt)

        $TotaleDrv = [math]::Max(1, ($DriverOk + $DriverKo))
        $DashDrvOk = [math]::Round(($DriverOk / $TotaleDrv) * $Circ, 2)
        $DashDrvKo = [math]::Round(($DriverKo / $TotaleDrv) * $Circ, 2)
        $OffsetDrvKo = -$DashDrvOk
        $PercDrvOk = if (($DriverOk + $DriverKo) -gt 0) { [math]::Round(($DriverOk / $TotaleDrv) * 100, 1) } else { 100 }
        $PercDrvKo = if (($DriverOk + $DriverKo) -gt 0) { [math]::Round(($DriverKo / $TotaleDrv) * 100, 1) } else { 0 }

        $SpazioRecuperatoBytes = [math]::Max([double]0, [double]($MetricheDopo.LiberoBytes - $MetrichePrima.LiberoBytes))
        $SpazioRecuperatoTesto = if ($SpazioRecuperatoBytes -ge 1GB) { "$([math]::Round($SpazioRecuperatoBytes / 1GB, 2)) GB" } else { "$([math]::Round($SpazioRecuperatoBytes / 1MB, 0)) MB" }

        $PunteggioSalute = 100
        if ($MetricheDopo.PercUsato -gt 90) { $PunteggioSalute -= 25 }
        elseif ($MetricheDopo.PercUsato -gt 80) { $PunteggioSalute -= 12 }
        foreach ($v in $Volumi) {
            if ($v.Lettera -ne 'C:' -and $v.PercUsato -gt 90) { $PunteggioSalute -= 10 }
            if ($v.Salute -and $v.Salute -ne 'Healthy') { $PunteggioSalute -= 15 }
        }
        if ($DriverKo -gt 0) { $PunteggioSalute -= [math]::Min(25, ($DriverKo * 5)) }
        if ($Errori -gt 0) { $PunteggioSalute -= [math]::Min(20, ($Errori * 5)) }
        if (-not $InfoHardware.DischiSani) { $PunteggioSalute -= 30 }
        if ($InfoHardware.RamGB -lt 8) { $PunteggioSalute -= 10 }
        # Avvisi di sicurezza (antivirus, firewall, aggiornamenti, attivazione): -5 ciascuno, max -20
        $NumAvvisi = 0
        foreach ($sez in $Hardware) { foreach ($g in $sez.Gruppi) { foreach ($k in $g.Righe.Keys) {
            if ($k -ne (L2 'Riavvio in sospeso' 'Pending restart') -and "$($g.Righe[$k])".StartsWith([string][char]0x26A0)) { $NumAvvisi++ }
        } } }
        if ($NumAvvisi -gt 0) { $PunteggioSalute -= [math]::Min(20, ($NumAvvisi * 5)) }
        $PunteggioSalute = [math]::Max(10, [math]::Min(100, $PunteggioSalute))

        $StatoSaluteLabel = if ($PunteggioSalute -ge 80) { (L2 "OTTIMO" "EXCELLENT") } elseif ($PunteggioSalute -ge 55) { (L2 "ATTENZIONE" "ATTENTION") } else { (L2 "INTERVENTO CONSIGLIATO" "ACTION RECOMMENDED") }
        $StatoSaluteColore = if ($PunteggioSalute -ge 80) { "#16a34a" } elseif ($PunteggioSalute -ge 55) { "#d97706" } else { "#dc2626" }

        $RigheStartup = if ($StartupApps.Count -gt 0) {
            foreach ($s in $StartupApps) {
                "<tr><td><strong>$([System.Net.WebUtility]::HtmlEncode($s.Name))</strong></td><td>$([System.Net.WebUtility]::HtmlEncode($s.Location))</td><td style='font-family:Consolas,monospace;font-size:12px;'>$([System.Net.WebUtility]::HtmlEncode($s.Command))</td></tr>"
            }
        }
        else { "<tr><td colspan='3'>$(L2 "Nessuna voce rilevata o elenco non disponibile." "No item detected or list unavailable.")</td></tr>" }

        $Avviso = [string][char]0x26A0
        $BloccoHw = foreach ($sez in $Hardware) {
            $gruppiHtml = foreach ($g in $sez.Gruppi) {
                $righeHtml = foreach ($k in $g.Righe.Keys) {
                    $v = Valore-Pulito $g.Righe[$k]
                    if (-not $v) { continue }
                    $cls = if ($v.StartsWith($Avviso) -or $v -match 'ATTENZIONE|GUASTO|Problema|mancante|WARNING|FAILED|Problem|Missing') { " class='warn'" } else { '' }
                    "<tr><th>$([System.Net.WebUtility]::HtmlEncode($k))</th><td$cls>$([System.Net.WebUtility]::HtmlEncode($v))</td></tr>"
                }
                "<div class='hw-dev'><div class='hw-name'>$([System.Net.WebUtility]::HtmlEncode($g.Nome))</div><table class='kv'>$($righeHtml -join '')</table></div>"
            }
            "<div class='hw-sec' style='border-top-color:$($sez.Colore)'><h3 style='color:$($sez.Colore)'>$([System.Net.WebUtility]::HtmlEncode($sez.Titolo))</h3>$($gruppiHtml -join '')</div>"
        }
        if (-not $BloccoHw) { $BloccoHw = "<p>$(L2 "Configurazione hardware non disponibile." "Hardware configuration unavailable.")</p>" }

        $PaletteSc = @('#2563eb', '#8b5cf6', '#10b981', '#f59e0b', '#ef4444', '#06b6d4', '#ec4899', '#16a34a')
        $ordSc = @(); $mapSc = @{}
        foreach ($riga in ($Scorciatoie -split "`n")) {
            $riga = $riga.Trim(); if (-not $riga) { continue }
            $pz = $riga -split '\|', 4
            if ($pz.Count -lt 4) { continue }
            if (-not $mapSc.ContainsKey($pz[0])) { $mapSc[$pz[0]] = @(); $ordSc += $pz[0] }
            $mapSc[$pz[0]] += , @($pz[1], $pz[2], $pz[3])
        }
        $iSc = 0
        $BloccoSc = foreach ($cat in $ordSc) {
            $colSc = $PaletteSc[$iSc % $PaletteSc.Count]; $iSc++
            $righeSc = foreach ($it in $mapSc[$cat]) {
                $badge = if ($it[2] -match '11' -and $it[2] -notmatch '10') { " <span class='w11'>Win 11</span>" } else { '' }
                "<tr><td><span class='kbd'>$([System.Net.WebUtility]::HtmlEncode($it[0]))</span></td><td>$([System.Net.WebUtility]::HtmlEncode($it[1]))$badge</td></tr>"
            }
            "<div class='sc-cat'><h3 style='border-left-color:$colSc'>$([System.Net.WebUtility]::HtmlEncode($cat))</h3><table class='sc'>$($righeSc -join '')</table></div>"
        }
        if (-not $BloccoSc) { $BloccoSc = '' }

        $RigheVolumi = if ($Volumi.Count -gt 0) {
            foreach ($v in $Volumi) {
                "<tr><td><strong>$($v.Lettera)</strong> $([System.Net.WebUtility]::HtmlEncode($v.Etichetta))</td><td>$([System.Net.WebUtility]::HtmlEncode($v.Disco))</td><td>$($v.LiberoGB) $(L2 "GB liberi su" "GB free of") $($v.TotaleGB) GB<div class='bar-bg'><div class='bar-fill' style='width:$($v.PercUsato)%'>$($v.PercUsato)%</div></div></td><td>$([System.Net.WebUtility]::HtmlEncode($v.Salute))</td></tr>"
            }
        }
        else { "<tr><td colspan='4'>$(L2 "Nessuna unita' interna rilevata." "No internal drive detected.")</td></tr>" }

        $RigheTabella = foreach ($v in $LogList) {
            $classe = if ($v -match "SISTEMATO|FATTO|DONE|FIXED|VERIFICA DRIVER: Tutti|DRIVER CHECK: All") { "ok" }
                      elseif ($v -match "SALTATO|SKIPPED") { "skip" }
                      elseif ($v -match "ERRORE|ANOMALIA|ERROR|ANOMALY") { "err" }
                      else { "info" }
            "<tr class='$classe'><td>$([System.Net.WebUtility]::HtmlEncode($v))</td></tr>"
        }

        $Html = @"
<!DOCTYPE html>
<html lang="$(L2 'it' 'en')">
<head>
<meta charset="UTF-8">
<title>$(L2 "Report Tecnico Manutenzione" "Technical Maintenance Report") - $env:COMPUTERNAME</title>
<style>
  body { font-family: 'Segoe UI', Arial, sans-serif; background: #f1f5f9; color: #1e293b; margin: 24px; }
  .header { background: linear-gradient(135deg, #0f172a, #1e3a8a); color: #fff; padding: 24px 28px; border-radius: 12px; margin-bottom: 22px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 16px; }
  .badge-mode { background: rgba(255,255,255,0.16); padding: 6px 12px; border-radius: 20px; font-size: 13px; font-weight: 600; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 20px; margin-bottom: 22px; }
  .card { background: #fff; padding: 20px; border-radius: 12px; box-shadow: 0 2px 10px rgba(0,0,0,0.06); margin-bottom: 20px; }
  h2 { margin-top: 0; font-size: 16px; color: #334155; border-bottom: 1px solid #e2e8f0; padding-bottom: 8px; }
  .chart-wrap { display: flex; align-items: center; gap: 18px; flex-wrap: wrap; }
  .legend { list-style: none; padding: 0; margin: 0; font-size: 14px; }
  .legend li { margin-bottom: 8px; display: flex; align-items: center; gap: 8px; }
  .dot { width: 12px; height: 12px; border-radius: 50%; display: inline-block; flex-shrink: 0; }
  .bar-bg { background: #e2e8f0; border-radius: 8px; height: 22px; overflow: hidden; margin: 8px 0 14px; }
  .bar-fill { background: #2563eb; height: 100%; color: #fff; font-size: 12px; font-weight: bold; line-height: 22px; text-align: center; }
  .bar-fill.after { background: #16a34a; }
  .kpi { font-size: 28px; font-weight: bold; color: #0f172a; margin: 6px 0; }
  .health-box { text-align: center; padding: 10px 0; }
  .health-score { font-size: 44px; font-weight: 800; color: $StatoSaluteColore; line-height: 1.1; }
  .health-pill { display: inline-block; margin-top: 8px; padding: 5px 14px; border-radius: 20px; background: $StatoSaluteColore; color: #fff; font-size: 12px; font-weight: bold; letter-spacing: 0.5px; }
  .hw-list { list-style: none; padding: 0; margin: 0; font-size: 14px; }
  .hw-list li { padding: 6px 0; border-bottom: 1px dashed #e2e8f0; display: flex; justify-content: space-between; gap: 12px; }
  table { width: 100%; border-collapse: collapse; background: #fff; }
  th { text-align: left; background: #f8fafc; padding: 10px 12px; border-bottom: 2px solid #cbd5e1; font-size: 13px; color: #334155; }
  td { padding: 9px 12px; border-bottom: 1px solid #e2e8f0; font-size: 13px; }
  table.log td { font-family: Consolas, monospace; }
  tr.ok td { border-left: 5px solid #16a34a; background: #f0fdf4; }
  tr.skip td { border-left: 5px solid #d97706; background: #fffbeb; }
  tr.err td { border-left: 5px solid #dc2626; background: #fef2f2; }
  tr.info td { border-left: 5px solid #2563eb; background: #f8fafc; }
  .notes { background: #fffbeb; border-left: 5px solid #f59e0b; padding: 14px 18px; border-radius: 8px; font-size: 14px; }
  .sc-grid { columns: 2 360px; column-gap: 22px; }
  .sc-cat { break-inside: avoid; margin-bottom: 16px; }
  .sc-cat h3 { font-size: 13px; text-transform: uppercase; letter-spacing: 0.5px; margin: 0 0 6px; border-left: 4px solid #2563eb; padding-left: 8px; color: #334155; }
  table.sc { width: 100%; }
  table.sc td { padding: 4px 6px; font-size: 12.5px; vertical-align: top; border-bottom: 1px solid #eef2f7; }
  table.sc td:first-child { width: 42%; white-space: nowrap; }
  .kbd { font-family: Consolas, monospace; font-weight: 700; color: #0f172a; background: #f1f5f9; border: 1px solid #cbd5e1; border-radius: 5px; padding: 1px 6px; font-size: 12px; }
  .w11 { font-size: 10px; font-weight: 700; color: #7c3aed; border: 1px solid #c4b5fd; border-radius: 4px; padding: 0 5px; margin-left: 4px; }
  .print-btn { background: rgba(255,255,255,0.18); color: #fff; border: 1px solid rgba(255,255,255,0.35); padding: 8px 16px; border-radius: 8px; font-size: 13px; font-weight: 600; cursor: pointer; margin-left: 10px; }
  .print-btn:hover { background: rgba(255,255,255,0.3); }
  .hw-grid { columns: 2 380px; column-gap: 20px; }
  .hw-sec { break-inside: avoid; background: #fff; border-radius: 12px; border-top: 4px solid #2563eb; padding: 14px 18px 8px; margin-bottom: 20px; box-shadow: 0 2px 10px rgba(0,0,0,0.06); }
  .hw-sec h3 { margin: 0 0 6px; font-size: 13px; text-transform: uppercase; letter-spacing: 0.6px; }
  .hw-dev { margin-bottom: 10px; }
  .hw-name { font-weight: 700; font-size: 14px; color: #0f172a; margin: 6px 0 4px; }
  table.kv th { width: 42%; background: none; border: none; padding: 3px 8px 3px 0; font-weight: normal; color: #64748b; vertical-align: top; }
  table.kv td { border: none; padding: 3px 0; font-size: 13px; }
  table.kv td.warn { color: #dc2626; font-weight: 700; }
  @media print {
    .print-btn { display: none; }
    body { background: #fff; margin: 0; }
    .card { box-shadow: none; border: 1px solid #cbd5e1; break-inside: avoid; }
    .header { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  }
</style>
</head>
<body>
  <div class="header">
    <div>
      <div style="font-size:13px;text-transform:uppercase;letter-spacing:1px;opacity:0.85;">$([System.Net.WebUtility]::HtmlEncode($NomeAzienda))</div>
      <h1 style="margin:4px 0 6px;font-size:22px;">$(L2 "Scheda Tecnica di Diagnosi e Manutenzione Windows" "Windows Diagnostics and Maintenance Technical Sheet")</h1>
      <div style="font-size:14px;opacity:0.9;">Computer: <strong>$env:COMPUTERNAME</strong> &bull; $(L2 "Rif. Cliente:" "Client ref.:") <strong>$([System.Net.WebUtility]::HtmlEncode($RiferimentoCliente))</strong> &bull; $(L2 "Data:" "Date:") <strong>$(Get-Date -Format "dd/MM/yyyy HH:mm")</strong></div>
    </div>
    <div><span class="badge-mode">$ModalitaTesto</span><button class="print-btn" onclick="window.print()">$(L2 "Stampa / Salva PDF" "Print / Save PDF")</button></div>
  </div>

  <div class="grid">
    <div class="card">
      <h2>$(L2 "Indice di Salute del Sistema" "System Health Index")</h2>
      <div class="health-box">
        <div class="health-score">$PunteggioSalute / 100</div>
        <div class="health-pill">$StatoSaluteLabel</div>
        <p style="font-size:13px;color:#64748b;margin-top:12px;">$(L2 "Calcolato su stato disco SMART, RAM, integrita' driver, spazio disponibile e protezione (antivirus, firewall, aggiornamenti)." "Based on SMART disk status, RAM, driver integrity, available space and protection (antivirus, firewall, updates).")</p>
      </div>
    </div>

    <div class="card">
      <h2>$(L2 "Confronto Spazio Disco C: (Prima vs Dopo)" "Disk C: Space Comparison (Before vs After)")</h2>
      <div class="kpi">+$SpazioRecuperatoTesto $(L2 "liberati" "freed")</div>
      <div style="font-size:13px;color:#475569;">$(L2 "Prima:" "Before:") <strong>$($MetrichePrima.LiberoGB) GB</strong> $(L2 "liberi" "free") ($($MetrichePrima.PercUsato)% $(L2 "usato" "used"))</div>
      <div class="bar-bg"><div class="bar-fill" style="width:$($MetrichePrima.PercUsato)%">$($MetrichePrima.PercUsato)%</div></div>
      <div style="font-size:13px;color:#475569;">$(L2 "Dopo:" "After:") <strong>$($MetricheDopo.LiberoGB) GB</strong> $(L2 "liberi" "free") ($($MetricheDopo.PercUsato)% $(L2 "usato" "used"))</div>
      <div class="bar-bg"><div class="bar-fill after" style="width:$($MetricheDopo.PercUsato)%">$($MetricheDopo.PercUsato)%</div></div>
    </div>

    <div class="card">
      <h2>$(L2 "Diagnostica Hardware e Sistema" "Hardware and System Diagnostics")</h2>
      <ul class="hw-list">
        <li><span>$(L2 "Sistema Operativo" "Operating System")</span><strong>$([System.Net.WebUtility]::HtmlEncode($InfoHardware.OS))</strong></li>
        <li><span>$(L2 "Processore" "Processor")</span><strong>$([System.Net.WebUtility]::HtmlEncode($InfoHardware.CPU))</strong></li>
        <li><span>$(L2 "Memoria RAM" "RAM Memory")</span><strong>$($InfoHardware.RamGB) GB</strong></li>
        <li><span>$(L2 "Dischi Interni" "Internal Disks")</span><strong>$([System.Net.WebUtility]::HtmlEncode($InfoHardware.DiscoModello))</strong></li>
        <li><span>$(L2 "Salute Disco (SMART)" "Disk Health (SMART)")</span><strong>$([System.Net.WebUtility]::HtmlEncode($InfoHardware.DiscoStato))</strong></li>
        <li><span>$(L2 "Processi Attivi (Prima / Dopo)" "Active Processes (Before / After)")</span><strong>$($MetrichePrima.Processi) / $($MetricheDopo.Processi)</strong></li>
      </ul>
    </div>
  </div>

  <div class="grid">
    <div class="card">
      <h2>$(L2 "Riepilogo Azioni Intervento" "Actions Summary")</h2>
      <div class="chart-wrap">
        <svg width="150" height="150" viewBox="0 0 200 200">
          <circle r="80" cx="100" cy="100" fill="transparent" stroke="#16a34a" stroke-width="34" stroke-dasharray="$DashConf $Circ" transform="rotate(-90 100 100)" />
          <circle r="80" cx="100" cy="100" fill="transparent" stroke="#f59e0b" stroke-width="34" stroke-dasharray="$DashSalt $Circ" stroke-dashoffset="$OffsetSalt" transform="rotate(-90 100 100)" />
          <circle r="80" cx="100" cy="100" fill="transparent" stroke="#dc2626" stroke-width="34" stroke-dasharray="$DashErr $Circ" stroke-dashoffset="$OffsetErr" transform="rotate(-90 100 100)" />
        </svg>
        <ul class="legend">
          <li><span class="dot" style="background:#16a34a"></span> $(L2 "Eseguite / Confermate:" "Performed / Confirmed:") <strong>$Confermati ($PercConf%)</strong></li>
          <li><span class="dot" style="background:#f59e0b"></span> $(L2 "Saltate dall'operatore:" "Skipped by operator:") <strong>$Saltati ($PercSalt%)</strong></li>
          <li><span class="dot" style="background:#dc2626"></span> $(L2 "Errori rilevati:" "Errors found:") <strong>$Errori ($PercErr%)</strong></li>
        </ul>
      </div>
    </div>

    <div class="card">
      <h2>$(L2 "Stato Dispositivi e Driver PnP" "Devices and PnP Drivers Status")</h2>
      <div class="chart-wrap">
        <svg width="150" height="150" viewBox="0 0 200 200">
          <circle r="80" cx="100" cy="100" fill="transparent" stroke="#16a34a" stroke-width="34" stroke-dasharray="$DashDrvOk $Circ" transform="rotate(-90 100 100)" />
          <circle r="80" cx="100" cy="100" fill="transparent" stroke="#dc2626" stroke-width="34" stroke-dasharray="$DashDrvKo $Circ" stroke-dashoffset="$OffsetDrvKo" transform="rotate(-90 100 100)" />
        </svg>
        <ul class="legend">
          <li><span class="dot" style="background:#16a34a"></span> $(L2 "Dispositivi OK:" "Devices OK:") <strong>$DriverOk ($PercDrvOk%)</strong></li>
          <li><span class="dot" style="background:#dc2626"></span> $(L2 "Con anomalie:" "With anomalies:") <strong>$DriverKo ($PercDrvKo%)</strong></li>
        </ul>
      </div>
    </div>
  </div>

  <div class="card" style="background:transparent;box-shadow:none;padding:0;">
    <h2 style="margin-bottom:14px;">$(L2 "Configurazione Completa del PC" "Full PC Configuration")</h2>
    <div class="hw-grid">
      $($BloccoHw -join "`n")
    </div>
  </div>

  <div class="card">
    <h2>$(L2 "Unita' Disco Interne (tutti i dischi)" "Internal Disk Drives (all disks)")</h2>
    <table>
      <thead><tr><th>$(L2 "Unita'" "Drive")</th><th>$(L2 "Disco fisico" "Physical disk")</th><th>$(L2 "Spazio" "Space")</th><th>$(L2 "Stato" "Status")</th></tr></thead>
      <tbody>
        $($RigheVolumi -join "`n")
      </tbody>
    </table>
  </div>

  <div class="card">
    <h2>$(L2 "Note e Raccomandazioni del Tecnico" "Technician Notes and Recommendations")</h2>
    <div class="notes">$([System.Net.WebUtility]::HtmlEncode($NoteTecnico))</div>
  </div>

  <div class="card">
    <h2>$(L2 "Programmi Rilevati in Avvio Automatico" "Programs Detected at Startup")</h2>
    <table>
      <thead><tr><th>$(L2 "Nome Applicazione" "Application Name")</th><th>$(L2 "Posizione" "Location")</th><th>$(L2 "Comando" "Command")</th></tr></thead>
      <tbody>
        $($RigheStartup -join "`n")
      </tbody>
    </table>
  </div>

  <div class="card">
    <h2>$(L2 "Cronologia Completa Operazioni" "Full Operations Log")</h2>
    <table class="log">
      $($RigheTabella -join "`n")
    </table>
  </div>

  <div class="card">
    <h2>$(L2 "Scorciatoie da tastiera - Windows 10 e 11" "Keyboard shortcuts - Windows 10 and 11")</h2>
    <div class="sc-grid">
      $($BloccoSc -join "`n")
    </div>
  </div>
</body>
</html>
"@
        $Html | Out-File -FilePath $PercorsoHtml -Encoding UTF8
    }

    # ==========================================================================
    #  AZIONI (una per ogni operazione selezionabile)
    # ==========================================================================
    $Azioni = @{}

    $Azioni['diag'] = {
        Imposta-Sub 15
        $TuttiDevice = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue)
        $DeviceDisabilitati = @($TuttiDevice | Where-Object { "$($_.Problem)" -eq 'CM_PROB_DISABLED' -or $_.ConfigManagerErrorCode -eq 22 })
        $IdDisabilitati = @($DeviceDisabilitati | ForEach-Object { $_.InstanceId })
        $ErroriDevice = @($TuttiDevice | Where-Object { $_.Status -ne 'OK' -and $IdDisabilitati -notcontains $_.InstanceId })
        $Stato.DriverKo = $ErroriDevice.Count
        $Stato.DriverOk = @($TuttiDevice | Where-Object { $_.Status -eq 'OK' }).Count
        foreach ($dd in $DeviceDisabilitati) {
            Scrivi-Log (L2 "INFO DISPOSITIVO DISABILITATO (scelta utente): $($dd.FriendlyName) | Classe: $($dd.Class)" "INFO DISABLED DEVICE (user choice): $($dd.FriendlyName) | Class: $($dd.Class)") 'info'
        }

        Imposta-Sub 55
        $DriverReport = @(Get-CimInstance Win32_PnPSignedDriver |
            Select-Object DeviceName, Manufacturer, DriverVersion, DriverDate, InfName |
            Sort-Object DeviceName)

        Imposta-Sub 85
        "=== DISPOSITIVI NON OK ===" | Out-File -FilePath $DriverFile -Encoding UTF8
        if ($Stato.DriverKo -gt 0) {
            $ErroriDevice | Format-Table Status, Class, FriendlyName, InstanceId -AutoSize | Out-String -Width 300 | Add-Content -Path $DriverFile -Encoding UTF8
            foreach ($d in $ErroriDevice) {
                Scrivi-Log (L2 "ANOMALIA DRIVER/DEVICE: $($d.FriendlyName) | Stato: $($d.Status) | Problema: $($d.Problem) | Classe: $($d.Class)" "ANOMALY DRIVER/DEVICE: $($d.FriendlyName) | Status: $($d.Status) | Problem: $($d.Problem) | Class: $($d.Class)") 'warn'
            }
        }
        else {
            "Nessun dispositivo collegato con errori." | Add-Content -Path $DriverFile -Encoding UTF8
            Scrivi-Log (L2 "VERIFICA DRIVER: Tutti i dispositivi collegati ($($Stato.DriverOk)) risultano in stato OK." "DRIVER CHECK: All connected devices ($($Stato.DriverOk)) are in OK state.") 'ok'
        }
        "`n=== ELENCO DRIVER INSTALLATI ===" | Add-Content -Path $DriverFile -Encoding UTF8
        $DriverReport | Format-Table -AutoSize | Out-String -Width 300 | Add-Content -Path $DriverFile -Encoding UTF8
        Imposta-Sub 100
        Scrivi-Log (L2 "FATTO: Censiti $($DriverReport.Count) driver. Dettaglio salvato in $DriverFile" "DONE: Catalogued $($DriverReport.Count) drivers. Details saved in $DriverFile") 'ok'
    }

    $Azioni['ripristino'] = {
        $SrKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
        $FreqPrima = (Get-ItemProperty -Path $SrKey -Name 'SystemRestorePointCreationFrequency' -ErrorAction SilentlyContinue).SystemRestorePointCreationFrequency
        try {
            Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue
            # Windows crea al massimo un punto ogni 24 ore: limite rimosso solo per questa operazione
            Set-ItemProperty -Path $SrKey -Name 'SystemRestorePointCreationFrequency' -Value 0 -Type DWord -ErrorAction SilentlyContinue
            Checkpoint-Computer -Description "prima dell'ottimizzazione" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
            Scrivi-Log (L2 "SISTEMATO/CREATO: Punto di ripristino 'prima dell'ottimizzazione' creato." "FIXED/CREATED: 'before optimization' restore point created.") 'ok'
        }
        catch {
            $Stato.Errori++
            Scrivi-Log (L2 "ERRORE punto di ripristino: $($_.Exception.Message)" "ERROR restore point: $($_.Exception.Message)") 'err'
        }
        finally {
            if ($null -eq $FreqPrima) {
                Remove-ItemProperty -Path $SrKey -Name 'SystemRestorePointCreationFrequency' -ErrorAction SilentlyContinue
            }
            else {
                Set-ItemProperty -Path $SrKey -Name 'SystemRestorePointCreationFrequency' -Value $FreqPrima -Type DWord -ErrorAction SilentlyContinue
            }
        }
    }

    $Azioni['chkdsk'] = {
        $Unita = @($VolumiPrima | ForEach-Object { $_.Lettera } | Where-Object { $_ })
        if ($Unita.Count -eq 0) { $Unita = @('C:') }
        $i = 0
        foreach ($u in $Unita) {
            $i++
            $sync.StepTitle = (L2 "Controllo file system - unità $u ($i di $($Unita.Count))" "File system check - drive $u ($i of $($Unita.Count))")
            Imposta-Sub 0
            $codice = Esegui-Comando 'chkdsk.exe' "$u /scan"
            if ($codice -eq 0) {
                Scrivi-Log (L2 "FATTO: chkdsk $u /scan completato, nessun problema (codice uscita: $codice)." "DONE: chkdsk $u /scan completed, no problems (exit code: $codice).") 'ok'
            }
            else {
                Scrivi-Log (L2 "ATTENZIONE: chkdsk $u /scan ha segnalato problemi (codice uscita: $codice). Valutare chkdsk $u /f al prossimo riavvio." "WARNING: chkdsk $u /scan reported problems (exit code: $codice). Consider chkdsk $u /f at next reboot.") 'warn'
            }
        }
    }

    $Azioni['dism'] = {
        Imposta-Sub 0
        $codice = Esegui-Comando 'dism.exe' '/Online /Cleanup-Image /RestoreHealth'
        if ($codice -eq 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: DISM RestoreHealth completato (codice uscita: 0)." "DONE/FIXED: DISM RestoreHealth completed (exit code: 0).") 'ok' }
        else { $Stato.Errori++; Scrivi-Log (L2 "ERRORE: DISM RestoreHealth terminato con codice $codice." "ERROR: DISM RestoreHealth ended with code $codice.") 'err' }
    }

    $Azioni['sfc'] = {
        Imposta-Sub 0
        # sfc scrive in UTF-16 quando l'output viene letto da un programma
        $codice = Esegui-Comando 'sfc.exe' '/scannow' -Codifica ([System.Text.Encoding]::Unicode)
        Scrivi-Log (L2 "FATTO/SISTEMATO: SFC scannow completato (codice uscita: $codice). Dettagli in C:\Windows\Logs\CBS\CBS.log" "DONE/FIXED: SFC scannow completed (exit code: $codice). Details in C:\Windows\Logs\CBS\CBS.log") 'ok'
    }

    $Azioni['winget'] = {
        $wg = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source
        if (-not $wg) {
            $wg = Get-ChildItem "$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe" -ErrorAction SilentlyContinue |
                Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName
        }
        if (-not $wg) {
            $Stato.Errori++
            Scrivi-Log (L2 "ERRORE: winget non trovato su questo PC (installare 'Programma di installazione app' dal Microsoft Store)." "ERROR: winget not found on this PC (install 'App Installer' from the Microsoft Store).") 'err'
            return
        }
        $codice = Esegui-Comando $wg 'upgrade --all --accept-source-agreements --accept-package-agreements' -Codifica ([System.Text.Encoding]::UTF8)
        if ($codice -eq 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: winget upgrade --all completato." "DONE/FIXED: winget upgrade --all completed.") 'ok' }
        else { Scrivi-Log (L2 "ATTENZIONE: winget ha terminato con codice $codice (alcuni pacchetti potrebbero non essersi aggiornati)." "WARNING: winget ended with code $codice (some packages may not have updated).") 'warn' }
    }

    $Azioni['mrt'] = {
        if ($cfg.Conferma) {
            $sync.StepTitle = (L2 "Scansione malware: completare la procedura nella finestra MRT" "Malware scan: complete the procedure in the MRT window")
            Start-Process -FilePath "mrt.exe" -Wait
            Scrivi-Log (L2 "FATTO: Eseguito e chiuso mrt.exe." "DONE: mrt.exe run and closed.") 'ok'
        }
        else {
            Start-Process -FilePath "mrt.exe" -ArgumentList "/Q" -Wait
            Scrivi-Log (L2 "FATTO: Eseguita scansione rapida silenziosa mrt.exe /Q (risultati in C:\Windows\debug\mrt.log)." "DONE: Silent quick scan mrt.exe /Q performed (results in C:\Windows\debug\mrt.log).") 'ok'
        }
    }

    $Azioni['temp'] = {
        $CartelleTemp = @($env:TEMP, "C:\Windows\Temp", "C:\Windows\Prefetch")
        $idx = 0
        foreach ($cartella in $CartelleTemp) {
            $idx++
            Imposta-Sub ([math]::Round(($idx / $CartelleTemp.Count) * 100))
            Invia 'out' "Pulizia $cartella ..."
            Get-ChildItem -Path $cartella -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
        Scrivi-Log (L2 "FATTO/SISTEMATO: Pulizia eseguita su %TEMP%, C:\Windows\Temp e C:\Windows\Prefetch." "DONE/FIXED: Cleanup performed on %TEMP%, C:\Windows\Temp and C:\Windows\Prefetch.") 'ok'
    }

    $Azioni['gpucache'] = {
        $GpuCachePaths = @(
            "$env:LOCALAPPDATA\NVIDIA\GLCache",
            "$env:LOCALAPPDATA\NVIDIA\DXCache",
            "$env:LOCALAPPDATA\D3DSCache",
            "$env:LOCALAPPDATA\AMD\DxCache",
            "$env:LOCALAPPDATA\AMD\GLCache"
        )
        $Svuotate = @()
        $idx = 0
        foreach ($p in $GpuCachePaths) {
            $idx++
            Imposta-Sub ([math]::Round(($idx / $GpuCachePaths.Count) * 100))
            if (Test-Path $p) {
                Get-ChildItem -Path $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                $Svuotate += $p
            }
        }
        if ($Svuotate.Count -gt 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Svuotate cache GPU: $($Svuotate -join '; ')" "DONE/FIXED: GPU caches cleared: $($Svuotate -join '; ')") 'ok' }
        else { Scrivi-Log (L2 "INFO: Nessuna cartella cache GPU nota trovata in %LOCALAPPDATA%." "INFO: No known GPU cache folder found in %LOCALAPPDATA%.") 'info' }
    }

    $Azioni['cleanmgr'] = {
        if ($cfg.Conferma) {
            $sync.StepTitle = (L2 "Pulizia disco: scegliere le categorie nella finestra di Windows" "Disk Cleanup: choose the categories in the Windows window")
            Start-Process -FilePath "cmd.exe" -ArgumentList '/c Cleanmgr /sageset:65535 & Cleanmgr /sagerun:65535' -Wait
            Scrivi-Log (L2 "FATTO/SISTEMATO: Pulizia Disco (sageset/sagerun 65535) completata." "DONE/FIXED: Disk Cleanup (sageset/sagerun 65535) completed.") 'ok'
        }
        else {
            Start-Process -FilePath "cleanmgr.exe" -ArgumentList "/d C: /verylowdisk" -Wait
            Scrivi-Log (L2 "FATTO/SISTEMATO: Pulizia Disco automatica (cleanmgr /verylowdisk) completata." "DONE/FIXED: Automatic Disk Cleanup (cleanmgr /verylowdisk) completed.") 'ok'
        }
    }

    $Azioni['eventlog'] = {
        $Registri = @("Application", "System", "Setup")
        $idx = 0
        foreach ($reg in $Registri) {
            $idx++
            Imposta-Sub ([math]::Round(($idx / $Registri.Count) * 100))
            $EvtxBackup = Join-Path -Path $RootDir -ChildPath "EventLog_$($reg)_$DataOraFile.evtx"
            & wevtutil.exe epl $reg $EvtxBackup
            if ($LASTEXITCODE -eq 0) {
                & wevtutil.exe cl $reg
                Scrivi-Log (L2 "FATTO/SISTEMATO: Registro $reg salvato in $EvtxBackup e svuotato." "DONE/FIXED: Log $reg saved in $EvtxBackup and cleared.") 'ok'
            }
            else {
                $Stato.Errori++
                Scrivi-Log (L2 "ERRORE: backup del registro $reg non riuscito, registro NON svuotato." "ERROR: backup of log $reg failed, log NOT cleared.") 'err'
            }
        }
    }

    $Azioni['cestino'] = {
        Imposta-Sub 40
        $prima = 0
        try { $prima = (Get-ChildItem 'C:\$Recycle.Bin' -Force -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum } catch { }
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
        Imposta-Sub 100
        $mb = [math]::Round($prima / 1MB, 0)
        Scrivi-Log (L2 "FATTO/SISTEMATO: Cestino svuotato su tutte le unità (circa $mb MB)." "DONE/FIXED: Recycle Bin emptied on all drives (about $mb MB).") 'ok'
    }

    $Azioni['browser'] = {
        # Solo cartelle di CACHE: password, cronologia e cookie restano intatti
        $Base = @{
            'Google Chrome' = "$env:LOCALAPPDATA\Google\Chrome\User Data"
            'Microsoft Edge' = "$env:LOCALAPPDATA\Microsoft\Edge\User Data"
        }
        $Svuotati = @()
        $idx = 0
        $tot = $Base.Count + 1
        foreach ($nome in $Base.Keys) {
            $idx++
            Imposta-Sub ([math]::Round(($idx / $tot) * 100))
            $radice = $Base[$nome]
            if (-not (Test-Path $radice)) { continue }
            $profili = @(Get-ChildItem -Path $radice -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' })
            $svuotatoQ = $false
            foreach ($pr in $profili) {
                foreach ($sotto in @('Cache\Cache_Data', 'Cache', 'Code Cache', 'GPUCache', 'Service Worker\CacheStorage')) {
                    $c = Join-Path $pr.FullName $sotto
                    if (Test-Path $c) {
                        Get-ChildItem -Path $c -Force -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                        $svuotatoQ = $true
                    }
                }
            }
            if ($svuotatoQ) { $Svuotati += $nome }
        }
        # Firefox: cartella cache2 in ogni profilo
        Imposta-Sub 95
        $ffBase = "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"
        if (Test-Path $ffBase) {
            $svuotatoFF = $false
            foreach ($pr in @(Get-ChildItem -Path $ffBase -Directory -ErrorAction SilentlyContinue)) {
                $c = Join-Path $pr.FullName 'cache2'
                if (Test-Path $c) {
                    Get-ChildItem -Path $c -Force -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                    $svuotatoFF = $true
                }
            }
            if ($svuotatoFF) { $Svuotati += 'Mozilla Firefox' }
        }
        Imposta-Sub 100
        if ($Svuotati.Count -gt 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Cache browser svuotata ($($Svuotati -join ', ')). Accessi e password mantenuti." "DONE/FIXED: Browser cache cleared ($($Svuotati -join ', ')). Logins and passwords kept.") 'ok' }
        else { Scrivi-Log (L2 "INFO: Nessun browser noto trovato (o cache già vuota)." "INFO: No known browser found (or cache already empty).") 'info' }
    }

    $Azioni['updatecache'] = {
        $serv = @('wuauserv', 'bits', 'cryptsvc')
        Imposta-Sub 15
        foreach ($sv in $serv) { Stop-Service -Name $sv -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 2
        Imposta-Sub 50
        foreach ($cartella in @('C:\Windows\SoftwareDistribution\Download', 'C:\Windows\System32\catroot2')) {
            if (Test-Path $cartella) {
                Get-ChildItem -Path $cartella -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        Imposta-Sub 85
        foreach ($sv in $serv) { Start-Service -Name $sv -ErrorAction SilentlyContinue }
        Imposta-Sub 100
        Scrivi-Log (L2 "FATTO/SISTEMATO: Cache di Windows Update svuotata (SoftwareDistribution e catroot2) e servizi riavviati." "DONE/FIXED: Windows Update cache cleared (SoftwareDistribution and catroot2) and services restarted.") 'ok'
    }

    $Azioni['optimize'] = {
        $fisici = @{}
        foreach ($pd in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) { $fisici["$($pd.DeviceId)"] = "$($pd.MediaType)|$($pd.BusType)" }
        $dischiInt = @(Get-Disk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -notin @('USB', 'SD', 'MMC') })
        $fatti = @()
        foreach ($disk in $dischiInt) {
            $info = $fisici["$($disk.Number)"]
            $media = ("$info" -split '\|')[0]
            $bus = ("$info" -split '\|')[1]
            $ssd = ($media -eq 'SSD' -or $bus -eq 'NVMe')
            $hdd = ($media -eq 'HDD' -or $media -eq 'Unspecified' -and $bus -ne 'NVMe')
            $parts = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object { "$($_.DriveLetter)" -match '^[A-Za-z]$' })
            foreach ($part in $parts) {
                $u = "$($part.DriveLetter)"
                try {
                    if ($ssd) {
                        $sync.StepTitle = (L2 "Ottimizza dischi: TRIM su ${u}: (SSD)" "Optimize drives: TRIM on ${u}: (SSD)")
                        Imposta-Sub 50
                        Optimize-Volume -DriveLetter $u -ReTrim -ErrorAction Stop
                        $fatti += "${u}: TRIM (SSD)"
                    }
                    elseif ($media -eq 'HDD') {
                        $sync.StepTitle = (L2 "Ottimizza dischi: deframmentazione ${u}: (HDD, può essere lunga)" "Optimize drives: defragmentation ${u}: (HDD, may take a while)")
                        Imposta-Sub -1
                        Optimize-Volume -DriveLetter $u -Defrag -ErrorAction Stop
                        $fatti += "${u}: deframmentazione (HDD)"
                    }
                    else {
                        Scrivi-Log (L2 "INFO: Unità ${u}: tipo disco sconosciuto, ottimizzazione saltata per sicurezza." "INFO: Drive ${u}: unknown disk type, optimization skipped for safety.") 'info'
                    }
                }
                catch {
                    Scrivi-Log (L2 "ATTENZIONE: ottimizzazione ${u}: non riuscita: $($_.Exception.Message)" "WARNING: optimization ${u}: failed: $($_.Exception.Message)") 'warn'
                }
            }
        }
        if ($fatti.Count -gt 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Dischi ottimizzati -> $($fatti -join '; ')." "DONE/FIXED: Drives optimized -> $($fatti -join '; ').") 'ok' }
        else { Scrivi-Log (L2 "INFO: Nessun disco idoneo all'ottimizzazione." "INFO: No disk eligible for optimization.") 'info' }
    }

    $Azioni['resetrete'] = {
        Imposta-Sub 20
        $o1 = Esegui-Comando 'ipconfig.exe' '/flushdns'
        Imposta-Sub 45
        Esegui-Comando 'ipconfig.exe' '/registerdns' | Out-Null
        Imposta-Sub 65
        Esegui-Comando 'netsh.exe' 'winsock reset' | Out-Null
        Imposta-Sub 85
        Esegui-Comando 'netsh.exe' 'int ip reset' | Out-Null
        Imposta-Sub 100
        Scrivi-Log (L2 "FATTO/SISTEMATO: Reset rete eseguito (DNS svuotato, Winsock e IP azzerati). Riavviare il PC per completare." "DONE/FIXED: Network reset performed (DNS flushed, Winsock and IP reset). Restart the PC to complete.") 'ok'
    }

    $Azioni['driverstore'] = {
        Imposta-Sub 30
        $file = Join-Path $RootDir "DriverStore_Report_$DataOraFile.txt"
        $o = & pnputil.exe /enum-drivers 2>&1
        Imposta-Sub 80
        $o | Out-File -FilePath $file -Encoding UTF8
        $n = @([regex]::Matches(($o -join "`n"), 'oem\d+\.inf')).Count
        Imposta-Sub 100
        Scrivi-Log (L2 "FATTO: Elencati $n pacchetti driver di terze parti nel DriverStore. Dettaglio in $file (rimozione manuale con pnputil /delete-driver)." "DONE: Listed $n third-party driver packages in the DriverStore. Details in $file (manual removal with pnputil /delete-driver).") 'ok'
    }

    $Azioni['ultimateperf'] = {
        Imposta-Sub 40
        $g = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
        Esegui-Comando 'powercfg.exe' "-duplicatescheme $g" | Out-Null
        Imposta-Sub 80
        $c = Esegui-Comando 'powercfg.exe' "/setactive $g"
        Imposta-Sub 100
        if ($c -eq 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Piano 'Prestazioni eccellenti' reso disponibile e attivato." "DONE/FIXED: 'Ultimate Performance' plan enabled and activated.") 'ok' }
        else { Scrivi-Log (L2 "FATTO: Piano 'Prestazioni eccellenti' reso disponibile (selezionabile dalle Opzioni risparmio energia)." "DONE: 'Ultimate Performance' plan enabled (selectable from Power Options).") 'ok' }
    }

    $Azioni['vbs'] = {
        $dg = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'
        $prima = (Get-ItemProperty -Path $dg -Name 'EnableVirtualizationBasedSecurity' -ErrorAction SilentlyContinue).EnableVirtualizationBasedSecurity
        Registra-Backup "Registro $dg\EnableVirtualizationBasedSecurity valore precedente: '$prima' (per riattivare: impostare 1 o rimuovere la voce)"
        if (-not (Test-Path $dg)) { New-Item -Path $dg -Force | Out-Null }
        Set-ItemProperty -Path $dg -Name 'EnableVirtualizationBasedSecurity' -Value 0 -Type DWord
        Scrivi-Log (L2 "FATTO/SISTEMATO: VBS / Integrita' memoria disattivata (EnableVirtualizationBasedSecurity = 0). Riavviare il PC per applicare." "DONE/FIXED: VBS / Memory Integrity disabled (EnableVirtualizationBasedSecurity = 0). Restart the PC to apply.") 'ok'
    }

    $Azioni['winsxs'] = {
        Imposta-Sub 0
        $c = Esegui-Comando 'Dism.exe' '/online /Cleanup-Image /StartComponentCleanup /ResetBase'
        if ($c -eq 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Component Store (WinSxS) compattato e backup delle vecchie build rimossi (/ResetBase)." "DONE/FIXED: Component Store (WinSxS) compacted and old build backups removed (/ResetBase).") 'ok' }
        else { $Stato.Errori++; Scrivi-Log (L2 "ERRORE: pulizia WinSxS terminata con codice $c." "ERROR: WinSxS cleanup ended with code $c.") 'err' }
    }

    $Azioni['compactos'] = {
        Imposta-Sub 0
        $c = Esegui-Comando 'compact.exe' '/compactos:always'
        Scrivi-Log (L2 "FATTO/SISTEMATO: Compressione CompactOS applicata (codice uscita: $c). Reversibile con 'compact /compactos:never'." "DONE/FIXED: CompactOS compression applied (exit code: $c). Reversible with 'compact /compactos:never'.") 'ok'
    }

    $Azioni['godmode'] = {
        $desk = [Environment]::GetFolderPath('Desktop')
        $path = Join-Path $desk 'GodMode.{ED7BA470-8E54-465E-825C-99712043E01C}'
        if (-not (Test-Path $path)) { New-Item -ItemType Directory -Path $path -ErrorAction SilentlyContinue | Out-Null }
        Scrivi-Log (L2 "FATTO: Creata sul Desktop la cartella 'GodMode' con oltre 200 impostazioni di Windows." "DONE: 'GodMode' folder created on the Desktop with 200+ Windows settings.") 'ok'
    }

    $Azioni['removeclipchamp'] = {
        Imposta-Sub 30
        $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like '*Clipchamp*' })
        foreach ($pk in $prov) {
            Registra-Backup "App rimossa dall'immagine di sistema: $($pk.DisplayName) (reinstallabile dal Microsoft Store)"
            Remove-AppxProvisionedPackage -Online -PackageName $pk.PackageName -ErrorAction SilentlyContinue | Out-Null
        }
        Imposta-Sub 70
        Get-AppxPackage -AllUsers '*Clipchamp*' -ErrorAction SilentlyContinue | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Imposta-Sub 100
        if ($prov.Count -gt 0) { Scrivi-Log (L2 "FATTO/SISTEMATO: Clipchamp rimossa dall'immagine di sistema e dagli utenti." "DONE/FIXED: Clipchamp removed from the system image and from users.") 'ok' }
        else { Scrivi-Log (L2 "INFO: Clipchamp non presente tra le app di provisioning." "INFO: Clipchamp not present among provisioned apps.") 'info' }
    }

    $Azioni['qos'] = {
        $QosPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched"
        $valPrima = (Get-ItemProperty -Path $QosPath -Name "NonBestEffortLimit" -ErrorAction SilentlyContinue).NonBestEffortLimit
        Registra-Backup "Registro $QosPath\NonBestEffortLimit valore precedente: '$valPrima'"
        if (-not (Test-Path $QosPath)) { New-Item -Path $QosPath -Force | Out-Null }
        Set-ItemProperty -Path $QosPath -Name "NonBestEffortLimit" -Value 0 -Type DWord
        Scrivi-Log (L2 "FATTO/SISTEMATO: Impostato NonBestEffortLimit = 0 in $QosPath." "DONE/FIXED: Set NonBestEffortLimit = 0 in $QosPath.") 'ok'
    }

    $Azioni['appraiser'] = {
        $taskObj = Get-ScheduledTask -TaskPath "\Microsoft\Windows\Application Experience\" -TaskName "Microsoft Compatibility Appraiser" -ErrorAction SilentlyContinue
        if ($taskObj) {
            Registra-Backup "Attivita' pianificata 'Microsoft Compatibility Appraiser' stato precedente: $($taskObj.State)"
            Disable-ScheduledTask -TaskPath "\Microsoft\Windows\Application Experience\" -TaskName "Microsoft Compatibility Appraiser" -ErrorAction SilentlyContinue | Out-Null
            Scrivi-Log (L2 "FATTO/SISTEMATO: Disabilitata attivita' Microsoft Compatibility Appraiser." "DONE/FIXED: Microsoft Compatibility Appraiser task disabled.") 'ok'
        }
        else { Scrivi-Log (L2 "INFO: Attivita' Microsoft Compatibility Appraiser non trovata." "INFO: Microsoft Compatibility Appraiser task not found.") 'info' }
    }

    $Azioni['servizi'] = {
        $ServiziDaDisabilitare = @("SysMain", "lfsvc", "TermService", "MapsBroker", "RemoteRegistry")
        $Modificati = @()
        $idx = 0
        foreach ($svc in $ServiziDaDisabilitare) {
            $idx++
            Imposta-Sub ([math]::Round(($idx / $ServiziDaDisabilitare.Count) * 100))
            $obj = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($obj) {
                Registra-Backup "Servizio $svc ($($obj.DisplayName)) -> StartType precedente: $($obj.StartType), Status precedente: $($obj.Status)"
                Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
                Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
                $Modificati += $svc
            }
        }
        Scrivi-Log (L2 "FATTO/SISTEMATO: Servizi disabilitati: $($Modificati -join ', ')." "DONE/FIXED: Services disabled: $($Modificati -join ', ').") 'ok'
    }

    $Azioni['dodownload'] = {
        $DoPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"
        $valDoPrima = (Get-ItemProperty -Path $DoPath -Name "DODownloadMode" -ErrorAction SilentlyContinue).DODownloadMode
        Registra-Backup "Registro $DoPath\DODownloadMode valore precedente: '$valDoPrima'"
        if (-not (Test-Path $DoPath)) { New-Item -Path $DoPath -Force | Out-Null }
        Set-ItemProperty -Path $DoPath -Name "DODownloadMode" -Value 0 -Type DWord
        Scrivi-Log (L2 "FATTO/SISTEMATO: Impostato DODownloadMode = 0 per Ottimizzazione recapito." "DONE/FIXED: Set DODownloadMode = 0 for Delivery Optimization.") 'ok'
    }

    $Azioni['recall'] = {
        Imposta-Sub 0
        $codice = Esegui-Comando 'dism.exe' '/Online /Disable-Feature /FeatureName:Recall /NoRestart'
        if ($codice -eq 0 -or $codice -eq 3010) { Scrivi-Log (L2 "FATTO/SISTEMATO: Funzionalità Recall disattivata (codice uscita: $codice)." "DONE/FIXED: Recall feature disabled (exit code: $codice).") 'ok' }
        else { Scrivi-Log (L2 "INFO: Recall non presente su questo PC o già disattivato (codice uscita: $codice)." "INFO: Recall not present on this PC or already disabled (exit code: $codice).") 'info' }
    }

    $Azioni['powercfg'] = {
        $sync.StepTitle = (L2 "Opzioni risparmio energia: chiudere la finestra per continuare" "Power options: close the window to continue")
        Start-Process -FilePath "powercfg.cpl" -Wait
        Scrivi-Log (L2 "FATTO: Aperta e chiusa finestra powercfg.cpl." "DONE: powercfg.cpl window opened and closed.") 'ok'
    }

    $Azioni['perf'] = {
        $sync.StepTitle = (L2 "Effetti visivi: chiudere la finestra per continuare" "Visual effects: close the window to continue")
        Start-Process -FilePath "SystemPropertiesPerformance.exe" -Wait
        Scrivi-Log (L2 "FATTO: Aperta e chiusa finestra SystemPropertiesPerformance.exe." "DONE: SystemPropertiesPerformance.exe window opened and closed.") 'ok'
    }

    $Azioni['msconfig'] = {
        $sync.StepTitle = (L2 "msconfig: chiudere la finestra per continuare" "msconfig: close the window to continue")
        Start-Process -FilePath "msconfig.exe" -Wait
        Scrivi-Log (L2 "FATTO: Aperta e chiusa finestra msconfig.exe." "DONE: msconfig.exe window opened and closed.") 'ok'
    }

    $Azioni['debloat1'] = {
        $sync.StepTitle = (L2 "Windows10Debloater: completare la procedura nella finestra separata" "Windows10Debloater: complete the procedure in the separate window")
        $p = Start-Process -FilePath powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -Command "iwr -useb https://git.io/debloat | iex"' -Wait -PassThru
        if ($p.ExitCode -eq 0) { Scrivi-Log (L2 "FATTO: Eseguito script remoto git.io/debloat." "DONE: Remote script git.io/debloat executed.") 'ok' }
        else { $Stato.Errori++; Scrivi-Log (L2 "ERRORE script git.io/debloat (codice uscita: $($p.ExitCode))." "ERROR script git.io/debloat (exit code: $($p.ExitCode)).") 'err' }
    }

    $Azioni['debloat2'] = {
        $sync.StepTitle = (L2 "Win11Debloat: completare la procedura nella finestra separata" "Win11Debloat: complete the procedure in the separate window")
        $p = Start-Process -FilePath powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((irm https://debloat.raphi.re/)))"' -Wait -PassThru
        if ($p.ExitCode -eq 0) { Scrivi-Log (L2 "FATTO: Eseguito script remoto debloat.raphi.re." "DONE: Remote script debloat.raphi.re executed.") 'ok' }
        else { $Stato.Errori++; Scrivi-Log (L2 "ERRORE script debloat.raphi.re (codice uscita: $($p.ExitCode))." "ERROR script debloat.raphi.re (exit code: $($p.ExitCode)).") 'err' }
    }

    # ==========================================================================
    #  ESECUZIONE
    # ==========================================================================
    try {
        $EsecuzioneTesto = if ($cfg.Conferma) { (L2 "MANUALE" "MANUAL") } else { (L2 "AUTOMATICA" "AUTOMATIC") }
        $ModalitaTesto = if ($cfg.SoloDiagnosi) { (L2 "MODALITA' SOLO DIAGNOSI" "DIAGNOSTICS ONLY MODE") } else { (L2 "MANUTENZIONE E OTTIMIZZAZIONE - ESECUZIONE $EsecuzioneTesto" "MAINTENANCE AND OPTIMIZATION - $EsecuzioneTesto RUN") }

        (L2 "=== LOG DI MANUTENZIONE E OTTIMIZZAZIONE WINDOWS ===" "=== WINDOWS MAINTENANCE AND OPTIMIZATION LOG ===") | Out-File -FilePath $LogPath -Encoding UTF8
        Scrivi-Log (L2 "Azienda/Tecnico: $($cfg.Azienda) | Cliente/PC: $($cfg.Cliente) ($env:COMPUTERNAME)" "Company/Technician: $($cfg.Azienda) | Client/PC: $($cfg.Cliente) ($env:COMPUTERNAME)") 'step'
        Scrivi-Log (L2 "Modalita' selezionata: $ModalitaTesto" "Selected mode: $ModalitaTesto") 'info'

        # Snapshot iniziale
        $sync.StepTitle = (L2 "Rilevamento parametri iniziali del sistema..." "Reading initial system parameters...")
        $MetrichePrima = Ottieni-MetricheSistema
        $OsObj = Get-CimInstance Win32_OperatingSystem
        $CpuObj = Get-CimInstance Win32_Processor | Select-Object -First 1
        $CsObj = Get-CimInstance Win32_ComputerSystem
        $RamGB = [math]::Round($CsObj.TotalPhysicalMemory / 1GB, 1)

        $DischiInterni = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -notin @('USB', 'SD', 'MMC') } | Sort-Object -Property DeviceId)
        if ($DischiInterni.Count -gt 0) {
            $DiscoModello = ($DischiInterni | ForEach-Object { "$($_.FriendlyName) $([math]::Round($_.Size / 1GB)) GB ($($_.MediaType))" }) -join ' + '
            $DiscoStato = ($DischiInterni | ForEach-Object { "$($_.HealthStatus) / $($_.OperationalStatus)" }) -join ' + '
            $DischiSani = (@($DischiInterni | Where-Object { $_.HealthStatus -ne 'Healthy' }).Count -eq 0)
        }
        else { $DiscoModello = (L2 "Non rilevato" "Not detected"); $DiscoStato = (L2 "N/D" "N/A"); $DischiSani = $false }

        $InfoHardware = [PSCustomObject]@{
            OS = "$($OsObj.Caption) ($($OsObj.Version))"; CPU = $CpuObj.Name.Trim(); RamGB = $RamGB
            DiscoModello = $DiscoModello; DiscoStato = $DiscoStato; DischiSani = $DischiSani
        }
        $StartupApps = @(Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | Select-Object Name, Location, Command)
        $VolumiPrima = @(Ottieni-VolumiInterni)

        Scrivi-Log (L2 "SNAPSHOT INIZIALE -> OS: $($InfoHardware.OS) | RAM: $RamGB GB | Disco: $DiscoModello ($DiscoStato)" "INITIAL SNAPSHOT -> OS: $($InfoHardware.OS) | RAM: $RamGB GB | Disk: $DiscoModello ($DiscoStato)") 'info'
        Scrivi-Log (L2 "SNAPSHOT INIZIALE -> Spazio libero C: $($MetrichePrima.LiberoGB) GB su $($MetrichePrima.TotaleGB) GB | Processi attivi: $($MetrichePrima.Processi) | Voci avvio: $($StartupApps.Count)" "INITIAL SNAPSHOT -> Free space C: $($MetrichePrima.LiberoGB) GB of $($MetrichePrima.TotaleGB) GB | Active processes: $($MetrichePrima.Processi) | Startup items: $($StartupApps.Count)") 'info'
        foreach ($v in $VolumiPrima) {
            Scrivi-Log (L2 "SNAPSHOT INIZIALE -> Unita' $($v.Lettera) [$($v.Etichetta)] su $($v.Disco): $($v.LiberoGB) GB liberi su $($v.TotaleGB) GB ($($v.PercUsato)% usato) | Stato: $($v.Salute)" "INITIAL SNAPSHOT -> Drive $($v.Lettera) [$($v.Etichetta)] on $($v.Disco): $($v.LiberoGB) GB free of $($v.TotaleGB) GB ($($v.PercUsato)% used) | Status: $($v.Salute)") 'info'
        }

        # Operazioni selezionate
        $sync.TotalSteps = $cfg.Selezionati.Count
        foreach ($id in $cfg.Selezionati) {
            if ($sync.Cancel) {
                Scrivi-Log (L2 "INTERROTTO DALL'OPERATORE: le operazioni rimanenti non sono state eseguite." "STOPPED BY OPERATOR: the remaining operations were not performed.") 'warn'
                break
            }
            if (-not (Inizia-Passo $cfg.Nomi[$id])) { continue }
            try { & $Azioni[$id] }
            catch {
                $Stato.Errori++
                Scrivi-Log (L2 "ERRORE in '$($cfg.Nomi[$id])': $($_.Exception.Message)" "ERROR in '$($cfg.Nomi[$id])': $($_.Exception.Message)") 'err'
            }
        }

        # Snapshot finale, backup e report
        $sync.StepTitle = (L2 "Calcolo metriche finali e generazione report..." "Computing final metrics and generating report...")
        $sync.SubPerc = -1
        $MetricheDopo = Ottieni-MetricheSistema
        $SpazioDiff = [math]::Round([math]::Max([double]0, [double]($MetricheDopo.LiberoBytes - $MetrichePrima.LiberoBytes)) / 1MB, 1)
        Scrivi-Log (L2 "SNAPSHOT FINALE -> Spazio libero C: $($MetricheDopo.LiberoGB) GB (Recuperati: $SpazioDiff MB) | Processi attivi: $($MetricheDopo.Processi)" "FINAL SNAPSHOT -> Free space C: $($MetricheDopo.LiberoGB) GB (Recovered: $SpazioDiff MB) | Active processes: $($MetricheDopo.Processi)") 'step'
        $VolumiDopo = @(Ottieni-VolumiInterni)
        $sync.StepTitle = (L2 "Rilevamento configurazione hardware completa..." "Detecting full hardware configuration...")
        $HardwareDati = @()
        try { $HardwareDati = @(& ([scriptblock]::Create($cfg.HardwareScript)) | Where-Object { $_.PSObject.Properties['Gruppi'] }) }
        catch { Scrivi-Log (L2 "ATTENZIONE: rilevamento configurazione hardware non riuscito: $($_.Exception.Message)" "WARNING: hardware configuration detection failed: $($_.Exception.Message)") 'warn' }
        foreach ($sez in $HardwareDati) {
            foreach ($g in $sez.Gruppi) {
                foreach ($k in $g.Righe.Keys) {
                    $v = Valore-Pulito $g.Righe[$k]
                    if ($v -and $v.StartsWith([string][char]0x26A0)) { Scrivi-Log (L2 "ANOMALIA $($sez.Titolo.ToUpper()): $($g.Nome) - $k`: $($v.Substring(2))" "ANOMALY $($sez.Titolo.ToUpper()): $($g.Nome) - $k`: $($v.Substring(2))") 'warn' }
                }
            }
        }
        $sync.StepTitle = (L2 "Calcolo metriche finali e generazione report..." "Computing final metrics and generating report...")
        foreach ($v in $VolumiDopo) {
            Scrivi-Log (L2 "SNAPSHOT FINALE -> Unita' $($v.Lettera) [$($v.Etichetta)]: $($v.LiberoGB) GB liberi su $($v.TotaleGB) GB ($($v.PercUsato)% usato) | Stato: $($v.Salute)" "FINAL SNAPSHOT -> Drive $($v.Lettera) [$($v.Etichetta)]: $($v.LiberoGB) GB free of $($v.TotaleGB) GB ($($v.PercUsato)% used) | Status: $($v.Salute)") 'info'
        }

        if ($ModificheBackup.Count -gt 0) {
            (L2 "=== BACKUP STATO PRECEDENTE SERVIZI E REGISTRO ($DataOraFile) ===" "=== PREVIOUS STATE BACKUP OF SERVICES AND REGISTRY ($DataOraFile) ===") | Out-File -FilePath $BackupPath -Encoding UTF8
            $ModificheBackup | Out-File -FilePath $BackupPath -Append -Encoding UTF8
            Scrivi-Log (L2 "BACKUP: Salvato stato precedente delle impostazioni modificate in $BackupPath" "BACKUP: Previous state of changed settings saved in $BackupPath") 'ok'
        }

        $NoteTecnico = $cfg.Nota
        if ([string]::IsNullOrWhiteSpace($NoteTecnico)) {
            $NoteTecnico = (L2 "Controllo diagnostico e manutenzione completati regolarmente. Si consiglia il riavvio del sistema per rendere effettive tutte le ottimizzazioni." "Diagnostics and maintenance completed successfully. A system restart is recommended to apply all optimizations.")
        }
        Scrivi-Log (L2 "=== FINE SESSIONE ===" "=== END OF SESSION ===") 'step'

        Genera-ReportGraficoHTML -PercorsoHtml $HtmlPath -NomeAzienda $cfg.Azienda -RiferimentoCliente $cfg.Cliente `
            -ModalitaTesto $ModalitaTesto -NoteTecnico $NoteTecnico `
            -Confermati $Stato.Confermati -Saltati $Stato.Saltati -Errori $Stato.Errori `
            -DriverOk $Stato.DriverOk -DriverKo $Stato.DriverKo `
            -MetrichePrima $MetrichePrima -MetricheDopo $MetricheDopo -InfoHardware $InfoHardware `
            -Volumi $VolumiDopo -StartupApps $StartupApps -LogList $VociLog -Hardware $HardwareDati -Scorciatoie $cfg.Scorciatoie

        $sync.HtmlPath = $HtmlPath
        $sync.Riepilogo = (L2 "Eseguite: $($Stato.Confermati)   ·   Saltate: $($Stato.Saltati)   ·   Errori: $($Stato.Errori)   ·   Spazio recuperato su C: $SpazioDiff MB" "Performed: $($Stato.Confermati)   ·   Skipped: $($Stato.Saltati)   ·   Errors: $($Stato.Errori)   ·   Space recovered on C: $SpazioDiff MB")
    }
    catch {
        Invia 'err' (L2 "ERRORE IMPREVISTO: $($_.Exception.Message)" "UNEXPECTED ERROR: $($_.Exception.Message)")
    }
    finally {
        $sync.Done = $true
    }
}

# ==============================================================================
#  RACCOLTA CONFIGURAZIONE HARDWARE (gira in background)
# ==============================================================================
$HardwareScript = {
    if (-not $Lang) { $Lang = 'it' }
    function L2([string]$it, [string]$en) { if ($Lang -eq 'en') { return $en } else { return $it } }
    $Sezioni = [System.Collections.Generic.List[object]]::new()

    function Nuova-Sezione([string]$Titolo, [string]$Colore) {
        $s = [pscustomobject]@{ Titolo = $Titolo; Colore = $Colore; Gruppi = [System.Collections.Generic.List[object]]::new() }
        $Sezioni.Add($s)
        return $s
    }
    function Gruppo($Sezione, [string]$Nome, $Righe) {
        $Sezione.Gruppi.Add([pscustomobject]@{ Nome = $Nome; Righe = $Righe })
    }
    function GB($Byte) { if ($Byte) { "{0:N1} GB" -f ([double]$Byte / 1GB) } }
    function Formatta-Data($d) { if ($d) { try { ([datetime]$d).ToString('dd/MM/yyyy') } catch { "$d" } } }
    function Stato-Dispositivo($Dev) {
        switch ([int]$Dev.ConfigManagerErrorCode) {
            0 { (L2 'Funzionante' 'Working') }
            22 { (L2 'Disattivato' 'Disabled') }
            28 { (L2 'Driver mancante' 'Missing driver') }
            default { (L2 "Problema (codice $($Dev.ConfigManagerErrorCode))" "Problem (code $($Dev.ConfigManagerErrorCode))") }
        }
    }
    function Decodifica($Array) { if ($Array) { (-join ($Array | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ })).Trim() } }
    function Elenco-Dispositivi($Sezione, [string]$Titolo, $Dispositivi) {
        $righe = [ordered]@{}
        foreach ($d in @($Dispositivi)) {
            $nome = "$($d.FriendlyName)"
            if (-not $nome) { $nome = "$($d.Name)" }
            if (-not $nome) { continue }
            $k = $nome; $i = 2
            while ($righe.Contains($k)) { $k = "$nome ($i)"; $i++ }
            $righe[$k] = if ("$($d.Status)" -eq 'OK') { (L2 'Funzionante' 'Working') } elseif ("$($d.Status)") { "$($d.Status)" } else { (L2 'Presente' 'Present') }
        }
        if ($righe.Count -gt 0) { Gruppo $Sezione $Titolo $righe }
    }
    function Campo-Testo($Righe, [string]$Regex) {
        foreach ($l in $Righe) { if ($l -match $Regex) { return $Matches['v'].Trim() } }
    }

    # ---------------- SISTEMA ----------------
    try {
        $s = Nuova-Sezione (L2 'Sistema' 'System') '#3B82F6'
        $cs = Get-CimInstance Win32_ComputerSystem
        $bios = Get-CimInstance Win32_BIOS
        $mb = Get-CimInstance Win32_BaseBoard
        $os = Get-CimInstance Win32_OperatingSystem
        $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
        $secure = (L2 'Non supportato (avvio Legacy/CSM)' 'Not supported (Legacy/CSM boot)')
        try { if (Confirm-SecureBootUEFI -ErrorAction Stop) { $secure = (L2 'Attivo' 'Active') } else { $secure = (L2 'Disattivato' 'Disabled') } } catch { }
        $tpm = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction SilentlyContinue
        $tpmTxt = if ($tpm) {
            $ver = ("$($tpm.SpecVersion)" -split ',')[0].Trim()
            if ($tpm.IsEnabled_InitialValue) { (L2 "Presente, versione $ver" "Present, version $ver") } else { (L2 "Presente, versione $ver (disattivato)" "Present, version $ver (disabled)") }
        } else { (L2 'Non rilevato' 'Not detected') }
        $uptime = (Get-Date) - $os.LastBootUpTime
        $nomeMacchina = ("$($cs.Manufacturer) $($cs.Model)").Trim()
        Gruppo $s $nomeMacchina ([ordered]@{
            (L2 'Numero di serie' 'Serial number') = "$($bios.SerialNumber)".Trim()
            (L2 'Scheda madre' 'Motherboard')    = ("$($mb.Manufacturer) $($mb.Product)").Trim()
            'BIOS / UEFI'     = "$($bios.SMBIOSBIOSVersion) $(L2 'del' 'of') $(Formatta-Data $bios.ReleaseDate)"
            'Windows'         = "$($os.Caption -replace '^Microsoft\s+', '') $($cv.DisplayVersion)"
            'Build'           = "$($os.BuildNumber).$($cv.UBR)  ($($os.OSArchitecture))"
            (L2 'Installato il' 'Installed on')   = Formatta-Data $os.InstallDate
            (L2 'Acceso da' 'On for')       = (L2 "{0} gg {1} h {2} min" "{0} d {1} h {2} min") -f $uptime.Days, $uptime.Hours, $uptime.Minutes
            'Secure Boot'     = $secure
            'TPM'             = $tpmTxt
            (L2 'Utente connesso' 'Signed-in user') = "$($cs.UserName)"
            (L2 'Dominio / gruppo' 'Domain / group') = "$($cs.Domain)"
        })
    } catch { }

    # ---------------- PROCESSORE ----------------
    try {
        $s = Nuova-Sezione (L2 'Processore' 'Processor') '#8B5CF6'
        foreach ($c in @(Get-CimInstance Win32_Processor)) {
            $nomeCpu = "$($c.Name)".Trim()
            Gruppo $s $nomeCpu ([ordered]@{
                (L2 'Core / thread' 'Cores / threads')    = (L2 "$($c.NumberOfCores) core  /  $($c.NumberOfLogicalProcessors) thread" "$($c.NumberOfCores) cores  /  $($c.NumberOfLogicalProcessors) threads")
                (L2 'Frequenza base' 'Base frequency')   = "{0:N2} GHz" -f ($c.MaxClockSpeed / 1000)
                'Cache L2 / L3'    = "{0:N1} MB  /  {1:N1} MB" -f ($c.L2CacheSize / 1024), ($c.L3CacheSize / 1024)
                'Socket'           = "$($c.SocketDesignation)"
                (L2 'Virtualizzazione' 'Virtualization') = $(if ($c.VirtualizationFirmwareEnabled) { (L2 'Attiva nel BIOS' 'Enabled in BIOS') } else { (L2 'Non attiva (o già in uso da Hyper-V)' 'Not active (or already in use by Hyper-V)') })
                (L2 'Carico attuale' 'Current load')   = "$($c.LoadPercentage)%"
            })
        }
    } catch { }

    # ---------------- MEMORIA ----------------
    try {
        $s = Nuova-Sezione (L2 'Memoria RAM' 'RAM Memory') '#10B981'
        $moduli = @(Get-CimInstance Win32_PhysicalMemory)
        $slot = (Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object -Property MemoryDevices -Sum).Sum
        $tot = ($moduli | Measure-Object -Property Capacity -Sum).Sum
        $tipiMem = @{ 20 = 'DDR'; 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 29 = 'LPDDR3'; 30 = 'LPDDR4'; 34 = 'DDR5'; 35 = 'LPDDR5' }
        $tipo = $tipiMem[[int]($moduli | Select-Object -First 1).SMBIOSMemoryType]
        $os2 = Get-CimInstance Win32_OperatingSystem
        Gruppo $s "$(L2 'Totale' 'Total') $(GB $tot) $tipo" ([ordered]@{
            (L2 'Slot occupati' 'Slots used') = (L2 "$($moduli.Count) di $slot" "$($moduli.Count) of $slot")
            (L2 'In uso ora' 'In use now')    = (L2 "{0:N1} GB liberi" "{0:N1} GB free") -f ($os2.FreePhysicalMemory / 1MB)
        })
        foreach ($m in $moduli) {
            $vel = if ($m.ConfiguredClockSpeed) { "$($m.ConfiguredClockSpeed) MT/s" } else { "$($m.Speed) MT/s" }
            if ($m.Speed -and $m.ConfiguredClockSpeed -and $m.Speed -ne $m.ConfiguredClockSpeed) { $vel += " (max $($m.Speed))" }
            Gruppo $s "$($m.DeviceLocator)  -  $(GB $m.Capacity)" ([ordered]@{
                (L2 'Velocità' 'Speed')   = $vel
                (L2 'Produttore' 'Manufacturer') = "$($m.Manufacturer)".Trim()
                (L2 'Codice' 'Part number')     = "$($m.PartNumber)".Trim()
            })
        }
    } catch { }

    # ---------------- SCHEDA VIDEO ----------------
    try {
        $s = Nuova-Sezione (L2 'Scheda video' 'Graphics card') '#F59E0B'
        $regGpu = @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue |
            Where-Object { $_.PSChildName -match '^\d{4}$' } |
            ForEach-Object { Get-ItemProperty -Path $_.PSPath -ErrorAction SilentlyContinue })
        foreach ($g in @(Get-CimInstance Win32_VideoController)) {
            $vram = $null
            $r = $regGpu | Where-Object { $_.DriverDesc -eq $g.Name } | Select-Object -First 1
            try { if ($r -and $r.'HardwareInformation.qwMemorySize') { $vram = [double]$r.'HardwareInformation.qwMemorySize' } } catch { }
            if (-not $vram -and $g.AdapterRAM -gt 0) { $vram = [double][uint32]$g.AdapterRAM }
            $ris = if ($g.CurrentHorizontalResolution) { "$($g.CurrentHorizontalResolution) x $($g.CurrentVerticalResolution) a $($g.CurrentRefreshRate) Hz" }
            Gruppo $s "$($g.Name)" ([ordered]@{
                (L2 'Memoria video' 'Video memory') = GB $vram
                (L2 'Risoluzione' 'Resolution')   = $ris
                'Driver'        = "$($g.DriverVersion) $(L2 'del' 'of') $(Formatta-Data $g.DriverDate)"
                (L2 'Stato' 'Status')         = Stato-Dispositivo $g
            })
        }
    } catch { }

    # ---------------- SCHERMI ----------------
    try {
        $ids = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID -ErrorAction SilentlyContinue)
        if ($ids.Count -gt 0) {
            $s = Nuova-Sezione (L2 'Schermi' 'Displays') '#EAB308'
            $dims = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams -ErrorAction SilentlyContinue)
            foreach ($m in $ids) {
                $nome = Decodifica $m.UserFriendlyName
                if (-not $nome) { $nome = (L2 'Schermo integrato' 'Built-in display') }
                $d = $dims | Where-Object { $_.InstanceName -eq $m.InstanceName } | Select-Object -First 1
                $pollici = $null
                if ($d -and $d.MaxHorizontalImageSize -gt 0) {
                    $pollici = (L2 "{0:N1} pollici" "{0:N1} inches") -f ([math]::Sqrt([math]::Pow($d.MaxHorizontalImageSize, 2) + [math]::Pow($d.MaxVerticalImageSize, 2)) / 2.54)
                }
                Gruppo $s $nome ([ordered]@{
                    (L2 'Produttore' 'Manufacturer')    = Decodifica $m.ManufacturerName
                    (L2 'Diagonale' 'Diagonal')     = $pollici
                    (L2 'Seriale' 'Serial')       = Decodifica $m.SerialNumberID
                    (L2 'Anno prod.' 'Mfg. year')    = "$($m.YearOfManufacture)"
                })
            }
        }
    } catch { }

    # ---------------- AUDIO ----------------
    try {
        $s = Nuova-Sezione 'Audio' '#EF4444'
        foreach ($a in @(Get-CimInstance Win32_SoundDevice)) {
            Gruppo $s "$($a.Name)" ([ordered]@{ (L2 'Produttore' 'Manufacturer') = "$($a.Manufacturer)"; (L2 'Stato' 'Status') = Stato-Dispositivo $a })
        }
        Elenco-Dispositivi $s (L2 'Altoparlanti, cuffie e microfoni' 'Speakers, headphones and microphones') (Get-PnpDevice -Class AudioEndpoint -PresentOnly -ErrorAction SilentlyContinue)
    } catch { }

    # ---------------- RETE ----------------
    try {
        $s = Nuova-Sezione (L2 'Rete e connettività' 'Network and connectivity') '#06B6D4'
        $wlan = @(netsh wlan show interfaces 2>$null)
        $ssid = Campo-Testo $wlan '^\s*SSID\s*:\s*(?<v>.+)$'
        $segnale = Campo-Testo $wlan '^\s*(Segnale|Signal)\s*:\s*(?<v>.+)$'
        $radio = Campo-Testo $wlan '^\s*(Tipo radio|Radio type)\s*:\s*(?<v>.+)$'
        $banda = Campo-Testo $wlan '^\s*(Banda|Band)\s*:\s*(?<v>.+)$'

        $conf = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1
        if ($conf) {
            Gruppo $s (L2 'Connessione Internet' 'Internet connection') ([ordered]@{
                (L2 'Scheda in uso' 'Adapter in use') = "$($conf.InterfaceAlias)"
                (L2 'Indirizzo IP' 'IP address')  = (@($conf.IPv4Address | ForEach-Object { $_.IPAddress }) -join ', ')
                'Gateway'       = (@($conf.IPv4DefaultGateway | ForEach-Object { $_.NextHop }) -join ', ')
                'DNS'           = (@($conf.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | ForEach-Object { $_.ServerAddresses }) -join ', ')
            })
        }

        foreach ($n in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Sort-Object Name)) {
            $wifi = ("$($n.PhysicalMediaType)" -match '802\.11') -or ($n.InterfaceDescription -match 'Wi-?Fi|Wireless|WLAN')
            $tipoRete = if ($wifi) { 'Wi-Fi' } elseif ($n.InterfaceDescription -match 'Bluetooth') { (L2 'Bluetooth (rete)' 'Bluetooth (network)') } else { (L2 'Ethernet (cavo)' 'Ethernet (cable)') }
            $statoRete = switch ("$($n.Status)") { 'Up' { (L2 'Connesso' 'Connected') } 'Disconnected' { (L2 'Non connesso' 'Not connected') } 'Disabled' { (L2 'Disattivato' 'Disabled') } default { "$($n.Status)" } }
            $ip = (@(Get-NetIPAddress -InterfaceIndex $n.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object { $_.IPAddress }) -join ', ')
            $righe = [ordered]@{
                (L2 'Tipo' 'Type')         = $tipoRete
                (L2 'Nome' 'Name')         = "$($n.Name)"
                (L2 'Stato' 'Status')        = $statoRete
                (L2 'Velocità' 'Speed')     = $(if ("$($n.Status)" -eq 'Up') { "$($n.LinkSpeed)" })
                (L2 'Indirizzo IP' 'IP address') = $(if ("$($n.Status)" -eq 'Up') { $ip })
                'MAC'          = "$($n.MacAddress)"
                'Driver'       = "$($n.DriverVersion) $(L2 'del' 'of') $(Formatta-Data $n.DriverDate)"
            }
            if ($wifi -and "$($n.Status)" -eq 'Up') {
                $righe[(L2 'Rete Wi-Fi' 'Wi-Fi network')] = $ssid
                $righe[(L2 'Segnale' 'Signal')] = $segnale
                $righe['Standard'] = $radio
                $righe[(L2 'Banda' 'Band')] = $banda
            }
            Gruppo $s "$($n.InterfaceDescription)" $righe
        }

        $bt = @(Get-PnpDevice -Class Bluetooth -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match '^(USB|PCI)\\' })
        Elenco-Dispositivi $s 'Bluetooth' $bt
    } catch { }

    # ---------------- ARCHIVIAZIONE ----------------
    try {
        $s = Nuova-Sezione (L2 'Archiviazione' 'Storage') '#EC4899'
        foreach ($pd in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object { [int]$_.DeviceId })) {
            $rel = $null
            try { $rel = $pd | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
            $salute = switch ("$($pd.HealthStatus)") { 'Healthy' { (L2 'Integro' 'Healthy') } 'Warning' { (L2 'ATTENZIONE' 'WARNING') } 'Unhealthy' { (L2 'GUASTO' 'FAILED') } default { "$($pd.HealthStatus)" } }
            $esterno = if ("$($pd.BusType)" -in @('USB', 'SD', 'MMC')) { (L2 '  (esterno)' '  (external)') } else { '' }
            $righe = [ordered]@{
                (L2 'Tipo' 'Type')      = "$($pd.MediaType) $(L2 'su' 'on') $($pd.BusType)$esterno"
                (L2 'Capacità' 'Capacity')  = GB $pd.Size
                (L2 'Salute' 'Health')    = $salute
                'Firmware'  = "$($pd.FirmwareVersion)".Trim()
                (L2 'Seriale' 'Serial')   = "$($pd.SerialNumber)".Trim()
            }
            if ($rel) {
                if ($rel.Temperature -gt 0) { $righe[(L2 'Temperatura' 'Temperature')] = "$($rel.Temperature) °C" }
                if ($null -ne $rel.Wear) { $righe[(L2 'Usura SSD' 'SSD wear')] = "$($rel.Wear)%" }
                if ($rel.PowerOnHours -gt 0) { $righe[(L2 'Ore di accensione' 'Power-on hours')] = "{0:N0} h" -f $rel.PowerOnHours }
                if ($rel.ReadErrorsUncorrected -gt 0) { $righe[(L2 'Errori lettura' 'Read errors')] = "$($rel.ReadErrorsUncorrected)" }
            }
            Gruppo $s "$($pd.FriendlyName)" $righe
        }
    } catch { }

    # ---------------- SICUREZZA E AGGIORNAMENTI ----------------
    try {
        $W = [string][char]0x26A0 + ' '     # simbolo di avviso: la voce viene evidenziata in rosso
        $s = Nuova-Sezione (L2 'Sicurezza e aggiornamenti' 'Security and updates') '#22C55E'

        # Antivirus registrati in Centro sicurezza
        foreach ($a in @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue)) {
            $hex = '{0:X6}' -f [int]$a.productState
            $attivo = $hex.Substring(2, 2) -in @('10', '11')
            $aggiornato = $hex.Substring(4, 2) -eq '00'
            Gruppo $s "$(L2 'Antivirus:' 'Antivirus:') $($a.displayName)" ([ordered]@{
                (L2 'Protezione' 'Protection')  = $(if ($attivo) { (L2 'Attiva' 'Active') } else { $W + (L2 'Disattivata' 'Disabled') })
                (L2 'Definizioni' 'Definitions') = $(if ($aggiornato) { (L2 'Aggiornate' 'Up to date') } else { $W + (L2 'NON aggiornate' 'NOT up to date') })
            })
        }

        # Dettagli Microsoft Defender (se e' l'antivirus in uso)
        try {
            $mp = Get-MpComputerStatus -ErrorAction Stop
            if ($mp.AntivirusEnabled) {
                $etaFirme = ((Get-Date) - $mp.AntivirusSignatureLastUpdated).Days
                Gruppo $s 'Microsoft Defender' ([ordered]@{
                    (L2 'Protezione in tempo reale' 'Real-time protection') = $(if ($mp.RealTimeProtectionEnabled) { (L2 'Attiva' 'Active') } else { $W + (L2 'Disattivata' 'Disabled') })
                    (L2 'Firme antivirus' 'Antivirus signatures')           = $(if ($etaFirme -gt 7) { $W + (L2 "Vecchie di $etaFirme giorni" "$etaFirme days old") } else { (L2 "Aggiornate il $(Formatta-Data $mp.AntivirusSignatureLastUpdated)" "Updated on $(Formatta-Data $mp.AntivirusSignatureLastUpdated)") })
                    (L2 'Ultima scansione rapida' 'Last quick scan')   = $(if ($mp.QuickScanEndTime) { Formatta-Data $mp.QuickScanEndTime } else { (L2 'Mai eseguita' 'Never run') })
                    (L2 'Protezione manomissioni' 'Tamper protection')   = $(if ($mp.IsTamperProtected) { (L2 'Attiva' 'Active') } else { (L2 'Disattivata' 'Disabled') })
                })
            }
        } catch { }

        # Firewall
        $fw = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue)
        if ($fw.Count -gt 0) {
            $nomiFw = @{ Domain = (L2 'Dominio' 'Domain'); Private = (L2 'Privato' 'Private'); Public = (L2 'Pubblico' 'Public') }
            $righe = [ordered]@{}
            foreach ($p in $fw) { $righe["$(L2 'Profilo' 'Profile') $($nomiFw["$($p.Name)"])"] = if ($p.Enabled) { (L2 'Attivo' 'Active') } else { $W + (L2 'Disattivato' 'Disabled') } }
            Gruppo $s 'Windows Firewall' $righe
        }

        # Attivazione, aggiornamenti, riavvio in sospeso
        $lic = Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f'" -ErrorAction SilentlyContinue | Select-Object -First 1
        $hf = Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
        $giorniUpd = if ($hf) { ((Get-Date) - $hf.InstalledOn).Days } else { $null }
        $riavvio = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
        Gruppo $s 'Windows' ([ordered]@{
            (L2 'Attivazione' 'Activation')        = $(if ($lic.LicenseStatus -eq 1) { (L2 'Attivato' 'Activated') } elseif ($lic) { $W + (L2 'Non attivato' 'Not activated') } else { $null })
            (L2 'Ultimo aggiornamento' 'Last update') = $(if ($hf) { $(if ($giorniUpd -gt 60) { $W } else { '' }) + (L2 "$($hf.HotFixID) del $(Formatta-Data $hf.InstalledOn) ($giorniUpd giorni fa)" "$($hf.HotFixID) of $(Formatta-Data $hf.InstalledOn) ($giorniUpd days ago)") } else { $null })
            (L2 'Riavvio in sospeso' 'Pending restart') = $(if ($riavvio) { $W + (L2 'Sì, riavviare il PC' 'Yes, restart the PC') } else { (L2 'No' 'No') })
        })

        # BitLocker (non disponibile su Windows Home)
        try {
            $bl = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object { $_.MountPoint -match '^[A-Z]:$' } | Sort-Object MountPoint)
            if ($bl.Count -gt 0) {
                $righe = [ordered]@{}
                foreach ($v in $bl) {
                    $righe["$(L2 'Unità' 'Drive') $($v.MountPoint)"] = if ("$($v.ProtectionStatus)" -eq 'On') { (L2 'Cifrata e protetta (salvare la chiave di ripristino!)' 'Encrypted and protected (save the recovery key!)') } elseif ("$($v.VolumeStatus)" -eq 'FullyDecrypted') { (L2 'Non cifrata' 'Not encrypted') } else { "$($v.VolumeStatus)" }
                }
                Gruppo $s 'BitLocker' $righe
            }
        } catch { }
    } catch { }

    # ---------------- BATTERIA ----------------
    try {
        $batt = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
        if ($batt.Count -gt 0) {
            $s = Nuova-Sezione (L2 'Batteria' 'Battery') '#84CC16'
            $design = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue)
            $full = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue)
            $i = 0
            foreach ($b in $batt) {
                $righe = [ordered]@{
                    (L2 'Carica attuale' 'Current charge') = "$($b.EstimatedChargeRemaining)%"
                    (L2 'Alimentazione' 'Power')  = $(if ($b.BatteryStatus -eq 2) { (L2 'Collegato alla corrente' 'Plugged in') } else { (L2 'A batteria' 'On battery') })
                }
                if ($design.Count -gt $i -and $full.Count -gt $i -and $design[$i].DesignedCapacity -gt 0) {
                    $righe[(L2 'Capacità originale' 'Design capacity')] = "{0:N0} mWh" -f $design[$i].DesignedCapacity
                    $righe[(L2 'Capacità attuale' 'Current capacity')] = "{0:N0} mWh" -f $full[$i].FullChargedCapacity
                    $righe[(L2 'Salute batteria' 'Battery health')] = "{0:N0}%" -f ($full[$i].FullChargedCapacity / $design[$i].DesignedCapacity * 100)
                }
                Gruppo $s "$($b.Name)" $righe
                $i++
            }
        }
    } catch { }

    # ---------------- PERIFERICHE E INTERFACCE ----------------
    try {
        $s = Nuova-Sezione (L2 'Periferiche e interfacce' 'Peripherals and interfaces') '#94A3B8'
        $tuttiPnp = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue)
        Elenco-Dispositivi $s (L2 'Controller USB' 'USB controllers') (Get-CimInstance Win32_USBController -ErrorAction SilentlyContinue)
        Elenco-Dispositivi $s 'Thunderbolt / USB4' ($tuttiPnp | Where-Object { $_.FriendlyName -match 'Thunderbolt|USB4' })
        Elenco-Dispositivi $s (L2 'Fotocamere' 'Cameras') ($tuttiPnp | Where-Object { $_.Class -in @('Camera', 'Image') })
        Elenco-Dispositivi $s (L2 'Lettori di schede' 'Card readers') ($tuttiPnp | Where-Object { $_.Class -eq 'SDHost' -or $_.FriendlyName -match 'Card Reader|Lettore.*schede' })
        Elenco-Dispositivi $s (L2 'Lettori biometrici' 'Biometric readers') ($tuttiPnp | Where-Object { $_.Class -eq 'Biometric' })
        Elenco-Dispositivi $s (L2 'Tastiere e dispositivi di puntamento' 'Keyboards and pointing devices') ($tuttiPnp | Where-Object { $_.Class -in @('Keyboard', 'Mouse') })
        $stampanti = @(Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Microsoft|OneNote|Fax|PDF|XPS' } |
            ForEach-Object { [pscustomobject]@{ Name = $_.Name; Status = $(if ("$($_.PrinterStatus)" -eq 'Normal') { 'OK' } else { "$($_.PrinterStatus)" }) } })
        Elenco-Dispositivi $s (L2 'Stampanti' 'Printers') $stampanti
    } catch { }

    $Sezioni | Where-Object { $_.Gruppi.Count -gt 0 }
}

# ==============================================================================
#  INTERFACCIA GRAFICA
# ==============================================================================
$XamlText = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="[[win_title]]" Width="1240" Height="860" MinWidth="1050" MinHeight="720"
        WindowStartupLocation="CenterScreen" Background="#0B1120" FontFamily="Segoe UI" Foreground="#E2E8F0">
  <Window.Resources>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#111827"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="BorderBrush" Value="#1F2937"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="16"/>
    </Style>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#2563EB"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="18,10"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.3"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="BtnPiccolo" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="#1F2937"/>
      <Setter Property="Padding" Value="10,4"/>
      <Setter Property="FontWeight" Value="Normal"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Margin" Value="6,0,0,0"/>
    </Style>
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#0B1120"/>
      <Setter Property="Foreground" Value="#F1F5F9"/>
      <Setter Property="BorderBrush" Value="#334155"/>
      <Setter Property="Padding" Value="8,6"/>
      <Setter Property="CaretBrush" Value="White"/>
      <Setter Property="FontSize" Value="13"/>
    </Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#E2E8F0"/><Setter Property="VerticalContentAlignment" Value="Top"/></Style>
    <Style TargetType="RadioButton"><Setter Property="Foreground" Value="#E2E8F0"/><Setter Property="Margin" Value="0,3,0,3"/></Style>
    <Style TargetType="ProgressBar">
      <Setter Property="Background" Value="#1F2937"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Foreground" Value="#3B82F6"/>
      <Setter Property="Maximum" Value="100"/>
    </Style>
    <Style x:Key="Etichetta" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Foreground" Value="#94A3B8"/>
      <Setter Property="Margin" Value="0,0,0,4"/>
    </Style>
    <Style x:Key="KpiValore" TargetType="TextBlock">
      <Setter Property="FontSize" Value="20"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="#F8FAFC"/>
      <Setter Property="TextTrimming" Value="CharacterEllipsis"/>
    </Style>
    <Style x:Key="KpiSub" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Foreground" Value="#94A3B8"/>
      <Setter Property="TextTrimming" Value="CharacterEllipsis"/>
      <Setter Property="Margin" Value="0,2,0,0"/>
    </Style>
  </Window.Resources>

  <Grid Margin="18">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- INTESTAZIONE -->
    <Border Grid.Row="0" CornerRadius="12" Padding="22,16" Margin="0,0,0,14">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#1E3A8A" Offset="0"/>
          <GradientStop Color="#0F172A" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <Grid>
        <StackPanel>
          <TextBlock Text="[[eyebrow]]" FontSize="11" FontWeight="Bold" Foreground="#93C5FD"/>
          <TextBlock Text="[[app_title]]" FontSize="24" FontWeight="Bold" Foreground="White" Margin="0,2,0,2"/>
          <TextBlock x:Name="TxtSottotitolo" FontSize="13" Foreground="#CBD5E1"/>
        </StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
          <Button x:Name="BtnHardware" Content="&#x2630;  [[btn_hw]]" Style="{StaticResource Btn}" Background="#2563EB" Padding="16,7" Margin="0,0,8,0"/>
          <Button x:Name="BtnScorciatoie" Content="&#x2328;  [[btn_sc]]" Style="{StaticResource Btn}" Background="#2563EB" Padding="16,7" Margin="0,0,10,0"/>
          <Border Background="#1E293B" CornerRadius="14" Padding="12,5" Margin="0,0,8,0">
            <TextBlock x:Name="TxtDataOra" Text="" FontFamily="Consolas" FontSize="13" Foreground="#CBD5E1"/>
          </Border>
          <Border Background="#1E293B" CornerRadius="14" Padding="12,5" Margin="0,0,8,0">
            <TextBlock x:Name="TxtTempo" Text="00:00:00" FontFamily="Consolas" FontSize="13" Foreground="#CBD5E1"/>
          </Border>
          <Border Background="#15803D" CornerRadius="14" Padding="12,5">
            <TextBlock Text="&#x2714; [[badge_admin]]" FontSize="12" FontWeight="SemiBold" Foreground="White"/>
          </Border>
        </StackPanel>
      </Grid>
    </Border>

    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="410"/>
        <ColumnDefinition Width="14"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- COLONNA SINISTRA: CONFIGURAZIONE -->
      <Border x:Name="PanelSinistro" Grid.Column="0" Style="{StaticResource Card}">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <Grid Grid.Row="0">
            <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="10"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <StackPanel Grid.Column="0">
              <TextBlock Text="[[lbl_azienda]]" Style="{StaticResource Etichetta}"/>
              <TextBox x:Name="TxtAzienda" Text="[[def_azienda]]"/>
            </StackPanel>
            <StackPanel Grid.Column="2">
              <TextBlock Text="[[lbl_cliente]]" Style="{StaticResource Etichetta}"/>
              <TextBox x:Name="TxtCliente"/>
            </StackPanel>
          </Grid>

          <StackPanel Grid.Row="1" Margin="0,14,0,0">
            <TextBlock Text="[[lbl_mod]]" Style="{StaticResource Etichetta}"/>
            <RadioButton x:Name="RbCompleta" Content="[[rb_completa]]" IsChecked="True" GroupName="Mod"/>
            <RadioButton x:Name="RbDiagnosi" Content="[[rb_diagnosi]]" GroupName="Mod"/>
          </StackPanel>

          <DockPanel Grid.Row="2" Margin="0,14,0,6" LastChildFill="False">
            <StackPanel DockPanel.Dock="Left">
              <TextBlock Text="[[lbl_op]]" Style="{StaticResource Etichetta}" Margin="0"/>
              <TextBlock x:Name="TxtConteggio" FontSize="12" Foreground="#60A5FA"/>
            </StackPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
              <Button x:Name="BtnConsigliate" Content="[[btn_cons]]" Style="{StaticResource BtnPiccolo}"/>
              <Button x:Name="BtnTutte" Content="[[btn_tutte]]" Style="{StaticResource BtnPiccolo}"/>
              <Button x:Name="BtnNessuna" Content="[[btn_nessuna]]" Style="{StaticResource BtnPiccolo}"/>
            </StackPanel>
          </DockPanel>

          <Border Grid.Row="3" Background="#0B1120" CornerRadius="8" Padding="12,2,6,10">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel x:Name="PanelOperazioni" Margin="0,0,8,0"/>
            </ScrollViewer>
          </Border>

          <StackPanel Grid.Row="4" Margin="0,12,0,0">
            <CheckBox x:Name="ChkConferma" IsChecked="True" Margin="0,0,0,10">
              <TextBlock TextWrapping="Wrap" Foreground="#E2E8F0">[[chk_conf]]<Run Foreground="#94A3B8">[[chk_conf2]]</Run></TextBlock>
            </CheckBox>
            <TextBlock Text="[[lbl_nota]]" Style="{StaticResource Etichetta}"/>
            <TextBox x:Name="TxtNota" Height="52" TextWrapping="Wrap" AcceptsReturn="True" VerticalScrollBarVisibility="Auto"/>
          </StackPanel>
        </Grid>
      </Border>

      <!-- COLONNA DESTRA: STATO E AVANZAMENTO -->
      <Grid Grid.Column="2">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <UniformGrid Grid.Row="0" Columns="3" Margin="0,0,0,14">
          <Border Style="{StaticResource Card}" Margin="0,0,7,0">
            <StackPanel>
              <TextBlock Text="[[kpi_ram]]" Style="{StaticResource Etichetta}"/>
              <TextBlock x:Name="KpiRam" Text="..." Style="{StaticResource KpiValore}"/>
              <TextBlock x:Name="KpiRamSub" Style="{StaticResource KpiSub}"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="7,0,7,0">
            <StackPanel>
              <TextBlock Text="[[kpi_smart]]" Style="{StaticResource Etichetta}"/>
              <TextBlock x:Name="KpiSmart" Text="..." Style="{StaticResource KpiValore}"/>
              <TextBlock x:Name="KpiSmartSub" Style="{StaticResource KpiSub}"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="7,0,0,0">
            <StackPanel>
              <TextBlock Text="[[kpi_sys]]" Style="{StaticResource Etichetta}"/>
              <TextBlock x:Name="KpiOs" Text="..." Style="{StaticResource KpiValore}" FontSize="16" Margin="0,3,0,1"/>
              <TextBlock x:Name="KpiOsSub" Style="{StaticResource KpiSub}"/>
            </StackPanel>
          </Border>
        </UniformGrid>

        <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,0,0,14" Padding="16,12,16,10">
          <StackPanel>
            <DockPanel>
              <TextBlock x:Name="TxtDischiInfo" DockPanel.Dock="Right" FontSize="11" Foreground="#64748B" VerticalAlignment="Center"/>
              <TextBlock Text="[[lbl_dischi]]" Style="{StaticResource Etichetta}" Margin="0"/>
            </DockPanel>
            <WrapPanel x:Name="PanelDischi" Margin="0,4,0,0"/>
          </StackPanel>
        </Border>

        <Border Grid.Row="2" Style="{StaticResource Card}" Margin="0,0,0,14">
          <StackPanel>
            <Grid>
              <StackPanel>
                <TextBlock x:Name="TxtPasso" Text="[[st_pronto]]" Style="{StaticResource Etichetta}"/>
                <TextBlock x:Name="TxtFase" Text="[[st_seleziona]]" FontSize="17" FontWeight="SemiBold" Foreground="#F8FAFC" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
              <TextBlock x:Name="TxtPercGlob" Text="0%" FontSize="30" FontWeight="Bold" Foreground="#60A5FA" HorizontalAlignment="Right" VerticalAlignment="Center"/>
            </Grid>
            <ProgressBar x:Name="PbGlobale" Height="14" Margin="0,12,0,10"/>
            <TextBlock x:Name="TxtSub" Text="[[st_opcorr]]" FontSize="11.5" Foreground="#94A3B8"/>
            <ProgressBar x:Name="PbSub" Height="6" Margin="0,5,0,0" Foreground="#22C55E"/>
          </StackPanel>
        </Border>

        <Border Grid.Row="3" Style="{StaticResource Card}" Padding="16,12,6,12">
          <DockPanel>
            <TextBlock DockPanel.Dock="Top" Text="[[lbl_log]]" Style="{StaticResource Etichetta}" Margin="0,0,0,8"/>
            <RichTextBox x:Name="RtbLog" IsReadOnly="True" Background="Transparent" BorderThickness="0"
                         FontFamily="Consolas" FontSize="12" Foreground="#CBD5E1" VerticalScrollBarVisibility="Auto">
              <RichTextBox.Resources>
                <Style TargetType="Paragraph"><Setter Property="Margin" Value="0"/></Style>
              </RichTextBox.Resources>
              <FlowDocument PagePadding="0"/>
            </RichTextBox>
          </DockPanel>
        </Border>

        <Grid Grid.Row="4" Margin="0,14,0,0">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
            <Button x:Name="BtnReport" Content="[[btn_report]]" Style="{StaticResource Btn}" Background="#334155" IsEnabled="False" Margin="0,0,8,0"/>
            <Button x:Name="BtnCartella" Content="[[btn_cartella]]" Style="{StaticResource Btn}" Background="#334155"/>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <Button x:Name="BtnEsci" Content="[[btn_exit]]" Style="{StaticResource Btn}" Background="#DC2626" Margin="0,0,22,0"/>
            <Button x:Name="BtnStop" Content="&#x25A0;  [[btn_stop]]" Style="{StaticResource Btn}" Background="#EA580C" IsEnabled="False" Margin="0,0,8,0"/>
            <Button x:Name="BtnAvvia" Content="&#x25B6;" Style="{StaticResource Btn}" Background="#16A34A" Padding="26,10"/>
          </StackPanel>
        </Grid>
      </Grid>
    </Grid>

    <Button Grid.Row="2" x:Name="BtnDona" Content="&#9829;  [[btn_dona]]" Style="{StaticResource Btn}" Background="#F59E0B" Foreground="#1F2937"
            HorizontalAlignment="Left" VerticalAlignment="Center" Padding="16,7" Margin="2,8,0,0"/>

    <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,8,2,0">
      <Image x:Name="ImgFooter" Height="16" Margin="0,0,10,0" VerticalAlignment="Center" Stretch="Uniform"/>
      <TextBlock Text="&#169; Synergy Tool 2027" FontSize="11" Foreground="#64748B" VerticalAlignment="Center"/>
    </StackPanel>
  </Grid>
</Window>
"@

foreach ($k in $Str[$Lang].Keys) { $XamlText = $XamlText.Replace("[[$k]]", [string]$Str[$Lang][$k]) }
[xml]$Xaml = $XamlText

$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Xaml))
$Xaml.SelectNodes("//*[@*[local-name()='Name']]") | ForEach-Object {
    $nome = $_.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -ExpandProperty Value
    Set-Variable -Name $nome -Value $Window.FindName($nome) -Scope Script
}

# ---------- Utilita' grafiche ----------
$Convertitore = New-Object System.Windows.Media.BrushConverter
function Pennello([string]$Hex) {
    $b = $Convertitore.ConvertFromString($Hex)
    $b.Freeze()
    return $b
}
$Pennelli = @{
    ok   = Pennello '#4ADE80'
    warn = Pennello '#FBBF24'
    err  = Pennello '#F87171'
    skip = Pennello '#F59E0B'
    info = Pennello '#CBD5E1'
    out  = Pennello '#64748B'
    step = Pennello '#60A5FA'
}

# ---------- Costruzione elenco operazioni con spunte ----------
$Check = @{}
foreach ($cat in ($Operazioni | ForEach-Object { $_.Cat } | Select-Object -Unique)) {
    $h = New-Object System.Windows.Controls.TextBlock
    $h.Text = (CatTr $cat).ToUpper()
    $h.FontSize = 11
    $h.FontWeight = [System.Windows.FontWeights]::Bold
    $h.Foreground = Pennello '#60A5FA'
    $h.Margin = New-Object System.Windows.Thickness(0, 12, 0, 4)
    [void]$PanelOperazioni.Children.Add($h)

    foreach ($op in ($Operazioni | Where-Object { $_.Cat -eq $cat })) {
        $cb = New-Object System.Windows.Controls.CheckBox
        $cb.Margin = New-Object System.Windows.Thickness(0, 4, 0, 4)
        $cb.IsChecked = $op.Default
        $cb.Tag = $op.Id

        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Margin = New-Object System.Windows.Thickness(4, -1, 0, 0)

        $riga = New-Object System.Windows.Controls.WrapPanel
        $t1 = New-Object System.Windows.Controls.TextBlock
        $t1.Text = (OpNome $op)
        $t1.FontWeight = [System.Windows.FontWeights]::SemiBold
        $t1.Foreground = Pennello '#F1F5F9'
        [void]$riga.Children.Add($t1)
        if ($op.Avanzato) {
            $badge = New-Object System.Windows.Controls.Border
            $badge.Background = Pennello '#78350F'
            $badge.CornerRadius = New-Object System.Windows.CornerRadius(6)
            $badge.Padding = New-Object System.Windows.Thickness(6, 0, 6, 1)
            $badge.Margin = New-Object System.Windows.Thickness(8, 1, 0, 0)
            $bt = New-Object System.Windows.Controls.TextBlock
            $bt.Text = (L2 'avanzato' 'advanced')
            $bt.FontSize = 10
            $bt.Foreground = Pennello '#FCD34D'
            $badge.Child = $bt
            [void]$riga.Children.Add($badge)
        }
        [void]$sp.Children.Add($riga)

        $t2 = New-Object System.Windows.Controls.TextBlock
        $t2.Text = (OpDesc $op)
        $t2.FontSize = 11.5
        $t2.TextWrapping = [System.Windows.TextWrapping]::Wrap
        $t2.Foreground = Pennello '#94A3B8'
        [void]$sp.Children.Add($t2)

        $cb.Content = $sp
        $cb.Add_Click({ Aggiorna-Conteggio })
        [void]$PanelOperazioni.Children.Add($cb)
        $Check[$op.Id] = $cb
    }
}

# ---------- Funzioni dell'interfaccia ----------
$UI = @{ Running = $false; Ps = $null; Rs = $null; Handle = $null; Sw = New-Object System.Diagnostics.Stopwatch }
$sync = [hashtable]::Synchronized(@{})

function Ottieni-Selezionati {
    if ($RbDiagnosi.IsChecked) { return @('diag') }
    return @($Operazioni | Where-Object { $Check[$_.Id].IsChecked } | ForEach-Object { $_.Id })
}

function Aggiorna-Conteggio {
    $n = @(Ottieni-Selezionati).Count
    $TxtConteggio.Text = (L2 "$n di $($Operazioni.Count) selezionate" "$n of $($Operazioni.Count) selected")
    $BtnAvvia.IsEnabled = ($n -gt 0 -and -not $UI.Running)
}

function Applica-Modalita {
    $soloDiag = [bool]$RbDiagnosi.IsChecked
    foreach ($op in $Operazioni) {
        $cb = $Check[$op.Id]
        if ($op.Id -eq 'diag') {
            if ($soloDiag) { $cb.IsChecked = $true }
            $cb.IsEnabled = -not $soloDiag
            $cb.Opacity = 1
        }
        else {
            $cb.IsEnabled = -not $soloDiag
            $cb.Opacity = if ($soloDiag) { 0.35 } else { 1 }
        }
    }
    $BtnConsigliate.IsEnabled = -not $soloDiag
    $BtnTutte.IsEnabled = -not $soloDiag
    $BtnNessuna.IsEnabled = -not $soloDiag
    $BtnAvvia.Content = if ($soloDiag) { "$([char]0x25B6)  " + (L2 'Avvia diagnosi' 'Start diagnostics') } else { "$([char]0x25B6)  " + (L2 'Avvia manutenzione' 'Start maintenance') }
    Aggiorna-Conteggio
}

function Aggiungi-Riga($Voce) {
    $par = New-Object System.Windows.Documents.Paragraph
    $testo = $Voce.Testo
    if ($Voce.Tipo -eq 'step') {
        $par.Margin = New-Object System.Windows.Thickness(0, 10, 0, 2)
        $testo = [string][char]0x25B6 + "  " + $testo
    }
    elseif ($Voce.Tipo -eq 'out') {
        $par.Margin = New-Object System.Windows.Thickness(20, 0, 0, 0)
    }
    $run = [System.Windows.Documents.Run]::new($testo)
    $pen = $Pennelli[$Voce.Tipo]
    if ($null -eq $pen) { $pen = $Pennelli['info'] }
    $run.Foreground = $pen
    if ($Voce.Tipo -eq 'step') { $run.FontWeight = [System.Windows.FontWeights]::Bold }
    $par.Inlines.Add($run)
    $RtbLog.Document.Blocks.Add($par)
    while ($RtbLog.Document.Blocks.Count -gt 2500) {
        $RtbLog.Document.Blocks.Remove($RtbLog.Document.Blocks.FirstBlock) | Out-Null
    }
}

function Nuovo-Testo {
    param([string]$Testo, [double]$Dimensione = 12, [string]$Colore = '#E2E8F0', [switch]$Grassetto, [switch]$Acapo)
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Testo
    $t.FontSize = $Dimensione
    $t.Foreground = Pennello $Colore
    if ($Grassetto) { $t.FontWeight = [System.Windows.FontWeights]::SemiBold }
    if ($Acapo) { $t.TextWrapping = [System.Windows.TextWrapping]::Wrap } else { $t.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis }
    return $t
}

function Carica-Dischi {
    $PanelDischi.Children.Clear()
    $fisici = @{}
    foreach ($pd in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) { $fisici["$($pd.DeviceId)"] = $pd }

    $volumi = @()
    $dischiInt = @(Get-Disk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -notin @('USB', 'SD', 'MMC') })
    foreach ($disk in $dischiInt) {
        $pd = $fisici["$($disk.Number)"]
        $tipo = if ($pd -and "$($pd.MediaType)" -notin @('', 'Unspecified')) { "$($pd.MediaType)" } else { "$($disk.BusType)" }
        if ("$($disk.BusType)" -eq 'NVMe') { $tipo = 'SSD NVMe' }
        $parts = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object { "$($_.DriveLetter)" -match '^[A-Za-z]$' })
        foreach ($part in $parts) {
            $vol = Get-Volume -DriveLetter $part.DriveLetter -ErrorAction SilentlyContinue
            if (-not $vol -or $vol.Size -le 0) { continue }
            $volumi += [pscustomobject]@{
                Lettera   = "$($part.DriveLetter):"
                Etichetta = $(if ($vol.FileSystemLabel) { $vol.FileSystemLabel } else { (L2 'Disco locale' 'Local disk') })
                Libero    = [double]$vol.SizeRemaining
                Totale    = [double]$vol.Size
                Disco     = "$($disk.FriendlyName)"
                Tipo      = $tipo
                Sano      = ("$($vol.HealthStatus)" -eq 'Healthy' -and (-not $pd -or "$($pd.HealthStatus)" -eq 'Healthy'))
            }
        }
    }

    foreach ($v in ($volumi | Sort-Object Lettera)) {
        $perc = [math]::Round((($v.Totale - $v.Libero) / $v.Totale) * 100)
        $colore = if ($perc -gt 90) { '#F87171' } elseif ($perc -gt 80) { '#FBBF24' } else { '#4ADE80' }

        $card = New-Object System.Windows.Controls.Border
        $card.Background = Pennello '#0B1120'
        $card.CornerRadius = New-Object System.Windows.CornerRadius(8)
        $card.Padding = New-Object System.Windows.Thickness(12, 9, 12, 9)
        $card.Margin = New-Object System.Windows.Thickness(0, 6, 10, 2)
        $card.Width = 232
        $sp = New-Object System.Windows.Controls.StackPanel

        $testa = New-Object System.Windows.Controls.DockPanel
        $stato = if ($v.Sano) { Nuovo-Testo ([string][char]0x2714 + ' OK') 11 '#4ADE80' } else { Nuovo-Testo ([string][char]0x26A0 + ' ' + (L2 'Verificare' 'Check')) 11 '#F87171' -Grassetto }
        [System.Windows.Controls.DockPanel]::SetDock($stato, 'Right')
        [void]$testa.Children.Add($stato)
        $titolo = New-Object System.Windows.Controls.TextBlock
        $titolo.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
        $r1 = [System.Windows.Documents.Run]::new($v.Lettera + '  ')
        $r1.FontSize = 17; $r1.FontWeight = [System.Windows.FontWeights]::Bold; $r1.Foreground = Pennello '#F8FAFC'
        $r2 = [System.Windows.Documents.Run]::new($v.Etichetta)
        $r2.FontSize = 12; $r2.Foreground = Pennello '#94A3B8'
        $titolo.Inlines.Add($r1); $titolo.Inlines.Add($r2)
        [void]$testa.Children.Add($titolo)
        [void]$sp.Children.Add($testa)

        $spazio = New-Object System.Windows.Controls.TextBlock
        $spazio.Margin = New-Object System.Windows.Thickness(0, 2, 0, 0)
        $r3 = [System.Windows.Documents.Run]::new(("{0:N1} {1}" -f ($v.Libero / 1GB), (L2 'GB liberi' 'GB free')))
        $r3.FontWeight = [System.Windows.FontWeights]::SemiBold; $r3.Foreground = Pennello $colore; $r3.FontSize = 12.5
        $r4 = [System.Windows.Documents.Run]::new((" {0} {1:N0} GB" -f (L2 'su' 'of'), ($v.Totale / 1GB)))
        $r4.Foreground = Pennello '#94A3B8'; $r4.FontSize = 12
        $spazio.Inlines.Add($r3); $spazio.Inlines.Add($r4)
        [void]$sp.Children.Add($spazio)

        $pb = New-Object System.Windows.Controls.ProgressBar
        $pb.Height = 6
        $pb.Value = $perc
        $pb.Foreground = Pennello $colore
        $pb.Margin = New-Object System.Windows.Thickness(0, 6, 0, 6)
        [void]$sp.Children.Add($pb)

        [void]$sp.Children.Add((Nuovo-Testo "$($v.Tipo)  ·  $($v.Disco)" 11 '#64748B'))
        $card.Child = $sp
        $card.ToolTip = "$($v.Lettera) $($v.Etichetta) - $perc% $(L2 'occupato' 'used')`n$($v.Disco) ($($v.Tipo))"
        [void]$PanelDischi.Children.Add($card)
    }

    if ($volumi.Count -eq 0) {
        [void]$PanelDischi.Children.Add((Nuovo-Testo (L2 'Nessuna unità interna rilevata.' 'No internal drive detected.') 12 '#94A3B8'))
        $TxtDischiInfo.Text = ''
    }
    else {
        $TxtDischiInfo.Text = (L2 "$($volumi.Count) unità su $($dischiInt.Count) dischi fisici" "$($volumi.Count) drives on $($dischiInt.Count) physical disks")
    }
}

function Carica-Kpi {
    try { Carica-Dischi } catch { $TxtDischiInfo.Text = (L2 'Errore lettura dischi' 'Disk read error') }

    try {
        $cs = Get-CimInstance Win32_ComputerSystem
        $os = Get-CimInstance Win32_OperatingSystem
        $ramTot = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
        $ramLib = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
        $KpiRam.Text = "$ramTot GB"
        $KpiRamSub.Text = (L2 "$ramLib GB liberi ora" "$ramLib GB free now")
        $KpiRam.Foreground = if ($ramTot -lt 8) { Pennello '#FBBF24' } else { Pennello '#F8FAFC' }

        $KpiOs.Text = ($os.Caption -replace '^Microsoft\s+', '')
        $giorni = [math]::Floor(((Get-Date) - $os.LastBootUpTime).TotalDays)
        $KpiOsSub.Text = if ($giorni -ge 1) { (L2 "Build $($os.BuildNumber)  ·  acceso da $giorni gg" "Build $($os.BuildNumber)  ·  on for $giorni days") } else { (L2 "Build $($os.BuildNumber)  ·  acceso oggi" "Build $($os.BuildNumber)  ·  on today") }

        $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
        $TxtSottotitolo.Text = "Computer: $env:COMPUTERNAME   ·   $cpu"
    }
    catch { }

    try {
        $dischi = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -notin @('USB', 'SD', 'MMC') })
        $malati = @($dischi | Where-Object { $_.HealthStatus -ne 'Healthy' })
        if ($dischi.Count -eq 0) {
            $KpiSmart.Text = (L2 'N/D' 'N/A'); $KpiSmart.Foreground = Pennello '#94A3B8'
        }
        elseif ($malati.Count -eq 0) {
            $KpiSmart.Text = (L2 'Integri' 'Healthy'); $KpiSmart.Foreground = Pennello '#4ADE80'
        }
        else {
            $KpiSmart.Text = (L2 "$($malati.Count) a rischio" "$($malati.Count) at risk"); $KpiSmart.Foreground = Pennello '#F87171'
        }
        $KpiSmartSub.Text = ($dischi | ForEach-Object { "$($_.MediaType) $([math]::Round($_.Size / 1GB)) GB" }) -join '  ·  '
    }
    catch { $KpiSmart.Text = (L2 'N/D' 'N/A') }
}

function Fine-Esecuzione {
    $UI.Running = $false
    $UI.Sw.Stop()
    try { [void]$UI.Ps.EndInvoke($UI.Handle) } catch { }
    try { $UI.Ps.Dispose(); $UI.Rs.Close(); $UI.Rs.Dispose() } catch { }

    $interrotto = [bool]$sync.Cancel
    $PbGlobale.Value = 100
    $PbGlobale.Foreground = if ($interrotto) { Pennello '#F59E0B' } else { Pennello '#22C55E' }
    $TxtPercGlob.Text = '100%'
    $TxtPercGlob.Foreground = $PbGlobale.Foreground
    $PbSub.IsIndeterminate = $false
    $PbSub.Value = 100
    $TxtPasso.Text = if ($interrotto) { (L2 'INTERROTTO' 'STOPPED') } else { (L2 'COMPLETATO' 'COMPLETED') }
    $TxtFase.Text = if ($interrotto) { (L2 'Interrotto: report generato con i passi eseguiti' 'Stopped: report generated with the steps performed') } else { (L2 'Manutenzione completata' 'Maintenance completed') }
    $TxtSub.Text = $sync.Riepilogo

    $PanelSinistro.IsEnabled = $true
    $BtnStop.IsEnabled = $false
    Aggiorna-Conteggio
    Carica-Kpi

    if ($sync.HtmlPath -and (Test-Path $sync.HtmlPath)) {
        $BtnReport.IsEnabled = $true
        $r = [System.Windows.MessageBox]::Show($Window, (L2 "Operazioni terminate.`n`n$($sync.Riepilogo)`n`nVuoi aprire subito il report grafico?" "Operations finished.`n`n$($sync.Riepilogo)`n`nOpen the graphical report now?"), (L2 'Manutenzione completata' 'Maintenance completed'), 'YesNo', 'Information')
        if ($r -eq 'Yes') { Start-Process -FilePath $sync.HtmlPath }
    }
}

# ---------- Timer: aggiorna la finestra leggendo i messaggi del lavoro in background ----------
$Timer = New-Object System.Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(120)
$Timer.Add_Tick({
    $voce = $null
    $n = 0
    while ($n -lt 400 -and $sync.Queue.TryDequeue([ref]$voce)) {
        Aggiungi-Riga $voce
        $n++
    }
    if ($n -gt 0) { $RtbLog.ScrollToEnd() }

    $TxtTempo.Text = $UI.Sw.Elapsed.ToString('hh\:mm\:ss')

    $tot = [math]::Max(1, [int]$sync.TotalSteps)
    $step = [int]$sync.Step
    $sub = [double]$sync.SubPerc
    $quota = if ($sub -ge 0) { $sub / 100 } else { 0 }
    $frazione = if ($step -le 0) { 0 } else { (($step - 1) + $quota) / $tot }
    $perc = [math]::Min(99, [math]::Round($frazione * 100))
    $PbGlobale.Value = $perc
    $TxtPercGlob.Text = "$perc%"
    $TxtPasso.Text = if ($step -gt 0) { (L2 "PASSO $step DI $tot" "STEP $step OF $tot") } else { (L2 'PREPARAZIONE' 'PREPARATION') }
    if ($sync.StepTitle) { $TxtFase.Text = $sync.StepTitle }
    if ($sub -ge 0) {
        $PbSub.IsIndeterminate = $false
        $PbSub.Value = $sub
        $TxtSub.Text = (L2 "Operazione corrente: $([math]::Round($sub))%" "Current operation: $([math]::Round($sub))%")
    }
    else {
        $PbSub.IsIndeterminate = $true
        $TxtSub.Text = (L2 'Operazione corrente: in corso...' 'Current operation: running...')
    }

    if ($sync.ConfirmPending) {
        $sync.ConfirmPending = $false
        $r = [System.Windows.MessageBox]::Show($Window, (L2 "Passo $step di $tot`n`n$($sync.ConfirmText)`n`nEseguire questa operazione?" "Step $step of $tot`n`n$($sync.ConfirmText)`n`nRun this operation?"), (L2 'Conferma operazione' 'Confirm operation'), 'YesNo', 'Question')
        $sync.ConfirmAnswer = ($r -eq 'Yes')
    }

    if ($sync.Done -and $sync.Queue.IsEmpty) {
        $Timer.Stop()
        Fine-Esecuzione
    }
})

# ---------- Finestra "Configurazione PC" ----------
$XamlHw = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="$(L2 'Configurazione PC' 'PC configuration')" Width="640" Height="860" MinWidth="480" MinHeight="400"
        Background="#0B1120" FontFamily="Segoe UI" Foreground="#E2E8F0" ShowInTaskbar="True">
  <Window.Resources>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#1F2937"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Padding" Value="12,6"/>
      <Setter Property="Margin" Value="6,0,0,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.35"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid Margin="16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>
    <Border CornerRadius="12" Padding="18,14">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#1E3A8A" Offset="0"/>
          <GradientStop Color="#0F172A" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <StackPanel>
        <TextBlock Text="$(L2 'CONFIGURAZIONE HARDWARE' 'HARDWARE CONFIGURATION')" FontSize="11" FontWeight="Bold" Foreground="#93C5FD"/>
        <TextBlock x:Name="HwTitolo" Text="$(L2 'Rilevamento in corso...' 'Detecting...')" FontSize="20" FontWeight="Bold" Foreground="White" Margin="0,2,0,10" TextTrimming="CharacterEllipsis"/>
        <StackPanel Orientation="Horizontal">
          <Button x:Name="HwAggiorna" Content="$(L2 'Aggiorna' 'Refresh')" Style="{StaticResource Btn}" Margin="0"/>
          <Button x:Name="HwCopia" Content="$(L2 'Copia testo' 'Copy text')" Style="{StaticResource Btn}"/>
          <Button x:Name="HwSalva" Content="$(L2 'Salva .txt' 'Save .txt')" Style="{StaticResource Btn}"/>
        </StackPanel>
      </StackPanel>
    </Border>
    <ScrollViewer Grid.Row="1" Margin="0,12,0,0" VerticalScrollBarVisibility="Auto">
      <StackPanel x:Name="HwPanel" Margin="0,0,6,0"/>
    </ScrollViewer>
  </Grid>
</Window>
"@

$HW = @{}

function Valore-Pulito($v) {
    $t = "$v".Trim()
    if ($t -match '^[\s\(\)/,\-:%]*$' -or $t -match '^del\s*$' -or $t -eq '0 MT/s') { return $null }
    return ($t -replace '\s+del\s*$', '')
}

function Disegna-Hardware {
    $HW.Panel.Children.Clear()
    foreach ($sez in $UI.HwDati) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = Pennello '#111827'
        $card.BorderBrush = Pennello $sez.Colore
        $card.BorderThickness = New-Object System.Windows.Thickness(4, 0, 0, 0)
        $card.CornerRadius = New-Object System.Windows.CornerRadius(10)
        $card.Padding = New-Object System.Windows.Thickness(16, 12, 16, 12)
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 12)
        $sp = New-Object System.Windows.Controls.StackPanel

        $h = Nuovo-Testo $sez.Titolo.ToUpper() 11.5 $sez.Colore -Grassetto
        $h.FontWeight = [System.Windows.FontWeights]::Bold
        [void]$sp.Children.Add($h)

        foreach ($g in $sez.Gruppi) {
            $nome = Nuovo-Testo $g.Nome 14 '#F8FAFC' -Grassetto -Acapo
            $nome.Margin = New-Object System.Windows.Thickness(0, 8, 0, 4)
            [void]$sp.Children.Add($nome)

            $grid = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition
            $c1.Width = New-Object System.Windows.GridLength(165)
            $c2 = New-Object System.Windows.Controls.ColumnDefinition
            [void]$grid.ColumnDefinitions.Add($c1)
            [void]$grid.ColumnDefinitions.Add($c2)
            $riga = 0
            foreach ($k in $g.Righe.Keys) {
                $v = Valore-Pulito $g.Righe[$k]
                if (-not $v) { continue }
                [void]$grid.RowDefinitions.Add((New-Object System.Windows.Controls.RowDefinition))
                $tk = Nuovo-Testo "$k" 12.5 '#94A3B8' -Acapo
                $colV = '#E2E8F0'
                if ($v.StartsWith([string][char]0x26A0) -or $v -match 'ATTENZIONE|GUASTO|Problema|mancante|Errori|WARNING|FAILED|Problem|Missing|errors') { $colV = '#F87171' }
                elseif ($v -match '^(Disattivato|Non connesso)$') { $colV = '#64748B' }
                elseif ($v -match '^(Connesso|Integro|Funzionante|Attivo)$') { $colV = '#4ADE80' }
                $tv = Nuovo-Testo $v 12.5 $colV -Acapo
                $tk.Margin = New-Object System.Windows.Thickness(0, 1, 8, 1)
                $tv.Margin = New-Object System.Windows.Thickness(0, 1, 0, 1)
                [System.Windows.Controls.Grid]::SetRow($tk, $riga)
                [System.Windows.Controls.Grid]::SetRow($tv, $riga)
                [System.Windows.Controls.Grid]::SetColumn($tv, 1)
                [void]$grid.Children.Add($tk)
                [void]$grid.Children.Add($tv)
                $riga++
            }
            [void]$sp.Children.Add($grid)
        }
        $card.Child = $sp
        [void]$HW.Panel.Children.Add($card)
    }
    $sistema = $UI.HwDati | Where-Object { $_.Titolo -eq 'Sistema' } | Select-Object -First 1
    $HW.Titolo.Text = if ($sistema) { $sistema.Gruppi[0].Nome } else { $env:COMPUTERNAME }
}

function Testo-Configurazione {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine((L2 "CONFIGURAZIONE PC" "PC CONFIGURATION") + " - $env:COMPUTERNAME - $(Get-Date -Format 'dd/MM/yyyy HH:mm')")
    foreach ($sez in $UI.HwDati) {
        [void]$sb.AppendLine()
        [void]$sb.AppendLine("=== $($sez.Titolo.ToUpper()) ===")
        foreach ($g in $sez.Gruppi) {
            [void]$sb.AppendLine("- $($g.Nome)")
            foreach ($k in $g.Righe.Keys) {
                $v = Valore-Pulito $g.Righe[$k]
                if ($v) { [void]$sb.AppendLine(("    {0,-26} {1}" -f "$($k):", $v)) }
            }
        }
    }
    return $sb.ToString()
}

function Carica-Hardware {
    if ($UI.HwPs) { return }
    $HW.Panel.Children.Clear()
    $attesa = Nuovo-Testo (L2 'Rilevamento componenti in corso, attendere qualche secondo...' 'Detecting components, please wait a few seconds...') 13 '#94A3B8'
    $attesa.Margin = New-Object System.Windows.Thickness(4, 10, 0, 0)
    [void]$HW.Panel.Children.Add($attesa)
    $HW.Aggiorna.IsEnabled = $false
    $HW.Copia.IsEnabled = $false
    $HW.Salva.IsEnabled = $false

    $UI.HwRs = [runspacefactory]::CreateRunspace()
    $UI.HwRs.Open()
    $UI.HwRs.SessionStateProxy.SetVariable('Lang', $Lang)
    $UI.HwPs = [powershell]::Create()
    $UI.HwPs.Runspace = $UI.HwRs
    [void]$UI.HwPs.AddScript($HardwareScript.ToString())
    $UI.HwHandle = $UI.HwPs.BeginInvoke()
    $HwTimer.Start()
}

$HwTimer = New-Object System.Windows.Threading.DispatcherTimer
$HwTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$HwTimer.Add_Tick({
    if (-not $UI.HwHandle.IsCompleted) { return }
    $HwTimer.Stop()
    $dati = @()
    try { $dati = @($UI.HwPs.EndInvoke($UI.HwHandle)) } catch { }
    try { $UI.HwPs.Dispose(); $UI.HwRs.Close(); $UI.HwRs.Dispose() } catch { }
    $UI.HwPs = $null
    $UI.HwDati = @($dati | Where-Object { $_.PSObject.Properties['Gruppi'] })
    Disegna-Hardware
    $HW.Aggiorna.IsEnabled = $true
    $HW.Copia.IsEnabled = $true
    $HW.Salva.IsEnabled = $true
})

function Apri-Configurazione {
    if ($HW.Finestra -and $HW.Finestra.IsVisible) { $HW.Finestra.Activate() | Out-Null; return }

    [xml]$x = $XamlHw
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $HW.Finestra = $w
    $HW.Titolo = $w.FindName('HwTitolo')
    $HW.Panel = $w.FindName('HwPanel')
    $HW.Aggiorna = $w.FindName('HwAggiorna')
    $HW.Copia = $w.FindName('HwCopia')
    $HW.Salva = $w.FindName('HwSalva')

    # Posiziona la finestra accanto a quella principale
    $area = [System.Windows.SystemParameters]::WorkArea
    $w.WindowStartupLocation = 'Manual'
    $w.Height = [math]::Min($Window.ActualHeight, $area.Height)
    $w.Top = [math]::Max($area.Top, $Window.Top)
    $sinistra = $Window.Left + $Window.ActualWidth + 8
    if ($Window.WindowState -eq 'Maximized' -or ($sinistra + $w.Width) -gt $area.Right) {
        $sinistra = [math]::Max($area.Left, $area.Right - $w.Width)
    }
    $w.Left = $sinistra
    $w.Owner = $Window

    $HW.Aggiorna.Add_Click({ Carica-Hardware })
    $HW.Copia.Add_Click({
        [System.Windows.Clipboard]::SetText((Testo-Configurazione))
        $HW.Copia.Content = (L2 'Copiato ' 'Copied ') + [char]0x2714
    })
    $HW.Salva.Add_Click({
        $dir = Join-Path $RootDir 'Interventi'
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $file = Join-Path $dir ("Configurazione_PC_{0}_{1}.txt" -f $env:COMPUTERNAME, (Get-Date -Format 'yyyy-MM-dd_HH-mm'))
        Testo-Configurazione | Out-File -FilePath $file -Encoding UTF8
        [System.Windows.MessageBox]::Show($HW.Finestra, (L2 "Configurazione salvata in:`n$file" "Configuration saved in:`n$file"), (L2 'Salvato' 'Saved'), 'OK', 'Information') | Out-Null
    })

    $w.Show()
    if ($UI.HwDati) { Disegna-Hardware; $HW.Aggiorna.IsEnabled = $true } else { Carica-Hardware }
}

# ---------- Finestra "Scorciatoie tastiera" ----------
$XamlSc = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="$(L2 'Scorciatoie tastiera Windows 10 e 11' 'Keyboard shortcuts Windows 10 and 11')" Width="680" Height="860" MinWidth="520" MinHeight="420"
        Background="#0B1120" FontFamily="Segoe UI" Foreground="#E2E8F0" ShowInTaskbar="True">
  <Grid Margin="16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>
    <Border CornerRadius="12" Padding="18,14">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#1E3A8A" Offset="0"/>
          <GradientStop Color="#0F172A" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <StackPanel>
        <TextBlock Text="$(L2 'GUIDA RAPIDA' 'QUICK GUIDE')" FontSize="11" FontWeight="Bold" Foreground="#93C5FD"/>
        <TextBlock Text="$(L2 'Scorciatoie da tastiera - Windows 10 e 11' 'Keyboard shortcuts - Windows 10 and 11')" FontSize="20" FontWeight="Bold" Foreground="White" Margin="0,2,0,2"/>
        <TextBlock x:Name="ScConteggio" FontSize="12" Foreground="#CBD5E1"/>
      </StackPanel>
    </Border>
    <ScrollViewer Grid.Row="1" Margin="0,12,0,0" VerticalScrollBarVisibility="Auto">
      <StackPanel x:Name="ScPanel" Margin="0,0,6,0"/>
    </ScrollViewer>
  </Grid>
</Window>
"@

$SC = @{}

function Apri-Scorciatoie {
    if ($SC.Finestra -and $SC.Finestra.IsVisible) { $SC.Finestra.Activate() | Out-Null; return }

    [xml]$x = $XamlSc
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $SC.Finestra = $w
    $panel = $w.FindName('ScPanel')
    $cont = $w.FindName('ScConteggio')

    $cats = @(Leggi-Scorciatoie $(if ($Lang -eq 'en') { $DatiScorciatoieEn } else { $DatiScorciatoie }))
    $pal = @('#3B82F6', '#8B5CF6', '#10B981', '#F59E0B', '#EF4444', '#06B6D4', '#EC4899', '#22C55E')
    $totale = 0
    $i = 0
    foreach ($cat in $cats) {
        $col = $pal[$i % $pal.Count]; $i++
        $card = New-Object System.Windows.Controls.Border
        $card.Background = Pennello '#111827'
        $card.BorderBrush = Pennello $col
        $card.BorderThickness = New-Object System.Windows.Thickness(4, 0, 0, 0)
        $card.CornerRadius = New-Object System.Windows.CornerRadius(10)
        $card.Padding = New-Object System.Windows.Thickness(16, 12, 16, 10)
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 12)
        $sp = New-Object System.Windows.Controls.StackPanel
        $h = Nuovo-Testo $cat.Cat.ToUpper() 12 $col -Grassetto
        $h.FontWeight = [System.Windows.FontWeights]::Bold
        [void]$sp.Children.Add($h)

        $grid = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(250)
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        [void]$grid.ColumnDefinitions.Add($c1); [void]$grid.ColumnDefinitions.Add($c2)
        $r = 0
        foreach ($it in $cat.Items) {
            $totale++
            [void]$grid.RowDefinitions.Add((New-Object System.Windows.Controls.RowDefinition))
            # tasto (chip)
            $chip = New-Object System.Windows.Controls.Border
            $chip.Background = Pennello '#0B1120'
            $chip.BorderBrush = Pennello '#334155'
            $chip.BorderThickness = New-Object System.Windows.Thickness(1)
            $chip.CornerRadius = New-Object System.Windows.CornerRadius(5)
            $chip.Padding = New-Object System.Windows.Thickness(7, 1, 7, 2)
            $chip.Margin = New-Object System.Windows.Thickness(0, 2, 10, 2)
            $chip.HorizontalAlignment = 'Left'
            $tk = New-Object System.Windows.Controls.TextBlock
            $tk.Text = $it.K; $tk.FontFamily = 'Consolas'; $tk.FontWeight = [System.Windows.FontWeights]::Bold
            $tk.FontSize = 12; $tk.Foreground = Pennello '#E2E8F0'; $tk.TextWrapping = [System.Windows.TextWrapping]::Wrap
            $chip.Child = $tk
            [System.Windows.Controls.Grid]::SetRow($chip, $r)
            [void]$grid.Children.Add($chip)
            # azione
            $wrapA = New-Object System.Windows.Controls.WrapPanel
            $wrapA.Margin = New-Object System.Windows.Thickness(0, 3, 0, 3)
            $ta = Nuovo-Testo $it.A 12.5 '#CBD5E1' -Acapo
            [void]$wrapA.Children.Add($ta)
            if ($it.C -match '11' -and $it.C -notmatch '10') {
                $b = New-Object System.Windows.Controls.Border
                $b.Background = Pennello '#312E81'; $b.CornerRadius = New-Object System.Windows.CornerRadius(4)
                $b.Padding = New-Object System.Windows.Thickness(5, 0, 5, 1); $b.Margin = New-Object System.Windows.Thickness(6, 1, 0, 0)
                $bt = Nuovo-Testo 'Win 11' 10 '#C4B5FD'
                $b.Child = $bt
                [void]$wrapA.Children.Add($b)
            }
            [System.Windows.Controls.Grid]::SetRow($wrapA, $r)
            [System.Windows.Controls.Grid]::SetColumn($wrapA, 1)
            [void]$grid.Children.Add($wrapA)
            $r++
        }
        [void]$sp.Children.Add($grid)
        $card.Child = $sp
        [void]$panel.Children.Add($card)
    }
    $cont.Text = (L2 "$totale scorciatoie in $($cats.Count) categorie  -  l'etichetta Win 11 indica le scorciatoie disponibili solo su Windows 11" "$totale shortcuts in $($cats.Count) categories  -  the Win 11 tag marks shortcuts available only on Windows 11")

    $area = [System.Windows.SystemParameters]::WorkArea
    $w.WindowStartupLocation = 'Manual'
    $w.Height = [math]::Min($Window.ActualHeight, $area.Height)
    $w.Top = [math]::Max($area.Top, $Window.Top)
    $sinistra = $Window.Left + $Window.ActualWidth + 8
    if ($Window.WindowState -eq 'Maximized' -or ($sinistra + $w.Width) -gt $area.Right) { $sinistra = [math]::Max($area.Left, $area.Right - $w.Width) }
    $w.Left = $sinistra
    $w.Owner = $Window
    $w.Show()
}

# ---------- Eventi dei pulsanti ----------
$BtnHardware.Add_Click({ Apri-Configurazione })
$BtnScorciatoie.Add_Click({ Apri-Scorciatoie })
$BtnDona.Add_Click({ try { Start-Process 'https://paypal.me/RenatoSynergyTool?locale.x=it_IT&country.x=IT' } catch { } })
$BtnEsci.Add_Click({ $Window.Close() })
$RbCompleta.Add_Checked({ Applica-Modalita })
$RbDiagnosi.Add_Checked({ Applica-Modalita })

$BtnConsigliate.Add_Click({ foreach ($op in $Operazioni) { $Check[$op.Id].IsChecked = $op.Default }; Aggiorna-Conteggio })
$BtnTutte.Add_Click({ foreach ($op in $Operazioni) { $Check[$op.Id].IsChecked = $true }; Aggiorna-Conteggio })
$BtnNessuna.Add_Click({ foreach ($op in $Operazioni) { $Check[$op.Id].IsChecked = $false }; Aggiorna-Conteggio })

$BtnCartella.Add_Click({
    $cartella = if ($sync.OutDir -and (Test-Path $sync.OutDir)) { $sync.OutDir } else { $RootDir }
    Start-Process -FilePath explorer.exe -ArgumentList "`"$cartella`""
})
$BtnReport.Add_Click({ if ($sync.HtmlPath -and (Test-Path $sync.HtmlPath)) { Start-Process -FilePath $sync.HtmlPath } })

$BtnStop.Add_Click({
    $sync.Cancel = $true
    $BtnStop.IsEnabled = $false
    $TxtFase.Text = (L2 "Interruzione richiesta: termino l'operazione in corso..." "Stop requested: finishing the current operation...")
})

$BtnAvvia.Add_Click({
    $sel = @(Ottieni-Selezionati)
    if ($sel.Count -eq 0) { return }

    $avanzate = @($Operazioni | Where-Object { $sel -contains $_.Id -and $_.Avanzato } | ForEach-Object { "  •  " + (OpNome $_) })
    $msg = (L2 "Verranno eseguite $($sel.Count) operazioni su questo PC." "$($sel.Count) operations will run on this PC.")
    if ($avanzate.Count -gt 0) { $msg += (L2 "`n`nAttenzione, operazioni avanzate selezionate:" "`n`nWarning, advanced operations selected:") + "`n" + ($avanzate -join "`n") }
    if (-not $ChkConferma.IsChecked -and -not $RbDiagnosi.IsChecked) { $msg += (L2 "`n`nModalità automatica: non verranno chieste altre conferme." "`n`nAutomatic mode: no further confirmations will be asked.") }
    $msg += (L2 "`n`nProcedere?" "`n`nProceed?")
    if ([System.Windows.MessageBox]::Show($Window, $msg, (L2 'Avvio' 'Start'), 'YesNo', 'Warning') -ne 'Yes') { return }

    # Preparazione stato condiviso
    $sync.Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $sync.Step = 0; $sync.TotalSteps = $sel.Count; $sync.StepTitle = 'Avvio...'; $sync.SubPerc = -1
    $sync.Done = $false; $sync.Cancel = $false
    $sync.ConfirmPending = $false; $sync.ConfirmAnswer = $null; $sync.ConfirmText = ''
    $sync.HtmlPath = $null; $sync.Riepilogo = ''

    $nomi = @{}
    foreach ($op in $Operazioni) { $nomi[$op.Id] = (OpNome $op) }
    $cliente = if ([string]::IsNullOrWhiteSpace($TxtCliente.Text)) { $env:COMPUTERNAME } else { $TxtCliente.Text.Trim() }
    $azienda = if ([string]::IsNullOrWhiteSpace($TxtAzienda.Text)) { (L2 'Assistenza Tecnica IT' 'IT Support') } else { $TxtAzienda.Text.Trim() }
    $cfg = @{
        RootDir      = $RootDir
        Lang         = $Lang
        Selezionati  = $sel
        Nomi         = $nomi
        Azienda      = $azienda
        Cliente      = $cliente
        Nota         = $TxtNota.Text
        HardwareScript = $HardwareScript.ToString()
        Scorciatoie    = $(if ($Lang -eq 'en') { $DatiScorciatoieEn } else { $DatiScorciatoie })
        SoloDiagnosi = [bool]$RbDiagnosi.IsChecked
        Conferma     = ([bool]$ChkConferma.IsChecked -and -not [bool]$RbDiagnosi.IsChecked)
    }

    # Interfaccia in modalita' "esecuzione"
    $RtbLog.Document.Blocks.Clear()
    $PbGlobale.Foreground = Pennello '#3B82F6'
    $TxtPercGlob.Foreground = Pennello '#60A5FA'
    $PanelSinistro.IsEnabled = $false
    $BtnAvvia.IsEnabled = $false
    $BtnReport.IsEnabled = $false
    $BtnStop.IsEnabled = $true
    $UI.Running = $true
    $UI.Sw.Restart()

    # Avvio del lavoro in background
    $UI.Rs = [runspacefactory]::CreateRunspace()
    $UI.Rs.ApartmentState = 'STA'
    $UI.Rs.ThreadOptions = 'ReuseThread'
    $UI.Rs.Open()
    $UI.Rs.SessionStateProxy.SetVariable('sync', $sync)
    $UI.Rs.SessionStateProxy.SetVariable('cfg', $cfg)
    $UI.Ps = [powershell]::Create()
    $UI.Ps.Runspace = $UI.Rs
    [void]$UI.Ps.AddScript($WorkerScript.ToString())
    $UI.Handle = $UI.Ps.BeginInvoke()
    $Timer.Start()
})

$Window.Add_Closing({
    param($s, $e)
    if ($UI.Running) {
        $r = [System.Windows.MessageBox]::Show($Window, (L2 "La manutenzione è ancora in corso.`nChiudendo ora, l'operazione attuale potrebbe restare a metà e il report non verrà generato.`n`nChiudere comunque?" "Maintenance is still running.`nClosing now may leave the current operation half-done and the report will not be generated.`n`nClose anyway?"), (L2 'Chiudere?' 'Close?'), 'YesNo', 'Warning')
        if ($r -ne 'Yes') { $e.Cancel = $true } else { $sync.Cancel = $true }
    }
})

$Window.Add_ContentRendered({ Carica-Kpi })

# ---------- Orologio data/ora in alto ----------
$TxtDataOra.Text = (Get-Date).ToString('dd/MM/yyyy  HH:mm:ss')
$ClockTimer = New-Object System.Windows.Threading.DispatcherTimer
$ClockTimer.Interval = [TimeSpan]::FromSeconds(1)
$ClockTimer.Add_Tick({ $TxtDataOra.Text = (Get-Date).ToString('dd/MM/yyyy  HH:mm:ss') })
$ClockTimer.Start()

# ---------- Avvio ----------
$TxtCliente.Text = $env:COMPUTERNAME
$TxtSottotitolo.Text = "Computer: $env:COMPUTERNAME"
Applica-Modalita
# Riduce a icona la finestra nera della console (resta disponibile se serve leggere un errore)
try {
    Add-Type -Name Console -Namespace ManutenzioneUI -ErrorAction Stop -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr hWnd, int nCmdShow);
'@
    [void][ManutenzioneUI.Console]::ShowWindow([ManutenzioneUI.Console]::GetConsoleWindow(), 6)
}
catch { }

# ---------- Logo nel copyright (immagine incorporata, nessun file esterno) ----------
$LogoFooterB64 = @'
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
'@
try {
    $bytes = [Convert]::FromBase64String(($LogoFooterB64 -replace '\s', ''))
    $ms = New-Object System.IO.MemoryStream(, $bytes)
    $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
    $bmp.BeginInit(); $bmp.CacheOption = 'OnLoad'; $bmp.StreamSource = $ms; $bmp.EndInit(); $bmp.Freeze()
    $ImgFooter.Source = $bmp
}
catch { }

# ---------- Icona dell'app (incorporata) ----------
$IconB64 = @'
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
'@
try {
    $ib = [Convert]::FromBase64String(($IconB64 -replace '\s', ''))
    $ims = New-Object System.IO.MemoryStream(, $ib)
    $ibmp = New-Object System.Windows.Media.Imaging.BitmapImage
    $ibmp.BeginInit(); $ibmp.CacheOption = 'OnLoad'; $ibmp.StreamSource = $ims; $ibmp.EndInit(); $ibmp.Freeze()
    $Window.Icon = $ibmp
}
catch { }

[void]$Window.ShowDialog()
exit 0

<#
.SYNOPSIS
    Toont welke applicaties een update hebben en kan per app vragen of je wilt updaten.
    Gebruikt winget (Windows Package Manager).

    STANDAARD draait het script in KIJKMODUS: er wordt niets geinstalleerd.
    Updaten gebeurt alleen met de optie -Update EN beheerdersrechten.
    Met -ExportList maak je een lijst van de gevonden updates (bewerkbaar tekstbestand).
    Met -ImportList worden ALLEEN de apps op die lijst getoond/bijgewerkt.
    Alles wordt vastgelegd in een logbestand.

.PARAMETER Update
    Schakel updatemodus in: het script vraagt per app of die bijgewerkt mag worden.
    Werkt alleen als het script als beheerder draait.

.PARAMETER ExportList
    Schrijf de gevonden updates naar dit bestand (een app per regel: Id;Naam;Huidig;Nieuw).
    Verwijder regels of zet een # ervoor voor apps die je niet wilt updaten.

.PARAMETER ImportList
    Gebruik dit bestand als filter: alleen apps op de lijst worden getoond en bijgewerkt.
    Per regel telt alleen het Id (het deel voor de eerste ;). Regels met # worden genegeerd.

.PARAMETER IncludeUnknown
    Toon ook apps waarvan winget de huidige versie niet kent.

.PARAMETER LogPath
    Pad van het logbestand. Standaard: Update-Apps.log naast het script.

.EXAMPLE
    .\Update-Apps.ps1
    (kijkmodus)

.EXAMPLE
    .\Update-Apps.ps1 -ExportList .\apps.txt
    (kijkmodus, en maakt de lijst apps.txt)

.EXAMPLE
    .\Update-Apps.ps1 -Update -ImportList .\apps.txt
    (updatemodus als beheerder, alleen apps uit apps.txt)
#>
param(
    [switch]$Update,
    [string]$ExportList,
    [string]$ImportList,
    [switch]$IncludeUnknown,
    [string]$LogPath
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# --- Logboek ---------------------------------------------------------------
$logPathGegeven = -not [string]::IsNullOrWhiteSpace($LogPath)
if (-not $logPathGegeven) {
    $logDir = if ($PSScriptRoot) { $PSScriptRoot } else { $env:USERPROFILE }
    $LogPath = Join-Path $logDir "Update-Apps.log"
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARN", "FOUT", "OK")][string]$Level = "INFO",
        [ConsoleColor]$Color = [ConsoleColor]::Gray,
        [switch]$NoConsole
    )
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    try {
        Add-Content -Path $LogPath -Value "$stamp [$Level] $Message" -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Host "Kan niet naar het logbestand schrijven: $LogPath" -ForegroundColor Red
    }
    if (-not $NoConsole) { Write-Host $Message -ForegroundColor $Color }
}

$ScriptNaam = if ($PSCommandPath) { Split-Path $PSCommandPath -Leaf } else { "Update-Apps.ps1" }
$exportGegeven = -not [string]::IsNullOrWhiteSpace($ExportList)
$importGegeven = -not [string]::IsNullOrWhiteSpace($ImportList)

Write-Log "==================== Start Update-Apps ====================" -NoConsole
Write-Log "Gebruiker: $env:USERNAME | Computer: $env:COMPUTERNAME" -NoConsole
Write-Log "Opties: Update=$($Update.IsPresent) ExportList=$ExportList ImportList=$ImportList IncludeUnknown=$($IncludeUnknown.IsPresent) LogPath=$LogPath" -NoConsole

# --- Controles -------------------------------------------------------------
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Log "winget is niet gevonden. Installeer 'App Installer' via de Microsoft Store." -Level FOUT -Color Red
    exit 1
}

# Invoerlijst inlezen en controleren (voordat er iets gebeurt)
$lijstIds = @()
if ($importGegeven) {
    if (-not (Test-Path -LiteralPath $ImportList -PathType Leaf)) {
        Write-Log "De lijst om te importeren bestaat niet: $ImportList" -Level FOUT -Color Red
        exit 1
    }
    $lijstIds = @(
        Get-Content -LiteralPath $ImportList -Encoding UTF8 |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and -not $_.StartsWith("#") } |
            ForEach-Object { ($_ -split ';')[0].Trim() } |
            Where-Object { $_ }
    )
    if ($lijstIds.Count -eq 0) {
        Write-Log "De lijst bevat geen apps (lege regels en regels met # tellen niet mee): $ImportList" -Level FOUT -Color Red
        exit 1
    }
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# Updaten mag alleen met -Update EN beheerdersrechten. Anders: kijkmodus.
$updateMode = ($Update.IsPresent -and $isAdmin)

# --- Melding: in welke modus start het script? ----------------------------
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkGray
if ($isAdmin) {
    Write-Log "Beheerdersrechten: JA" -Level INFO -Color Green
} else {
    Write-Log "Beheerdersrechten: NEE" -Level WARN -Color Yellow
}

if ($updateMode) {
    Write-Log "MODUS: UPDATE" -Color Cyan
    Write-Log "Het script start met beheerdersrechten en de optie -Update is opgegeven." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont eerst alle beschikbare updates en vraagt daarna per app of die geinstalleerd mag worden (Ja / Nee / Alles hierna / Stoppen). Er wordt niets geinstalleerd zonder jouw bevestiging, behalve na de keuze 'Alles hierna'." -Color Gray
}
elseif ($isAdmin -and -not $Update.IsPresent) {
    Write-Log "MODUS: KIJKEN (standaard)" -Level WARN -Color Yellow
    Write-Log "Het script start met beheerdersrechten, maar de optie -Update is niet opgegeven." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Wil je wel updaten? Start het script opnieuw met: .\$ScriptNaam -Update" -Color Gray
}
elseif (-not $isAdmin -and $Update.IsPresent) {
    Write-Log "MODUS: KIJKEN (updaten niet mogelijk)" -Level WARN -Color Yellow
    Write-Log "De optie -Update is opgegeven, maar het script start zonder beheerdersrechten." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Start PowerShell als beheerder (rechtermuisklik op Start > Terminal (beheerder)) en voer het script daar opnieuw uit met -Update." -Color Gray
}
else {
    Write-Log "MODUS: KIJKEN (standaard)" -Level WARN -Color Yellow
    Write-Log "Het script start zonder beheerdersrechten en zonder de optie -Update." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Wil je updaten? Start PowerShell als beheerder en voer uit: .\$ScriptNaam -Update" -Color Gray
}

if ($importGegeven) {
    Write-Log "FILTER: alleen de $($lijstIds.Count) app(s) uit de lijst '$ImportList' worden getoond en bijgewerkt. Alle andere apps worden genegeerd." -Color Cyan
}
if ($exportGegeven) {
    Write-Log "EXPORT: de gevonden updates worden opgeslagen in '$ExportList'." -Color Cyan
}
Write-Host "============================================================" -ForegroundColor DarkGray

# --- Info over opties die niet zijn meegegeven ----------------------------
$opties = @(
    @{ Naam = "Update"; Gegeven = $Update.IsPresent
       Tekst = "Installeert updates, met per app een vraag om bevestiging. Werkt alleen als beheerder. Zonder deze optie blijft het script in kijkmodus." },
    @{ Naam = "ExportList"; Gegeven = $exportGegeven
       Tekst = "Slaat de gevonden updates op in een tekstbestand, bijvoorbeeld -ExportList .\apps.txt. Die lijst kun je aanpassen en daarna gebruiken met -ImportList." },
    @{ Naam = "ImportList"; Gegeven = $importGegeven
       Tekst = "Gebruikt een lijst als filter, bijvoorbeeld -ImportList .\apps.txt. Alleen apps op die lijst worden getoond en bijgewerkt. Zonder deze optie worden alle gevonden updates meegenomen." },
    @{ Naam = "IncludeUnknown"; Gegeven = $IncludeUnknown.IsPresent
       Tekst = "Toont ook apps waarvan winget de huidige versie niet kent. Zonder deze optie ontbreken die in de lijst." },
    @{ Naam = "LogPath"; Gegeven = $logPathGegeven
       Tekst = "Kies zelf waar het logbestand komt, bijvoorbeeld -LogPath D:\Logs\updates.log. Nu: $LogPath" }
)
$nietGegeven = @($opties | Where-Object { -not $_.Gegeven })
if ($nietGegeven.Count -gt 0) {
    Write-Host ""
    Write-Log "Opties die je niet hebt meegegeven:" -Color Cyan
    foreach ($o in $nietGegeven) {
        Write-Log ("  -{0,-15} {1}" -f $o.Naam, $o.Tekst) -Color Gray
    }
    Write-Log "Voorbeeld: .\$ScriptNaam -Update -ImportList .\apps.txt" -Color DarkGray
}
Write-Host ""
Write-Host "Logbestand: $LogPath" -ForegroundColor DarkGray
Write-Host ""

# --- Updates ophalen -------------------------------------------------------
Write-Log "Zoeken naar beschikbare updates..." -Color Cyan
$wingetArgs = @("upgrade", "--accept-source-agreements")
if ($IncludeUnknown) { $wingetArgs += "--include-unknown" }
$lines = & winget @wingetArgs 2>&1 | Out-String -Stream

# Zoek de scheidingslijn (-----); de regel erboven is de kop met kolomnamen.
$sepIndex = -1
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^-{5,}\s*$') { $sepIndex = $i; break }
}
if ($sepIndex -lt 1) {
    Write-Log "Geen updates gevonden (of de uitvoer van winget kon niet worden gelezen)." -Level OK -Color Green
    if ($exportGegeven) { Write-Log "Er is geen lijst gemaakt omdat er geen updates zijn." -Level WARN -Color Yellow }
    exit 0
}

# Kolomposities bepalen uit de kop (werkt ook bij een Nederlandstalige winget)
$header = $lines[$sepIndex - 1]
$cols = [regex]::Matches($header, '\S+') | ForEach-Object { $_.Index }
if ($cols.Count -lt 4) {
    Write-Log "Kon de kolommen van winget niet herkennen." -Level FOUT -Color Red
    exit 1
}
$idStart  = $cols[1]
$verStart = $cols[2]
$avlStart = $cols[3]
$srcStart = if ($cols.Count -ge 5) { $cols[4] } else { -1 }

function Get-Part([string]$line, [int]$start, [int]$end) {
    if ($start -ge $line.Length) { return "" }
    if ($end -lt 0 -or $end -gt $line.Length) { $end = $line.Length }
    return $line.Substring($start, $end - $start).Trim()
}

$alleApps = @()
for ($i = $sepIndex + 1; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ([string]::IsNullOrWhiteSpace($line)) {
        if ($alleApps.Count -gt 0) { break } else { continue }
    }
    if ($line -match '^\d+\s.*\.$') { break }   # samenvattingsregel, bv. "5 upgrades available."
    if ($line.Length -le $avlStart) { continue }

    $id = Get-Part $line $idStart $verStart
    if ([string]::IsNullOrWhiteSpace($id) -or $id -match '\s') { continue }

    $alleApps += [pscustomobject]@{
        Naam   = Get-Part $line 0 $idStart
        Id     = $id
        Huidig = Get-Part $line $verStart $avlStart
        Nieuw  = Get-Part $line $avlStart $srcStart
    }
}

if ($alleApps.Count -eq 0) {
    Write-Log "Alle applicaties zijn up-to-date." -Level OK -Color Green
    if ($exportGegeven) { Write-Log "Er is geen lijst gemaakt omdat er geen updates zijn." -Level WARN -Color Yellow }
    exit 0
}

# --- Filteren met de invoerlijst -------------------------------------------
$apps = $alleApps
if ($importGegeven) {
    $apps = @($alleApps | Where-Object { $lijstIds -contains $_.Id })

    foreach ($a in @($alleApps | Where-Object { $lijstIds -notcontains $_.Id })) {
        Write-Log "Niet op de lijst, genegeerd: $($a.Naam) [$($a.Id)]" -NoConsole
    }
    $gevondenIds = @($alleApps | ForEach-Object { $_.Id })
    $zonderUpdate = @($lijstIds | Where-Object { $gevondenIds -notcontains $_ })
    if ($zonderUpdate.Count -gt 0) {
        Write-Log "Op de lijst, maar zonder beschikbare update (al up-to-date of onbekend bij winget):" -Level INFO -Color DarkGray
        foreach ($z in $zonderUpdate) { Write-Log "  - $z" -Color DarkGray }
        Write-Host ""
    }
    Write-Log "$($alleApps.Count) update(s) gevonden, waarvan $($apps.Count) op de lijst." -Color Cyan
}

# --- Lijst exporteren ------------------------------------------------------
if ($exportGegeven) {
    if ($apps.Count -eq 0) {
        Write-Log "Er is geen lijst gemaakt: er zijn geen apps om te exporteren." -Level WARN -Color Yellow
    } else {
        $uitvoer = @(
            "# Update-Apps lijst - gemaakt op $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
            "# Formaat per regel: Id;Naam;Huidige versie;Nieuwe versie",
            "# Verwijder een regel, of zet er een # voor, om die app NIET te updaten.",
            "# Gebruik de lijst daarna met: .\$ScriptNaam -Update -ImportList `"$ExportList`""
        )
        foreach ($a in $apps) { $uitvoer += "$($a.Id);$($a.Naam);$($a.Huidig);$($a.Nieuw)" }
        try {
            Set-Content -LiteralPath $ExportList -Value $uitvoer -Encoding UTF8 -ErrorAction Stop
            $volledig = (Resolve-Path -LiteralPath $ExportList).Path
            Write-Log "Lijst met $($apps.Count) app(s) opgeslagen in: $volledig" -Level OK -Color Green
        } catch {
            Write-Log "Kon de lijst niet opslaan in '$ExportList': $($_.Exception.Message)" -Level FOUT -Color Red
        }
    }
}

# --- Overzicht -------------------------------------------------------------
if ($apps.Count -eq 0) {
    Write-Log "Geen van de apps op de lijst heeft een update beschikbaar." -Level OK -Color Green
    Write-Log "==================== Einde ====================" -NoConsole
    exit 0
}

Write-Host ""
Write-Log "$($apps.Count) applicatie(s) kunnen worden bijgewerkt:" -Color Cyan
foreach ($a in $apps) {
    Write-Log "  - $($a.Naam) [$($a.Id)]: $($a.Huidig) -> $($a.Nieuw)" -NoConsole
}
$apps | Format-Table Naam, Huidig, Nieuw -AutoSize | Out-String | Write-Host

if (-not $updateMode) {
    Write-Log "Kijkmodus: er is niets geinstalleerd." -Level WARN -Color Yellow
    if ($isAdmin) {
        Write-Log "Wil je deze updates installeren? Start opnieuw met: .\$ScriptNaam -Update" -Color Gray
    } else {
        Write-Log "Wil je deze updates installeren? Start PowerShell als beheerder en voer uit: .\$ScriptNaam -Update" -Color Gray
    }
    if (-not $exportGegeven -and -not $importGegeven) {
        Write-Log "Alleen bepaalde apps updaten? Maak eerst een lijst met -ExportList .\apps.txt, pas die aan en gebruik hem met -ImportList .\apps.txt" -Color Gray
    }
    Write-Log "==================== Einde (kijkmodus) ====================" -NoConsole
    exit 0
}

# --- Per app vragen (alleen in updatemodus) --------------------------------
$alles = $false
$gelukt = 0; $mislukt = 0; $overgeslagen = 0
$teller = 0
$gestopt = $false

foreach ($app in $apps) {
    $teller++
    $doen = $alles

    if (-not $alles) {
        Write-Host "[$teller/$($apps.Count)] $($app.Naam)  ($($app.Huidig) -> $($app.Nieuw))" -ForegroundColor Yellow
        while ($true) {
            $antwoord = (Read-Host "Updaten? [J]a / [N]ee / [A]lles hierna / [S]toppen").Trim().ToLower()
            if ($antwoord -in @("j", "ja", "y", "yes"))   { $doen = $true;  break }
            if ($antwoord -in @("n", "nee", "no"))        { $doen = $false; break }
            if ($antwoord -in @("a", "alles", "all"))     { $doen = $true; $alles = $true; break }
            if ($antwoord -in @("s", "stop", "stoppen"))  { $gestopt = $true; break }
            Write-Host "Kies J, N, A of S." -ForegroundColor DarkGray
        }
        if ($gestopt) { Write-Log "Gestopt door gebruiker." -Level WARN -Color Yellow; break }
    }

    if ($doen) {
        Write-Log "Bijwerken: $($app.Naam) [$($app.Id)] $($app.Huidig) -> $($app.Nieuw)" -Color Cyan

        # Uitvoer live tonen en in het log zetten; spinner- en voortgangsregels worden weggefilterd
        & winget upgrade --id $app.Id --exact --silent --accept-package-agreements --accept-source-agreements 2>&1 |
            ForEach-Object {
                $t = "$_".TrimEnd()
                if ($t -match '^\s*[-\\|/]?\s*$') { return }
                if ($t -match '[\u2580-\u259F]')  { return }
                Write-Host $t
                Write-Log "    winget: $t" -NoConsole
            }
        $code = $LASTEXITCODE

        if ($code -eq 0) {
            $gelukt++
            Write-Log "Gelukt: $($app.Naam)" -Level OK -Color Green
        } else {
            $mislukt++
            Write-Log "Mislukt: $($app.Naam) (exitcode $code). Sluit de app als die open staat, of probeer het handmatig." -Level FOUT -Color Red
        }
        Write-Host ""
    } else {
        $overgeslagen++
        Write-Log "Overgeslagen: $($app.Naam)" -NoConsole
    }
}

# --- Samenvatting ----------------------------------------------------------
Write-Host "----------------------------------------"
Write-Log "Klaar. Gelukt: $gelukt | Mislukt: $mislukt | Overgeslagen: $overgeslagen" -Color White
Write-Log "==================== Einde ====================" -NoConsole
Write-Host "Logbestand: $LogPath" -ForegroundColor DarkGray

# Update-Apps

Een PowerShell-script (met .cmd-starters) dat met **winget** laat zien welke Windows-applicaties een update hebben en je **per app** laat kiezen of die bijgewerkt wordt. Je kunt de gevonden updates exporteren naar een lijst, die lijst aanpassen en daarna alleen de apps op die lijst bijwerken.

## Kenmerken

- **Standaard kijkmodus**: zonder extra opties wordt er niets geïnstalleerd.
- **Beheerderscontrole**: updaten werkt alleen met `-Update` én beheerdersrechten, of met `-AllowNonAdmin` voor apps in je eigen gebruikersaccount. Bij elke start meldt het script duidelijk in welke modus het draait, en onder welk account.
- **Per app bevestigen**: Ja / Nee / Alles hierna / Stoppen.
- **Lijsten**: exporteer de gevonden updates (`-ExportList`) en gebruik een lijst als filter (`-ImportList`).
- **Aparte bestanden per account**: logboek en uitvoer krijgen automatisch `_admin` of `_user` in de naam, zodat de resultaten van beide accounts niet door elkaar lopen.
- **Logboek** met datum en tijd, inclusief de uitvoer van winget.
- Uitleg over de opties die je niet hebt meegegeven.

## Vereisten

- Windows 10 (1809 of nieuwer) of Windows 11
- [winget](https://learn.microsoft.com/windows/package-manager/winget/) (onderdeel van "App Installer"). Controleer met `winget --version`.
- Windows PowerShell 5.1 of nieuwer (standaard aanwezig)
- Beheerdersrechten, alleen om updates te installeren die dat nodig hebben

## Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `Update-Apps.ps1` | Het hoofdscript |
| `Update-Apps-view.cmd` | Kijkmodus: toont de updates en maakt een lijst (`apps_admin.txt` of `apps_user.txt`) |
| `Update-Apps-update_admin.cmd` | Alle gevonden updates, per app bevestigen. **Als administrator** starten |
| `Update-Apps-update_user.cmd` | Alle gevonden updates in je eigen account, per app bevestigen. **Normaal** starten |
| `Update-Apps-from_list_admin.cmd` | Alleen de apps uit `apps-to-update-admin.txt`. **Als administrator** starten |
| `Update-Apps-from_list_user.cmd` | Alleen de apps uit `apps-to-update-user.txt`. **Normaal** starten |
| `apps.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt |
| `apps-to-update-admin.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst voor updates als administrator |
| `apps-to-update-user.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst voor apps in je eigen gebruikersaccount |
| `.gitignore` | Houdt je persoonlijke `.txt`-lijsten en logbestanden uit Git |
| `.gitattributes` | Regeleinden (o.a. CRLF voor `.cmd`-bestanden) |
| `LICENSE` | MIT-licentie |

## Snel starten

1. Download of clone de repository naar een map waar je schrijfrechten hebt (dus niet `C:\Program Files`).
2. Kijk welke updates er zijn (kijkmodus, installeert niets): dubbelklik op `Update-Apps-view.cmd`, of:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1
   ```

3. Wil je updaten? Start PowerShell **als beheerder** (rechtermuisklik op Start, dan *Terminal (beheerder)*), ga naar de map en voer uit:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1 -Update
   ```

   Of start `Update-Apps-update_admin.cmd` als administrator.

`-ExecutionPolicy Bypass` geldt alleen voor die ene run. Je hoeft geen systeeminstelling te wijzigen.

## Modi

| Beheerder | `-Update` | Modus | Wat er gebeurt |
|---|---|---|---|
| Ja | Ja | **Update** | Toont de updates en vraagt per app om bevestiging |
| Ja | Nee | Kijken | Toont alleen de updates (standaard) |
| Nee | Ja | Kijken | Updaten is niet mogelijk, het script legt uit hoe je als beheerder start (of gebruik `-AllowNonAdmin`) |
| Nee | Nee | Kijken | Toont alleen de updates (standaard) |

## Opties

| Optie | Uitleg |
|---|---|
| `-Update` | Schakelt updatemodus in. Werkt alleen als beheerder |
| `-AllowNonAdmin` | Staat `-Update` ook zonder beheerdersrechten toe, voor apps in je eigen gebruikersaccount (zie [Apps van meerdere gebruikersaccounts](#apps-van-meerdere-gebruikersaccounts)) |
| `-ExportList <pad>` | Schrijft de gevonden updates naar een tekstbestand. Er komt `_admin` of `_user` in de naam (zie [Bestandsnamen](#bestandsnamen-_admin-en-_user)) |
| `-ImportList <pad>` | Gebruikt een lijst als filter: alleen apps op de lijst worden getoond en bijgewerkt. Deze naam blijft ongewijzigd |
| `-IncludeUnknown` | Toont ook apps waarvan winget de huidige versie niet kent |
| `-LogPath <pad>` | Kies zelf waar het logbestand komt (standaard `Update-Apps_admin.log` of `Update-Apps_user.log` naast het script) |

Opties kun je combineren:

```powershell
.\Update-Apps.ps1 -Update -ImportList .\apps-to-update-admin.txt -IncludeUnknown -LogPath D:\Logs\updates.log
```

## Bestandsnamen: `_admin` en `_user`

Het script voegt aan de naam van het **logboek** en van de **uitvoer** (`-ExportList`) automatisch een achtervoegsel toe, afhankelijk van hoe het is gestart:

| Gestart | Achtervoegsel | Lijst (`-ExportList .\apps.txt`) | Logboek |
|---|---|---|---|
| Met beheerdersrechten (als administrator) | `_admin` | `apps_admin.txt` | `Update-Apps_admin.log` |
| Zonder beheerdersrechten | `_user` | `apps_user.txt` | `Update-Apps_user.log` |

- Het achtervoegsel komt voor de extensie en geldt **altijd**, ook voor een eigen naam: `-LogPath D:\Logs\updates.log` wordt `D:\Logs\updates_admin.log`.
- Staat het juiste achtervoegsel er al in (`apps_user.txt` als je normaal draait), dan wordt het niet dubbel toegevoegd.
- Het script meldt bij de start welke naam het gebruikt, en waarschuwt als het de opgegeven naam heeft aangepast.
- Het achtervoegsel hangt af van de **rechten van het draaiende proces**, niet van de naam van het account. Een administratoraccount dat niet als administrator is gestart, geeft dus `_user`.
- Een lijst die je zelf met `-ImportList` opgeeft, krijgt **geen** achtervoegsel: dat is invoer, geen uitvoer.
- De lijst bevat bovenaan een regel `Gemaakt als: <account> (type: admin of user)`.

## Werken met lijsten

Zo update je alleen de apps die je zelf kiest:

1. **Exporteer** de gevonden updates (kijkmodus). Doe dit in elk account waarvoor je lijsten wilt maken:

   ```powershell
   .\Update-Apps.ps1 -ExportList .\apps.txt
   ```

   Dat maakt `apps_admin.txt` of `apps_user.txt`. Dubbelklikken op `Update-Apps-view.cmd` doet hetzelfde.

2. **Maak je eigen lijst.** Kopieer `apps-to-update-admin.txt.TEMPLATE` naar `apps-to-update-admin.txt` (en eventueel `apps-to-update-user.txt.TEMPLATE` naar `apps-to-update-user.txt`) en zet daarin de regels uit de geëxporteerde lijst van de apps die je wilt bijwerken.
3. **Update alleen die apps:**

   ```powershell
   .\Update-Apps.ps1 -Update -ImportList .\apps-to-update-admin.txt
   ```

   Of start `Update-Apps-from_list_admin.cmd` als administrator (zie [De .cmd-bestanden](#de-cmd-bestanden)).

### Formaat van een lijst

Een app per regel:

```
Id;Naam;Huidige versie;Nieuwe versie
```

Alleen het **Id** (het deel voor de eerste `;`) telt, dus een regel met alleen `Mozilla.Firefox` werkt ook. Regels die met `#` beginnen en lege regels worden genegeerd. Een Id vind je met `winget list` of `winget search <naam>`. Meer uitleg staat in de `.TEMPLATE`-bestanden.

Apps op de lijst zonder beschikbare update worden overgeslagen en in het log vermeld. Een lijst die ontbreekt of leeg is geeft een foutmelding voordat er iets gebeurt.

## Apps van meerdere gebruikersaccounts

`winget` ziet alleen de apps van het account **waaronder het script draait**, plus de apps die voor de hele computer zijn geïnstalleerd. Gebruik je een apart administratoraccount (je moet bij *Als administrator uitvoeren* een wachtwoord invullen), dan draait het script onder dat account en ziet het de apps die alleen in je gewone account staan **niet**. Staan zulke apps op je lijst, dan worden ze niet gevonden en dus niet bijgewerkt. Het script toont bij elke start onder welk account het draait, en geeft een tip als apps op de lijst niet worden gevonden.

Heeft je gewone account zelf beheerdersrechten (een UAC-melding met alleen *Ja/Nee*), dan draait *Als administrator uitvoeren* onder hetzelfde account en speelt dit niet.

**Werk met twee lijsten:**

| Lijst | Voor | Starten |
|---|---|---|
| `apps-to-update-admin.txt` | Apps voor de hele computer, en apps in het administratoraccount | `Update-Apps-from_list_admin.cmd` **als administrator** |
| `apps-to-update-user.txt` | Apps in je eigen gebruikersaccount | `Update-Apps-from_list_user.cmd` **normaal** (dubbelklik), met `-AllowNonAdmin` |

Zo bepaal je welke app waar hoort: start `Update-Apps-view.cmd` één keer normaal (geeft `apps_user.txt`) en één keer als administrator (geeft `apps_admin.txt`), en vergelijk de lijsten. Een app in **beide** lijsten is voor de hele computer, een app **alleen** in `apps_user.txt` hoort op de gebruikerslijst. Zie `apps-to-update-user.txt.TEMPLATE`.

Zonder beheerdersrechten kunnen apps die voor de hele computer zijn geïnstalleerd mislukken of een UAC-melding geven. Zet zulke apps op de lijst voor de beheerder.

## De .cmd-bestanden

| Bestand | Starten | Wat het doet | Uitvoer |
|---|---|---|---|
| `Update-Apps-view.cmd` | Normaal **of** als administrator | Kijkmodus, maakt een lijst met updates | `apps_user.txt` / `apps_admin.txt` en het log |
| `Update-Apps-update_admin.cmd` | **Als administrator** | `-Update`: alle gevonden updates, per app bevestigen | `Update-Apps_admin.log` |
| `Update-Apps-update_user.cmd` | **Normaal** | `-Update -AllowNonAdmin`: alle gevonden updates in je eigen account | `Update-Apps_user.log` |
| `Update-Apps-from_list_admin.cmd` | **Als administrator** | `-Update -ImportList apps-to-update-admin.txt` | `Update-Apps_admin.log` |
| `Update-Apps-from_list_user.cmd` | **Normaal** | `-Update -AllowNonAdmin -ImportList apps-to-update-user.txt` | `Update-Apps_user.log` |

Klik voor de administrator-varianten met rechts op het bestand en kies **Als administrator uitvoeren**. Alle bestanden gaan zelf naar de map waar ze staan (ook als Windows ze start in `C:\Windows\System32`), dus `Update-Apps.ps1` en de lijsten moeten in dezelfde map staan.

## Logboek

Standaard schrijft het script naar `Update-Apps_admin.log` of `Update-Apps_user.log` in de map van het script (zie [Bestandsnamen](#bestandsnamen-_admin-en-_user)). Bij elke run komt er bij:

- de gebruiker, computer, of er beheerdersrechten waren, het achtervoegsel en de gekozen opties
- in welke modus het draaide
- de gevonden updates (oude en nieuwe versie)
- per update of die is gelukt of mislukt, met de uitvoer van winget en de exitcode
- overgeslagen apps en een eventuele stop door de gebruiker

## Veelvoorkomende problemen

| Probleem | Oplossing |
|---|---|
| "Het uitvoeren van scripts is uitgeschakeld" | Start het script met `-ExecutionPolicy Bypass` (zie Snel starten) of via een .cmd-bestand. Heb je het gedownload, probeer dan eerst `Unblock-File .\Update-Apps.ps1` |
| Een app op mijn lijst wordt niet bijgewerkt, terwijl hij in mijn gewone account wel een update heeft | Je draait het script waarschijnlijk als een ander account (administrator). Zie [Apps van meerdere gebruikersaccounts](#apps-van-meerdere-gebruikersaccounts) |
| Ik vind mijn lijst of logbestand niet | De naam heeft `_admin` of `_user` gekregen. Zoek naar `apps_admin.txt`, `apps_user.txt` en `Update-Apps_*.log` in de map van het script |
| "winget is niet gevonden" | Installeer of update *App Installer* via de Microsoft Store |
| Een update mislukt | Sluit de app als die open staat en probeer opnieuw. In het log staat de uitvoer van winget en de exitcode. Handmatig proberen kan met `winget upgrade --id <Id>` |
| Een app staat niet in de lijst | Hij is niet via winget geïnstalleerd of winget kent de versie niet. Probeer `-IncludeUnknown` |
| "Kon de kolommen van winget niet herkennen" | De uitvoer van winget is anders dan verwacht. Open een issue en voeg de uitvoer van `winget upgrade` toe |

## Let op

- Het script installeert updates met `--silent` en accepteert daarbij automatisch de **pakket- en bronovereenkomsten** van winget. Lees die zo nodig vooraf met `winget show <Id>`.
- De uitvoer van `winget upgrade` wordt gelezen op basis van kolomposities. Als winget de opmaak verandert, kan dat de herkenning beïnvloeden.
- Gebruik op eigen risico en controleer de lijst voordat je bevestigt.

## Privacy en Git

Je eigen lijsten (`apps_admin.txt`, `apps_user.txt`, `apps-to-update-admin.txt`, `apps-to-update-user.txt`) en de logbestanden bevatten welke software je hebt geïnstalleerd. Het meegeleverde `.gitignore` sluit daarom alle `.txt`- en `.log`-bestanden uit. De `.TEMPLATE`-bestanden worden wel meegenomen.

## Licentie

Dit project valt onder de [MIT-licentie](LICENSE).

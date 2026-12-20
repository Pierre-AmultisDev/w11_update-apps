# Update-Apps

Een PowerShell-script (met een .cmd-starter) dat met **winget** laat zien welke Windows-applicaties een update hebben en je **per app** laat kiezen of die bijgewerkt wordt. Je kunt de gevonden updates exporteren naar een lijst, die lijst aanpassen en daarna alleen de apps op die lijst bijwerken.

## Kenmerken

- **Standaard kijkmodus**: zonder extra opties wordt er niets geïnstalleerd.
- **Beheerderscontrole**: updaten werkt alleen met `-Update` én beheerdersrechten. Bij elke start meldt het script duidelijk in welke modus het draait en waarom.
- **Per app bevestigen**: Ja / Nee / Alles hierna / Stoppen.
- **Lijsten**: exporteer de gevonden updates (`-ExportList`) en gebruik een lijst als filter (`-ImportList`).
- **Logboek** met datum en tijd, inclusief de uitvoer van winget.
- Uitleg over de opties die je niet hebt meegegeven.

## Vereisten

- Windows 10 (1809 of nieuwer) of Windows 11
- [winget](https://learn.microsoft.com/windows/package-manager/winget/) (onderdeel van "App Installer"). Controleer met `winget --version`.
- Windows PowerShell 5.1 of nieuwer (standaard aanwezig)
- Beheerdersrechten, alleen om updates te installeren

## Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `Update-Apps.ps1` | Het hoofdscript |
| `Update-Apps-from_list.cmd` | Start het script in updatemodus met je lijst (`apps-to-update.txt`). Werkt ook als administrator, in de map waar het bestand staat |
| `apps.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt |
| `apps-to-update.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst met apps die bijgewerkt mogen worden |
| `.gitignore` | Houdt je persoonlijke `.txt`-lijsten en logbestanden uit Git |
| `LICENSE` | MIT-licentie |

## Snel starten

1. Download of clone de repository naar een map waar je schrijfrechten hebt (dus niet `C:\Program Files`).
2. Kijk welke updates er zijn (kijkmodus, installeert niets):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1
   ```

3. Wil je updaten? Start PowerShell **als beheerder** (rechtermuisklik op Start, dan *Terminal (beheerder)*), ga naar de map en voer uit:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1 -Update
   ```

`-ExecutionPolicy Bypass` geldt alleen voor die ene run. Je hoeft geen systeeminstelling te wijzigen.

## Modi

| Beheerder | `-Update` | Modus | Wat er gebeurt |
|---|---|---|---|
| Ja | Ja | **Update** | Toont de updates en vraagt per app om bevestiging |
| Ja | Nee | Kijken | Toont alleen de updates (standaard) |
| Nee | Ja | Kijken | Updaten is niet mogelijk, het script legt uit hoe je als beheerder start |
| Nee | Nee | Kijken | Toont alleen de updates (standaard) |

## Opties

| Optie | Uitleg |
|---|---|
| `-Update` | Schakelt updatemodus in. Werkt alleen als beheerder |
| `-ExportList <pad>` | Schrijft de gevonden updates naar een tekstbestand |
| `-ImportList <pad>` | Gebruikt een lijst als filter: alleen apps op de lijst worden getoond en bijgewerkt |
| `-IncludeUnknown` | Toont ook apps waarvan winget de huidige versie niet kent |
| `-LogPath <pad>` | Kies zelf waar het logbestand komt (standaard `Update-Apps.log` naast het script) |

Opties kun je combineren:

```powershell
.\Update-Apps.ps1 -Update -ImportList .\apps-to-update.txt -IncludeUnknown -LogPath D:\Logs\updates.log
```

## Werken met lijsten

Zo update je alleen de apps die je zelf kiest:

1. **Exporteer** de gevonden updates (kijkmodus):

   ```powershell
   .\Update-Apps.ps1 -ExportList .\apps.txt
   ```

2. **Maak je eigen lijst.** Kopieer `apps-to-update.txt.TEMPLATE` naar `apps-to-update.txt` en zet daarin de regels uit `apps.txt` van de apps die je wilt bijwerken.
3. **Update alleen die apps** (als beheerder):

   ```powershell
   .\Update-Apps.ps1 -Update -ImportList .\apps-to-update.txt
   ```

   Of dubbelklik op `Update-Apps-from_list.cmd` (zie hieronder).

### Formaat van een lijst

Een app per regel:

```
Id;Naam;Huidige versie;Nieuwe versie
```

Alleen het **Id** (het deel voor de eerste `;`) telt, dus een regel met alleen `Mozilla.Firefox` werkt ook. Regels die met `#` beginnen en lege regels worden genegeerd. Een Id vind je met `winget list` of `winget search <naam>`. Meer uitleg staat in de `.TEMPLATE`-bestanden.

Apps op de lijst zonder beschikbare update worden overgeslagen en in het log vermeld. Een lijst die ontbreekt of leeg is geeft een foutmelding voordat er iets gebeurt.

## Het .cmd-bestand

`Update-Apps-from_list.cmd` start het script in updatemodus met `apps-to-update.txt`. Klik met rechts op het bestand en kies **Als administrator uitvoeren**.

Het bestand gaat zelf naar de map waar het staat (ook als Windows het start in `C:\Windows\System32`), dus `Update-Apps.ps1` en `apps-to-update.txt` moeten in dezelfde map staan.

## Logboek

Standaard schrijft het script naar `Update-Apps.log` in de map van het script. Bij elke run komt er bij:

- de gebruiker, computer en de gekozen opties
- of er beheerdersrechten waren en in welke modus het draaide
- de gevonden updates (oude en nieuwe versie)
- per update of die is gelukt of mislukt, met de uitvoer van winget en de exitcode
- overgeslagen apps en een eventuele stop door de gebruiker

## Veelvoorkomende problemen

| Probleem | Oplossing |
|---|---|
| "Het uitvoeren van scripts is uitgeschakeld" | Start het script met `-ExecutionPolicy Bypass` (zie Snel starten) of via het .cmd-bestand. Heb je het gedownload, probeer dan eerst `Unblock-File .\Update-Apps.ps1` |
| "winget is niet gevonden" | Installeer of update *App Installer* via de Microsoft Store |
| Een update mislukt | Sluit de app als die open staat en probeer opnieuw. In het log staat de uitvoer van winget en de exitcode. Handmatig proberen kan met `winget upgrade --id <Id>` |
| Een app staat niet in de lijst | Hij is niet via winget geïnstalleerd of winget kent de versie niet. Probeer `-IncludeUnknown` |
| "Kon de kolommen van winget niet herkennen" | De uitvoer van winget is anders dan verwacht. Open een issue en voeg de uitvoer van `winget upgrade` toe |

## Let op

- Het script installeert updates met `--silent` en accepteert daarbij automatisch de **pakket- en bronovereenkomsten** van winget. Lees die zo nodig vooraf met `winget show <Id>`.
- De uitvoer van `winget upgrade` wordt gelezen op basis van kolomposities. Als winget de opmaak verandert, kan dat de herkenning beïnvloeden.
- Gebruik op eigen risico en controleer de lijst voordat je bevestigt.

## Privacy en Git

Je eigen lijsten (`apps.txt`, `apps-to-update.txt`) en het logbestand bevatten welke software je hebt geïnstalleerd. Het meegeleverde `.gitignore` sluit daarom alle `.txt`- en `.log`-bestanden uit. De `.TEMPLATE`-bestanden worden wel meegenomen.

## Licentie

Dit project valt onder de [MIT-licentie](LICENSE).

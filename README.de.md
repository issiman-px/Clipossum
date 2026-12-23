<div align="center">

<img src="docs/images/icon.png" width="128" alt="">

# Clipboard

**Ein schneller, privater Zwischenablage-Verlauf für macOS.**

Natives Swift · rund 14 MB Speicher · keine Abhängigkeiten · kein Netzwerkzugriff

[Download](../../releases/latest) · [English](README.md) · [Mitmachen](CONTRIBUTING.md) · [Änderungen](CHANGELOG.md)

</div>

![Das Verlaufsfenster mit einer Liste der Einträge und einer Vorschau](docs/images/history-de.png)

Kopiere wie gewohnt. <kbd>⇧</kbd><kbd>⌘</kbd><kbd>C</kbd> zeigt alles, was du kopiert hast. Tippe zum Suchen und drücke
<kbd>↩</kbd> zum Einfügen.

## Funktionen

- **Alles, was du kopierst:** Text mit Formatierung, Links, Code, Farben, Bilder und Dateien.
- **Text in Bildern:** Die Suche findet Screenshots anhand der Wörter darin. Erkannt wird direkt auf deinem Mac.
- **Mehrere Einträge nacheinander einfügen:** einmal markieren, dann ein Formular Feld für Feld ausfüllen.
- **Weiß, wo du bist:** fügt ins aktive Textfeld ein oder kopiert nur, wenn keines aktiv ist.
- **Bestätigung an der Notch:** Eine kurze Animation an Notch oder Dynamic Island zeigt, was kopiert wurde.
- **Für die Tastatur gemacht:** Jede Aktion hat ein Kürzel, und du kannst sie ändern.
- **Deutsch und Englisch.**

![Die Suche nach „invoice“ findet das Bild eines Belegs](docs/images/image-text-de.png)

## Installation

Benötigt macOS 26 oder neuer.

1. Lade die ZIP-Datei der [neuesten Version](../../releases/latest), öffne sie und bewege **Clipboard** in den Ordner
   „Programme“.
2. Öffne die App. macOS meldet, dass es sie nicht überprüfen kann, weil dieses kostenlose Projekt nicht für Apples
   Notarisierung bezahlt.
3. Öffne **Systemeinstellungen › Datenschutz & Sicherheit**, scrolle nach unten und klicke auf **Dennoch öffnen**. Das ist
   pro Download nur einmal nötig.

Zum Prüfen vergleichst du das Ergebnis von `shasum -a 256 Clipboard-*.zip` mit der Prüfsummendatei der Version.

Du möchtest keinem fremden Build vertrauen? [Baue die App selbst](#selbst-bauen). Dann entfällt auch die Warnung.

### Berechtigungen

| Berechtigung | Wofür | Nötig |
| --- | --- | --- |
| Bedienungshilfen | Drückt ⌘V für dich und erkennt, ob ein Textfeld aktiv ist | Nein, ohne wird nur kopiert |
| Zwischenablage | macOS fragt eventuell nach, wenn eine App Kopiertes liest | Ja |

## Kürzel

| Tasten | Aktion |
| --- | --- |
| <kbd>⇧⌘C</kbd> | Verlauf öffnen |
| <kbd>↩</kbd> | Einfügen, oder kopieren, wenn kein Textfeld aktiv ist |
| <kbd>⌘1</kbd> bis <kbd>⌘9</kbd> | Einen der ersten neun Einträge verwenden |
| <kbd>⌥↩</kbd> | Ohne Formatierung einfügen; bei Bildern den Text darin |
| <kbd>⌘↩</kbd> | Nur kopieren |
| <kbd>⌘E</kbd> oder <kbd>⌘</kbd>-Klick | Einreihen |
| <kbd>⌃⌘V</kbd> | Nächsten Eintrag der Reihe einfügen |
| <kbd>⌘P</kbd> | Anpinnen |
| <kbd>⌘⌫</kbd>, <kbd>⌘Z</kbd> | Löschen, wiederherstellen |
| <kbd>⇥</kbd> | Nächster Filter |

<kbd>⌃⌘V</kbd> ist nur belegt, solange Einträge in der Reihe warten.

![Drei mit Nummern markierte Einträge zum Einfügen der Reihe nach](docs/images/queue-de.png)

## Datenschutz

Clipboard enthält keinen Netzwerkcode und sammelt nichts. Der Verlauf liegt in
`~/Library/Application Support/Clipboard`. Was Passwortmanager als vertraulich markieren, wird übersprungen, und du kannst
beliebige Apps ausschließen.

Diese Optionen sind aus, bis du sie einschaltest:

- **Touch ID oder Passwort**, bevor sich der Verlauf öffnet.
- **Automatisches Löschen** nach 1, 7, 30 oder 90 Tagen ohne Nutzung. Angepinntes bleibt.
- **Verschlüsselung** mit AES-256-GCM. Den Schlüssel schützt ML-KEM-1024, ein vom NIST standardisiertes
  Post-Quanten-Verfahren. Er ist an die Secure Enclave deines Macs gebunden.
- **Wiederherstellungscode**, um einen verschlüsselten Verlauf auf einem anderen Mac zu öffnen.

Was die Verschlüsselung nicht leistet:

- Art, Größe, Zeitpunkt, Anpinnen und Häufigkeit der Nutzung bleiben lesbar.
- Sie schützt kopierte Dateien und Backups. Schadsoftware, die schon in deinem Benutzerkonto läuft, hält sie nicht
  zuverlässig auf.
- Die Touch-ID-Option schützt das Fenster, nicht die Dateien. Kombiniere sie mit der Verschlüsselung.
- Der Code wurde nicht unabhängig geprüft.

## Ressourcen

Gemessen mit der Release-Version auf einem MacBook Pro mit M5 Pro und macOS 27.2:

| Zustand | Speicher | CPU |
| --- | --- | --- |
| Wartet im Hintergrund | 14 MB | etwa 0,03 % |
| Nach dem Öffnen des Verlaufs | 27 MB | |

Die Texterkennung braucht rund 90 MB. Sie läuft deshalb in einem eigenen Prozess, der sich nach jedem Bild beendet, meist
nach Sekundenbruchteilen. Nur das allererste Bild kann bis zu einer Minute dauern, weil macOS sein Modell vorbereitet.

## Gut zu wissen

- Ab macOS 26 enthält Spotlight einen einfachen Zwischenablage-Verlauf. Reicht dir der, brauchst du diese App nicht.
- Unter macOS 27.3 versucht die App auf einem Mac mit Dynamic Island, die Dynamic Island des Systems zu nutzen. Das ist
  experimentell. Klappt es nicht, zeichnet die App die Bestätigung selbst.
- Es gibt keine automatischen Updates. Über **Watch › Custom › Releases** informiert dich GitHub über neue Versionen.

## Selbst bauen

Benötigt Xcode 27.3 oder neuer.

```sh
git clone <Adresse dieses Repositorys>
cd Clipboard
Scripts/create-certificate.sh   # optional, erhält Berechtigungen bei Updates
Scripts/install.sh
```

Zum Entfernen beendest du die App und löschst sie aus „Programme“, dazu den Ordner
`~/Library/Application Support/Clipboard`.

## Lizenz

[MIT](LICENSE)

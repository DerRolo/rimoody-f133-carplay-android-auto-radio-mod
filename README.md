# Rimoody 5" 1-DIN CarPlay/Android-Auto Radio – Reverse Engineering

Ziel: Bei einem günstigen No-Name-Autoradio die **Android-Auto-Darstellung größer machen** (Icons sind winzig), obwohl der Hersteller sagt, das sei „fest im Chip“.

> Status: Debug-Konsole gefunden und lesbar (500000 Baud). Ursache der kleinen Icons identifiziert. Nächster Schritt: Melis-Shell (`msh`) erkunden.

---

## 1. Gerät

| | |
|---|---|
| Modell | Rimoody 1-DIN, 5" Touch, Wireless CarPlay / Android Auto (Amazon), Frontblende „5003W“ |
| Mainboard | `7388-F133H4036` |
| SoC | **Allwinner F133** (RISC-V, 64 MB RAM, im Chip) |
| Betriebssystem | **Allwinner Melis** (RTOS, „ekernel“), **kein Linux, kein Android** |
| Software (Einstellungen → Version) | OS `F133-20220107`, APP `PAX-MIPI-MW5002-A-20260207-1701`, MCU `AB5301_20250904_0955` |
| Display | physisch **480 × 854** (Hochkant-Panel, um 270° gedreht → 854 × 480), JD9365T, Touch Sitronix ST7123 |
| Verstärker | TDA7388 (mit Wärmeleitpaste am Metallgehäuse gekühlt) |
| Flash | SPI-NOR, Partitionen: `bootA` 1,6 MB · `ROOTFS` 14,6 MB · `UDISK` 448 KB |
| WLAN | AIC-Chip (für Wireless CarPlay/AA, Radio spannt eigenes WLAN auf) |

---

## 2. Hardware-Zugang

### 2.1 Stromversorgung auf dem Tisch

Hinten am Radio sitzen **genormte ISO-Buchsen** (schwarz = Strom, braun = Lautsprecher).

| ISO-Pin | Farbe | Funktion | Tischaufbau |
|---|---|---|---|
| A4 | Gelb | Dauerplus 12 V | an + |
| A7 | Rot | Zündung (ACC) 12 V | an + (mit Gelb verbinden) |
| A8 | Schwarz | Masse | an – |
| A6 | Orange | Beleuchtung/Dimmer | **nicht** verwechseln mit Gelb! |

- Netzteil: 12 V DC, ≥ 2 A (hier: regelbares 3–24 V / 3 A Netzteil).
- **Regler vorher auf 12,0 V stellen und dann erst anstecken.** Langsames Hochdrehen unter Last lässt das Radio beim Booten hängen.
- Leitungen für 12 V/Masse: mind. 0,5 mm² (AWG 20).
- **Im Auto Gelb und Rot getrennt lassen**, sonst saugt das Radio die Batterie leer.

### 2.2 Debug-UART

Zwei beschriftete Testpunkte neben dem F133: **PE2** und **PE3** (UART0 des F133).

| Radio | USB-UART-Adapter |
|---|---|
| PE2 (TX des Radios) | **RX** |
| PE3 (RX des Radios) | **TX** |
| Masse (z. B. Minus-Klemme / Tuner-Blech / Elko-Minus) | **GND** |
| – | VCC **nicht** anschließen |

- Adapter: **FT232RL**, Jumper auf **3,3 V**.
- Pin-Reihenfolge am Adapter mit Multimeter prüfen (GND = Durchgang zum USB-Buchsengehäuse). Die Produktbilder auf Amazon zählen die Pins unterschiedlich.
- Erst Radio einschalten, dann Adapter anstecken (sonst „mitversorgt“ der Adapter das ausgeschaltete Radio über TX).

### 2.3 Baudraten

| Phase | Baudrate | Ausgabe |
|---|---|---|
| BOOT0 | **115200** | `HELLO! BOOT0 is starting!` … `sbi2ekernel` |
| Melis (ekernel) + App | **500000** | vollständiges Log, Shell `msh />` |

Die Baudrate wurde mit einem PowerShell-Skript automatisch ermittelt (siehe `tools/`), nachdem manuelles Durchprobieren nicht weiterhalf.

---

## 3. Erkenntnisse aus dem Boot-Log

**Warum die Android-Auto-Icons so klein sind:**

```
InitFrameBuffer screen [480,854],ui [1024,600]/1,bits 24,angle 270
lib_auto_video 1024,600
lib_auto_screen 480,854
get_scn_wnd_rect 128,60,1024,600
video stream size 1280,736
```

- Das Radio fordert von Android Auto ein Bild für **1024 × 600** an (aus einem 1280 × 720-Stream, Ausschnitt ab 128/60).
- Das Handy baut die Oberfläche also für einen **größeren Bildschirm**.
- Das Radio skaliert das Bild dann auf das echte **854 × 480**-Display herunter → alles wirkt ~17 % kleiner, plus die DPI-Annahme des Handys für 1024 × 600.
- Die Werte werden zur Laufzeit geladen (`[Link] Load video param ok`, `CSystemSetup_LoadConfig`) → **Konfiguration, nicht „fest im Chip“**.

**Weitere Funde:**
- Melis-Shell vorhanden: `msh />`.
- App-Daten liegen unter `D:\apps\…`, u. a. `D:\apps\Data\AndroidAuto.data`, `D:\apps\UI2\…`.
- Hardware-Konfiguration über `sys_config.fex`.
- Kommunikation SoC ↔ MCU über eigenes Protokoll (`Tx 02 80 …` / `Rx 02 81 …`).

---

## 4. Roadmap

- [x] Systeminfo auslesen (F133, Melis)
- [x] Platine öffnen, PE2/PE3 als UART finden
- [x] Tischstromversorgung über ISO-Pins
- [x] Funktionierenden USB-UART-Adapter finden (erste CP2102-Charge war defekt)
- [x] Baudrate ermitteln (115200 BOOT0, 500000 Melis)
- [x] Ursache der kleinen Icons im Log finden
- [ ] Melis-Shell erkunden (`help`, Dateisystem ansehen) – **nur lesen**
- [ ] Wo stehen `1024,600`? (Config-Datei, `AndroidAuto.data`, `sys_config.fex`, Binary)
- [ ] **Backup** des kompletten Flash (über Shell oder USB-FEL-Modus mit `xfel`)
- [ ] Wert testweise ändern (z. B. 800 × 480) – erst mit Backup!
- [ ] Ergebnis dokumentieren

---

## 5. Lessons Learned

- Billige USB-UART-Adapter können defekt ankommen. Erst allein am PC testen (COM-Port im Geräte-Manager?), dann anschließen.
- Pinbelegung des Adapters **messen**, nicht den Produktbildern glauben.
- ISO-Farben genau prüfen (Orange ≠ Gelb).
- Hohlstecker richtig einstecken, bevor man an „kaputt“ denkt.
- Zeichensalat im Terminal = falsche Baudrate. Bootloader und Betriebssystem können **unterschiedliche** Baudraten nutzen.
- Baudrate automatisch scannen statt von Hand.

---

## 6. Hinweise

- Alles auf eigenes Risiko. Änderungen an der Firmware können das Gerät unbrauchbar machen.
- Vor dem Veröffentlichen von Logs persönliche Daten entfernen (Bluetooth-MAC des Handys, Gerätename, UUIDs).

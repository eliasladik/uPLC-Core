# uPLC-Core

**Jazyky:** [English](README.md) | Česky

[![Blocks](https://img.shields.io/badge/funkční%20bloky-24-blue)](#funkční-bloky)
[![IEC 61131-3](https://img.shields.io/badge/IEC%2061131--3-Structured%20Text-2ea44f)](#kompatibilita)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](LICENSE)

Nativní knihovna funkčních bloků (FB) pro **OpenPLC Editor v4 (`plc-library`)** v jazyce **IEC 61131-3 Structured Text (ST)** kompatibilní i s **MatIEC**, navržená přímo pro **OpenPLC na mikrokontrolerech** (Arduino, ESP32, RP2040, STM32) a menších řídicích uzlech.

Mikrokontrolery se v praxi potýkají se šumem z ADC převodníků, zákmity tlačítek, omezenou RAM, ochranou pohonů a výpadky komunikace. Knihovna přináší **24 připravených funkčních bloků** pro odrušení vstupů, zpracování senzorů, PID a řízení motorů, bezpečnostní hlídače, sekvenční řízení a balení bitů pro Modbus — vše bez polí `ARRAY`, bez `//` komentářů a v čistém **ASCII `.st` kódu**.

---

## Dokumentace

- **Česky:** [Referenční příručka API](docs/cs/API_REFERENCE.md) · [Průvodce integrací](docs/cs/INTEGRATION_GUIDE.md)
- **English:** [README (EN)](README.md) · [API Reference](docs/en/API_REFERENCE.md) · [Integration Guide](docs/en/INTEGRATION_GUIDE.md)

---

## Funkční bloky

### Vstupy/výstupy a uživatelské rozhraní

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_BlinkPattern`](docs/cs/API_REFERENCE.md#fb_blinkpattern) | Asymetrický blikač pro stavové LED, bzučáky a jednoduché cyklování. | [`pous/function-blocks/FB_BlinkPattern.st`](pous/function-blocks/FB_BlinkPattern.st) |
| [`FB_ButtonCtrl`](docs/cs/API_REFERENCE.md#fb_buttonctrl) | Symetrický debounce tlačítka s detekcí krátkého a dlouhého stisku. | [`pous/function-blocks/FB_ButtonCtrl.st`](pous/function-blocks/FB_ButtonCtrl.st) |
| [`FB_QuadEncoder`](docs/cs/API_REFERENCE.md#fb_quadencoder) | Dekodér kvadraturního enkodéru (Gray kód) pro otočné ovladače menu. | [`pous/function-blocks/FB_QuadEncoder.st`](pous/function-blocks/FB_QuadEncoder.st) |

### Zpracování signálu a senzory

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_AnalogScaleFilter`](docs/cs/API_REFERENCE.md#fb_analogscalefilter) | Lineární škálování analogového vstupu s exponenciálním filtrem (EMA). | [`pous/function-blocks/FB_AnalogScaleFilter.st`](pous/function-blocks/FB_AnalogScaleFilter.st) |
| [`FB_LinearLUT5`](docs/cs/API_REFERENCE.md#fb_linearlut5) | 5bodová interpolační křivka (LUT) pro nelineární snímače. | [`pous/function-blocks/FB_LinearLUT5.st`](pous/function-blocks/FB_LinearLUT5.st) |
| [`FB_Median3`](docs/cs/API_REFERENCE.md#fb_median3) | Mediánový filtr ze 3 vzorků proti izolovaným špičkám ze senzorů. | [`pous/function-blocks/FB_Median3.st`](pous/function-blocks/FB_Median3.st) |
| [`FB_SensorDiag`](docs/cs/API_REFERENCE.md#fb_sensordiag) | Diagnostika přerušeného/zkratovaného nebo zamrzlého čidla se záložní hodnotou. | [`pous/function-blocks/FB_SensorDiag.st`](pous/function-blocks/FB_SensorDiag.st) |

### Regulace a pohony

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_AnalogToServo`](docs/cs/API_REFERENCE.md#fb_analogtoservo) | Převod úhlu na šířku pulzu PWM pro standardní RC serva. | [`pous/function-blocks/FB_AnalogToServo.st`](pous/function-blocks/FB_AnalogToServo.st) |
| [`FB_HysteresisRelay`](docs/cs/API_REFERENCE.md#fb_hysteresisrelay) | Termostat / dvoupolohový regulátor s hysterezí a ochranou relé. | [`pous/function-blocks/FB_HysteresisRelay.st`](pous/function-blocks/FB_HysteresisRelay.st) |
| [`FB_LeadLag2`](docs/cs/API_REFERENCE.md#fb_leadlag2) | Střídání, souběh a automatický záskok dvou pohonů (Lead/Lag). | [`pous/function-blocks/FB_LeadLag2.st`](pous/function-blocks/FB_LeadLag2.st) |
| [`FB_MotorHBridge`](docs/cs/API_REFERENCE.md#fb_motorhbridge) | Bezpečný ovladač DC motoru pro H-můstek s dead-time a koncáky. | [`pous/function-blocks/FB_MotorHBridge.st`](pous/function-blocks/FB_MotorHBridge.st) |
| [`FB_MotorPwmBoost`](docs/cs/API_REFERENCE.md#fb_motorpwmboost) | PWM regulace motoru/ventilátoru s Kick-Start pulzem a mrtvou zónou. | [`pous/function-blocks/FB_MotorPwmBoost.st`](pous/function-blocks/FB_MotorPwmBoost.st) |
| [`FB_RampGen`](docs/cs/API_REFERENCE.md#fb_rampgen) | Asymetrický omezovač strmosti / generátor rampy (Soft-Start / Soft-Stop). | [`pous/function-blocks/FB_RampGen.st`](pous/function-blocks/FB_RampGen.st) |
| [`FB_SimplePID`](docs/cs/API_REFERENCE.md#fb_simplepid) | PID regulátor s derivací z PV, anti-windup a bezrázovým manuálním režimem. | [`pous/function-blocks/FB_SimplePID.st`](pous/function-blocks/FB_SimplePID.st) |
| [`FB_SlowPWM`](docs/cs/API_REFERENCE.md#fb_slowpwm) | Pomalu spínané PWM pro SSR relé, topné spirály a stykače. | [`pous/function-blocks/FB_SlowPWM.st`](pous/function-blocks/FB_SlowPWM.st) |

### Bezpečnost a diagnostika

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_AlarmLatch`](docs/cs/API_REFERENCE.md#fb_alarmlatch) | Průmyslový alarm s filtrem zákmitů, podržením a potvrzením (ACK). | [`pous/function-blocks/FB_AlarmLatch.st`](pous/function-blocks/FB_AlarmLatch.st) |
| [`FB_CommWatchdog`](docs/cs/API_REFERENCE.md#fb_commwatchdog) | Hlídač komunikace (Heartbeat / Fail-Safe) proti zamrznutí výstupů. | [`pous/function-blocks/FB_CommWatchdog.st`](pous/function-blocks/FB_CommWatchdog.st) |
| [`FB_RuntimeCounter`](docs/cs/API_REFERENCE.md#fb_runtimecounter) | Bezztrátové počítadlo motohodin s obnovou stavu a servisním alarmem. | [`pous/function-blocks/FB_RuntimeCounter.st`](pous/function-blocks/FB_RuntimeCounter.st) |
| [`FB_StallDetect`](docs/cs/API_REFERENCE.md#fb_stalldetect) | Detekce zaseknutí pohonu a ztráty zpětné vazby s bezpečným odpojením. | [`pous/function-blocks/FB_StallDetect.st`](pous/function-blocks/FB_StallDetect.st) |

### Řízení procesů a časování

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_FlowTotalizer`](docs/cs/API_REFERENCE.md#fb_flowtotalizer) | Průtokový totalizér a dávkovač (pulzní režim i integrace `L/min`). | [`pous/function-blocks/FB_FlowTotalizer.st`](pous/function-blocks/FB_FlowTotalizer.st) |
| [`FB_StepSeq`](docs/cs/API_REFERENCE.md#fb_stepseq) | Krokový sekvencer se skokem a hlídáním timeoutu každého kroku. | [`pous/function-blocks/FB_StepSeq.st`](pous/function-blocks/FB_StepSeq.st) |
| [`FB_TimeWindow`](docs/cs/API_REFERENCE.md#fb_timewindow) | Denní a týdenní časový spínač s podporou oken přes půlnoc. | [`pous/function-blocks/FB_TimeWindow.st`](pous/function-blocks/FB_TimeWindow.st) |

### Komunikace a Modbus

| Blok | Popis | Soubor |
| :--- | :--- | :--- |
| [`FB_Pack8`](docs/cs/API_REFERENCE.md#fb_pack8) | Sbalí 8 bitů BOOL do jednoho registru UINT (0..255). | [`pous/function-blocks/FB_Pack8.st`](pous/function-blocks/FB_Pack8.st) |
| [`FB_Unpack8`](docs/cs/API_REFERENCE.md#fb_unpack8) | Rozbalí dolní nebo horní bajt registru UINT na 8 výstupů BOOL. | [`pous/function-blocks/FB_Unpack8.st`](pous/function-blocks/FB_Unpack8.st) |

---

## Vzorové programy

Kompletní ukázkové soubory `PROGRAM`, které ukazují reálné zřetězení bloků do celků:

| Příklad | Ukázané propojení bloků |
| :--- | :--- |
| [`examples/EX_ThermalPID_SSR.st`](examples/EX_ThermalPID_SSR.st) | `FB_Median3` → `FB_SensorDiag` → `FB_AnalogScaleFilter` → `FB_SimplePID` → `FB_SlowPWM` + `FB_CommWatchdog` + `FB_AlarmLatch` |
| [`examples/EX_Dosing_Modbus.st`](examples/EX_Dosing_Modbus.st) | `FB_Unpack8` + `FB_ButtonCtrl` → `FB_FlowTotalizer` + `FB_StallDetect` + `FB_AlarmLatch` → `FB_Pack8` |
| [`examples/EX_ServoEncoder.st`](examples/EX_ServoEncoder.st) | `FB_QuadEncoder` + `FB_ButtonCtrl` → `FB_RampGen` → `FB_AnalogToServo` |
| [`examples/EX_LeadLag_Conveyor.st`](examples/EX_LeadLag_Conveyor.st) | `FB_TimeWindow` → `FB_LeadLag2` + 2× `FB_RuntimeCounter` + `FB_StepSeq` |

---

## Struktura repozitáře

```text
uPLC-Core/
├── project.json                       # Manifest projektu knihovny (type: plc-library)
├── library.json                       # Metadata knihovny (namespace: uplc_core, v1.0.0)
├── pous/
│   ├── function-blocks/               # Všech 24 souborů FB_*.st (nativní OpenPLC layout)
│   ├── functions/                     # Rezervováno (prázdné)
│   └── programs/                      # Rezervováno (prázdné — projekt knihovny)
├── datatypes/                         # Rezervováno (prázdné)
├── devices/
│   ├── configuration.json             # Výchozí konfigurace OpenPLC Simulatoru
│   ├── pin-mapping.json               # Prázdné mapování pinů
│   ├── remote/                        # Rezervováno (prázdné)
│   └── servers/                       # Rezervováno (prázdné)
├── build/                             # Cílová složka pro Build -> Build Library (.stlib)
├── dist/
│   └── uPLC-Core_all.st               # Všech 24 bloků v jednom souboru (v3 / copy-paste)
├── examples/                          # 4 kompletní ukázkové ST programy
├── docs/
│   ├── en/                            # API Reference & Integration Guide (EN)
│   └── cs/                            # API Reference & Integration Guide (CS)
├── tools/
│   └── validate_st.py                 # Kontrola .st souborů a OpenPLC JSON manifestů
├── README.md                          # Hlavní dokumentace (EN)
├── README.cs.md                       # Hlavní dokumentace (CS)
├── LICENSE                            # Licence MIT
├── CHANGELOG.md                       # Historie verzí
├── CONTRIBUTING.md                    # Pravidla pro přispívání (EN / CS)
└── .gitignore
```

---

## Rychlý start

1. Otevřete složku `uPLC-Core/` přímo v **OpenPLC Editoru v4** (**Open Project**).
2. Spusťte **Build → Build Library**, čímž editor vygeneruje soubor `build/uPLC-Core.stlib` pomocí vašeho vestavěného překladače **STruC++**.
3. Ve svém PLC projektu klikněte na **+ Manage libraries… → Add from file…**, vyberte `build/uPLC-Core.stlib` a aktivujte **`uPLC-Core`** na kartě **Project Libraries**.
4. Pro **OpenPLC Editor v3 (MatIEC)** nebo ruční vložení použijte soubory v `pous/function-blocks/FB_*.st` nebo souhrnný [`dist/uPLC-Core_all.st`](dist/uPLC-Core_all.st). Viz [Průvodce integrací](docs/cs/INTEGRATION_GUIDE.md).
5. Volitelná kontrola syntaxe `.st` a JSON metadat projektu:
   ```bash
   python3 tools/validate_st.py
   ```

---

## Kompatibilita

- **Cílové prostředí:** OpenPLC Editor v4 (`plc-library` / `.stlib` přes STruC++) i OpenPLC Editor v3 (MatIEC)
- **Hardware:** ESP32, RP2040, STM32, Arduino AVR (Uno/Nano/Mega) i Linux/Raspberry Pi
- **Jazyk:** Čistý IEC 61131-3 Structured Text (ASCII, komentáře `(* ... *)`, bez `TIME_TO_REAL`)

---

## Licence

Knihovna je vydána pod licencí [MIT](LICENSE). Copyright (c) 2026 Ladislav Eliáš (`eliasladik`).

# Průvodce integrací — uPLC-Core

[English version](../en/INTEGRATION_GUIDE.md) | [Zpět na README](../../README.cs.md) | [Referenční příručka API](API_REFERENCE.md)

Praktický návod pro otevření, přeložení a nasazení knihovny **uPLC-Core** v **OpenPLC Editoru v4** (nativní `plc-library` / `.stlib`) i v klasickém **OpenPLC Editoru v3** (MatIEC).

---

## 1. Použití uPLC-Core v OpenPLC Editoru v4 (nativní projekt knihovny)

Tento repozitář **je přímo platným projektem knihovny** pro OpenPLC Editor v4 (`project.json` s `"type": "plc-library"` a `library.json` se jmenným prostorem `uplc_core`).

### Varianta A — Přeložení archivu `.stlib` (doporučeno)
1. Naklonujte nebo rozbalte tento repozitář do složky `uPLC-Core`.
2. V **OpenPLC Editoru v4** zvolte **Open Project** a vyberte složku `uPLC-Core`.
3. Ověřte, že se všech 24 funkčních bloků načetlo v sekci **Function Blocks** (přímo ze složky `pous/function-blocks/FB_*.st`).
4. Spusťte **Build → Build Library**, čímž OpenPLC Editor pomocí integrovaného překladače **STruC++** vygeneruje soubor `build/uPLC-Core.stlib`.
5. V cílovém PLC projektu otevřete **+ Manage libraries… → System Libraries → + → Add from file…** a vyberte `build/uPLC-Core.stlib`.
6. Na kartě **Project Libraries** aktivujte **`uPLC-Core`** pro váš projekt.

> **Proč není `build/uPLC-Core.stlib` předkompilovaný přímo v Gitu?**
> Soubor `.stlib` v OpenPLC Editoru v4 obsahuje vygenerovaný C++17 kód (`chunks`) navázaný na konkrétní verzi překladače **STruC++** a standardních knihoven v editoru. Přeložením přímo v editoru přes **Build → Build Library** získáte 100% kompatibilní archiv (a ten můžete přikládat jako přílohu k **GitHub Releases** pro ostatní uživatele).

### Varianta B — Ruční vložení jednotlivých `.st` bloků (OpenPLC v3 i v4)
- **OpenPLC Editor v4:** Vytvořte nový **Function Block** (`ST`), přepněte proměnné do režimu **raw text**, vložte sekce `VAR_INPUT` / `VAR_OUTPUT` / `VAR` a poté tělo kódu.
- **OpenPLC Editor v3 (MatIEC):** Pravým tlačítkem zvolte **Function Blocks → Add → POU** (`Function Block`, `ST`), naklikejte proměnné do horní tabulky a vložte jen tělo kódu mezi posledním `END_VAR` a `END_FUNCTION_BLOCK`.

> **Tip:** Všech 24 bloků pohromadě pro rychlé kopírování najdete také v [`dist/uPLC-Core_all.st`](../../dist/uPLC-Core_all.st).

---

## 2. Rozsahy analogových vstupů (`%IW`) a PWM (`%QW`)

Hardwarová vrstva (HAL) v OpenPLC mapuje analogové vstupy a PWM výstupy různě podle desky a verze OpenPLC:

| Platforma / vrstva | Typický rozsah `%IW` | `RawMax` pro `FB_AnalogScaleFilter` | Typické PWM `MaxPwmRaw` |
| :--- | :--- | :--- | :--- |
| Arduino AVR (Uno/Nano/Mega) | `0 .. 1023` nebo `0 .. 65535` (HAL) | `1023.0` nebo `65535.0` | `255` nebo `65535` |
| ESP32 | `0 .. 4095` nebo `0 .. 65535` (HAL) | `4095.0` nebo `65535.0` | `255` / `1023` / `65535` |
| RP2040 / STM32 | `0 .. 4095` nebo `0 .. 65535` (HAL) | `4095.0` nebo `65535.0` | `65535` |

Před finálním nastavením `RawMax`, `LowFaultLim` a `HighFaultLim` si vždy ověřte skutečnou hodnotu `%IW0` v debuggeru OpenPLC. Pokud máte vstupní tag deklarovaný jako `INT` místo `UINT`, změňte v `FB_AnalogScaleFilter` typ `RawVal` na `INT` a funkci `UINT_TO_REAL` na `INT_TO_REAL`.

---

## 3. Perioda úlohy (`INTERVAL`) a parametr `DtSec`

Bloky `FB_SimplePID`, `FB_SlowPWM`, `FB_RampGen`, `FB_RuntimeCounter` a `FB_FlowTotalizer` mají vstup `DtSec : REAL`, aby se obešly nejednotné převody mezi `TIME` a `REAL` mezi překladači.

- Vstup `DtSec` musí **přesně odpovídat** intervalu cyklické úlohy v sekundách:
  - `T#5ms`  → `DtSec := 0.005` (vhodné pro `FB_QuadEncoder`)
  - `T#20ms` → `DtSec := 0.02`
  - `T#50ms` → `DtSec := 0.05` (doporučený základ pro většinu MCU projektů)
  - `T#100ms` → `DtSec := 0.1`
- Časové parametry (`DebounceTime`, `TimeOn`, `KickTime` apod.) nikdy nenastavujte kratší, než je perioda PLC úlohy.

---

## 4. Doporučený řetězec zpracování analogového signálu

U rušených senzorů (termistory, tlaková čidla, potenciometry) zapojujte bloky v tomto pořadí:

```text
%IW (ADC)
   │
   ▼
FB_Median3            (odstraní jednorázové rušivé špičky)
   │
   ▼
FB_SensorDiag         (odhalí upadlý drát, zkrat nebo zamrzlé čidlo)
   │
   ▼
FB_LinearLUT5         (volitelný nelineární převod, např. NTC -> °C)
   │  NEBO
FB_AnalogScaleFilter  (lineární škálování + vyhlazení šumu EMA)
   │
   ▼
FB_SimplePID / FB_HysteresisRelay
```

### Příklad: Kalibrace 10k NTC termistoru pro `FB_LinearLUT5`

Zapojení děliče: `3.3V ──[10k pevný odpor]──┬──[10k NTC (Beta=3950)]── GND` (měřený uzel na 12bitový ADC vstup ESP32/STM32).
S rostoucí teplotou odpor NTC klesá, takže klesá i hodnota ADC. Body `X0..X4` **musí být přísně rostoucí**:

| Bod | Hodnota ADC (`X`) | Teplota (`Y`, °C) | Odpor NTC (Ω) |
| :--- | :--- | :--- | :--- |
| Bod 0 | `267.0` | `100.0` | `697.5` |
| Bod 1 | `531.6` | `75.0` | `1491.7` |
| Bod 2 | `1081.4` | `50.0` | `3588.2` |
| Bod 3 | `2047.5` | `25.0` | `10000.0` |
| Bod 4 | `3156.2` | `0.0` | `33620.6` |

> **Poznámka:** ADC převodník na ESP32 je poblíž krajů rozsahu (`0` a `4095`) nelineární. Pro nejvyšší přesnost doporučujeme ověřit skutečné body děliče vůči referenčnímu teploměru.

---

## 5. Práce s celým 16bitovým Modbus registrem

Pomocí dvou instancí `FB_Pack8` zabalíte 16 stavových/alarmových bitů do jediného registru `%MW` a dvěma instancemi `FB_Unpack8` je na straně příjemce zase rozbalíte:

```st
(* Odeslání 16 bitů do Modbus registru %MW0 *)
PackLow(B0 := Run1, B1 := Run2, B2 := PumpOk, B3 := ValveOpen,
        B4 := AutoMode, B5 := BatchDone, B6 := CommOK, B7 := Ready);
PackHigh(B0 := AlmTemp, B1 := AlmWire, B2 := AlmStall, B3 := AlmComm,
         B4 := AlmSeq, B5 := ServiceWarn, B6 := FALSE, B7 := FALSE);

ModbusStatusReg := PackLow.OutReg + (PackHigh.OutReg * 256);

(* Příjem 16 bitů z Modbus registru %MW1 *)
UnpackLow(Enable := TRUE, InReg := ModbusCmdReg, UseHighByte := FALSE, ClearOnDisable := TRUE);
UnpackHigh(Enable := TRUE, InReg := ModbusCmdReg, UseHighByte := TRUE, ClearOnDisable := TRUE);
```

Tento formát snadno propojíte se SCADA/HMI nástroji typu **FUXA**, **Node-RED**, **Home Assistant** nebo s Pythonem (`pymodbus`).

---

## 6. Pravidla kompatibility pro STruC++ i MatIEC

Všechny bloky v knihovně dodržují přísná pravidla přenositelnosti:
- Na prvním řádku každého souboru je `FUNCTION_BLOCK <Název>`, shodný s názvem souboru `<Název>.st`.
- Čisté kódování ASCII (bez diakritiky v `.st` kódu a komentářích).
- Pouze standardní komentáře `(* ... *)` — žádné `//`.
- Bez polí `ARRAY` uvnitř FB (snadný import do OpenPLC Editoru v3 i v4).
- Bez převodů `TIME_TO_REAL` / `REAL_TO_TIME`.
- Čistá celočíselná aritmetika (`/` a `MOD`) v `FB_Pack8`, `FB_Unpack8` a `FB_TimeWindow`.
- Používají se jen standardní IEC bloky (`TON`, `R_TRIG`, `F_TRIG`) z knihovny `iec-standard-fb`.
- Ukázkové programy `PROGRAM` jsou uložené ve složce `examples/` mimo `pous/programs/`, aby projekt knihovny zůstal čistý pro **Build → Build Library**.

Po případných úpravách spusťte kontrolní skript:

```bash
python3 tools/validate_st.py
```

---

## 7. Časté otázky a řešení problémů

**Proč se servo s `FB_AnalogToServo` chvěje nebo nenajíždí na správné úhly?**
Ověřte, že hardwarový PWM časovač použitého pinu skutečně běží na **50 Hz** (perioda 20 ms). Výchozí Arduino frekvence `490 Hz` / `980 Hz` / `5 kHz` způsobí chvění nebo přehřívání RC serva.

**Proč mi `FB_QuadEncoder` nebo `FB_FlowTotalizer` ztrácí pulzy?**
Oba bloky čtou vstupy softwarově v rytmu cyklu PLC bez hardwarového přerušení. Pro ruční enkodéry nebo pomalé vodoměry snižte periodu úlohy na `T#5ms`-`T#10ms`; pro rychlé enkodéry a turbínky použijte nativní C/přerušovací čítání.

**Proč se po restartu MCU vynuluje `FB_RuntimeCounter` / `FB_FlowTotalizer`?**
Běžná SRAM paměť MCU se při výpadku napájení smaže. Průběžně ukládejte `TotalSec` / `PulseCount` přes Modbus do nadřazeného serveru (Home Assistant, Node-RED, SCADA) nebo do EEPROM/FRAM a po startu hodnotu jednou obnovte přes `LoadEn` / `LoadSec`.

# Referenční příručka API — uPLC-Core v1.0.0

[English version](../en/API_REFERENCE.md) | [Zpět na README](../../README.cs.md) | [Průvodce integrací](INTEGRATION_GUIDE.md)

Kompletní dokumentace všech **24 funkčních bloků (FB) v jazyce IEC 61131-3 Structured Text**. Tabulky vstupů a výstupů jsou vygenerované přímo ze zdrojových souborů `.st`.

## Obsah

- **Vstupy/výstupy a uživatelské rozhraní**
  - [`FB_BlinkPattern`](#fb_blinkpattern)
  - [`FB_ButtonCtrl`](#fb_buttonctrl)
  - [`FB_QuadEncoder`](#fb_quadencoder)
- **Zpracování signálu a senzory**
  - [`FB_AnalogScaleFilter`](#fb_analogscalefilter)
  - [`FB_LinearLUT5`](#fb_linearlut5)
  - [`FB_Median3`](#fb_median3)
  - [`FB_SensorDiag`](#fb_sensordiag)
- **Regulace a pohony**
  - [`FB_AnalogToServo`](#fb_analogtoservo)
  - [`FB_HysteresisRelay`](#fb_hysteresisrelay)
  - [`FB_LeadLag2`](#fb_leadlag2)
  - [`FB_MotorHBridge`](#fb_motorhbridge)
  - [`FB_MotorPwmBoost`](#fb_motorpwmboost)
  - [`FB_RampGen`](#fb_rampgen)
  - [`FB_SimplePID`](#fb_simplepid)
  - [`FB_SlowPWM`](#fb_slowpwm)
- **Bezpečnost a diagnostika**
  - [`FB_AlarmLatch`](#fb_alarmlatch)
  - [`FB_CommWatchdog`](#fb_commwatchdog)
  - [`FB_RuntimeCounter`](#fb_runtimecounter)
  - [`FB_StallDetect`](#fb_stalldetect)
- **Řízení procesů a časování**
  - [`FB_FlowTotalizer`](#fb_flowtotalizer)
  - [`FB_StepSeq`](#fb_stepseq)
  - [`FB_TimeWindow`](#fb_timewindow)
- **Komunikace a Modbus**
  - [`FB_Pack8`](#fb_pack8)
  - [`FB_Unpack8`](#fb_unpack8)

---

## Vstupy/výstupy a uživatelské rozhraní

### `FB_BlinkPattern`

**Asymetrický blikač pro stavové LED, bzučáky a jednoduché cyklování.**

- **Zdroj:** [`pous/function-blocks/FB_BlinkPattern.st`](../../pous/function-blocks/FB_BlinkPattern.st)

Po náběžné hraně vstupu `Enable` okamžitě přepne výstup `Q` do `TRUE` a následně spolehlivě střídá doby `TimeOn` a `TimeOff`. Při vypnutí `Enable` se oba interní časovače ihned vynulují.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | — | Povoluje blikání; při náběžné hraně začíná ihned stavem ON |
| `TimeOn` | `TIME` | `T#500ms` | Doba sepnutí výstupu |
| `TimeOff` | `TIME` | `T#500ms` | Doba rozepnutí výstupu |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Pulzující výstupní signál |

> **Poznámka:** Hodnoty `TimeOn` a `TimeOff` by měly být násobkem periody úlohy (např. při úloze `T#50ms` používejte `T#100ms`, `T#250ms`, `T#500ms` apod.).

### `FB_ButtonCtrl`

**Symetrický debounce tlačítka s detekcí krátkého a dlouhého stisku.**

- **Zdroj:** [`pous/function-blocks/FB_ButtonCtrl.st`](../../pous/function-blocks/FB_ButtonCtrl.st)

Odstraňuje zákmity mechanických kontaktů na náběžné i sestupné hraně z jediného GPIO vstupu. Krátký pulz `ShortPulse` se generuje až po uvolnění tlačítka, pokud předtím neproběhl dlouhý stisk, takže si obě akce nezasahují do průběhu.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `BtnIn` | `BOOL` | — | Surový digitální vstup tlačítka |
| `DebounceTime` | `TIME` | `T#30ms` | Symetrická doba potlačení zákmitů při stisku i uvolnění |
| `LongPressTime` | `TIME` | `T#1000ms` | Doba podržení potřebná pro vyvolání dlouhého stisku |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `State` | `BOOL` | — | Odrušený aktuální stav tlačítka |
| `ShortPulse` | `BOOL` | — | Pulz 1 cyklus po uvolnění krátkého stisku |
| `LongPulse` | `BOOL` | — | Pulz 1 cyklus při dosažení dlouhého stisku |
| `LongActive` | `BOOL` | — | TRUE po celou dobu dalšího držení po dlouhém stisku |

> **Poznámka:** Časy `DebounceTime` a `LongPressTime` nastavujte vždy větší nebo rovné periodě PLC úlohy (typicky 20-50 ms). U tlačítek spínaných proti zemi (pull-up) přiveďte na `BtnIn` negovaný vstup `NOT %IX0.0`.

### `FB_QuadEncoder`

**Dekodér kvadraturního enkodéru (Gray kód) pro otočné ovladače menu.**

- **Zdroj:** [`pous/function-blocks/FB_QuadEncoder.st`](../../pous/function-blocks/FB_QuadEncoder.st)

Vyhodnocuje kompletní tabulku stavových přechodů kanálů `ChA` a `ChB`, čímž filtruje zákmity na jednom vodiči i neplatné dvojskoky. `Divisor = 4` odpovídá jednomu kroku na mechanickou aretaci (např. EC11), `Divisor = 1` dává plné 4násobné rozlišení.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje čítání (sledování fáze běží i při FALSE) |
| `ChA` | `BOOL` | — | Vstup kanálu A enkodéru |
| `ChB` | `BOOL` | — | Vstup kanálu B enkodéru |
| `InvertDir` | `BOOL` | `FALSE` | Otočí směr čítání |
| `Divisor` | `INT` | `4` | Počet hran na 1 krok výstupu (4 = aretace EC11) |
| `MinPos` | `INT` | `0` | Dolní limit pozice |
| `MaxPos` | `INT` | `100` | Horní limit pozice |
| `LoadEn` | `BOOL` | `FALSE` | Náběžná hrana načte `LoadPos` do čítače |
| `LoadPos` | `INT` | `0` | Přednastavená hodnota pozice |
| `Reset` | `BOOL` | `FALSE` | Vynuluje pozici na 0 (s omezením na MinPos..MaxPos) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Position` | `INT` | — | Aktuální omezená celočíselná pozice |
| `StepUp` | `BOOL` | — | Pulz 1 cyklus při kroku nahoru |
| `StepDown` | `BOOL` | — | Pulz 1 cyklus při kroku dolů |
| `AtMin` | `BOOL` | — | TRUE pokud `Position <= MinPos` |
| `AtMax` | `BOOL` | — | TRUE pokud `Position >= MaxPos` |

> **Poznámka:** Funguje periodickým dotazováním v PLC cyklu bez hardwarových přerušení. Určeno pro ruční enkodéry při rychlé úloze (`T#5ms`-`T#10ms`), ne pro rychlé snímače na hřídeli motoru.

---

## Zpracování signálu a senzory

### `FB_AnalogScaleFilter`

**Lineární škálování analogového vstupu s exponenciálním filtrem (EMA).**

- **Zdroj:** [`pous/function-blocks/FB_AnalogScaleFilter.st`](../../pous/function-blocks/FB_AnalogScaleFilter.st)

Převádí surovou celočíselnou hodnotu z ADC převodníku do fyzikálních jednotek a současně vyhlazuje šum pomocí exponenciálního filtru (EMA). Nepotřebuje pole vzorků (šetří RAM na AVR deskách) a po startu začíná rovnou na aktuální hodnotě.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `RawVal` | `UINT` | — | Surová hodnota z analogového vstupu `%IW` |
| `RawMin` | `REAL` | `0.0` | Dolní mez surového vstupu |
| `RawMax` | `REAL` | `4095.0` | Horní mez surového vstupu (1023 / 4095 / 65535) |
| `EngMin` | `REAL` | `0.0` | Dolní mez ve fyzikálních jednotkách |
| `EngMax` | `REAL` | `100.0` | Horní mez ve fyzikálních jednotkách |
| `Alpha` | `REAL` | `0.2` | Koeficient vyhlazení EMA (0.05 = silné, 1.0 = vypnuto) |
| `Clamp` | `BOOL` | `TRUE` | Omezit výstup na rozsah `EngMin..EngMax` |
| `Reset` | `BOOL` | `FALSE` | Okamžitě resetovat filtr na aktuální hodnotu |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Přepočtená a filtrovaná hodnota |
| `Percent` | `REAL` | — | Filtrovaná normalizovaná hodnota v `0..100 %` |
| `Error` | `BOOL` | — | TRUE pokud `RawMax = RawMin` |

> **Poznámka:** Pokud je analogový tag v projektu typu `INT`, upravte typ `RawVal` na `INT` a funkci `UINT_TO_REAL` na `INT_TO_REAL`. Výstup `Error` signalizuje `RawMax = RawMin`.

### `FB_LinearLUT5`

**5bodová interpolační křivka (LUT) pro nelineární snímače.**

- **Zdroj:** [`pous/function-blocks/FB_LinearLUT5.st`](../../pous/function-blocks/FB_LinearLUT5.st)

Po úsecích lineárně interpoluje nelineární závislost bez náročných funkcí `LOG` nebo `POW`. Hodí se pro NTC termistory, objem nádrže či IR snímače. Body `X0..X4` musí být přísně rostoucí, výstupní `Y0..Y4` mohou růst i klesat.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `InX` | `REAL` | — | Vstupní hodnota pro interpolaci |
| `X0` | `REAL` | `0.0` | Bod osy X0 (přísně rostoucí) |
| `X1` | `REAL` | `1024.0` | Bod osy X1 |
| `X2` | `REAL` | `2048.0` | Bod osy X2 |
| `X3` | `REAL` | `3072.0` | Bod osy X3 |
| `X4` | `REAL` | `4095.0` | Bod osy X4 |
| `Y0` | `REAL` | `0.0` | Výstupní hodnota Y0 pro X0 |
| `Y1` | `REAL` | `25.0` | Výstupní hodnota Y1 pro X1 |
| `Y2` | `REAL` | `50.0` | Výstupní hodnota Y2 pro X2 |
| `Y3` | `REAL` | `75.0` | Výstupní hodnota Y3 pro X3 |
| `Y4` | `REAL` | `100.0` | Výstupní hodnota Y4 pro X4 |
| `Clamp` | `BOOL` | `TRUE` | TRUE drží koncové hodnoty Y0/Y4; FALSE extrapoluje |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutY` | `REAL` | — | Interpolovaná výstupní hodnota |
| `OutOfRange` | `BOOL` | — | TRUE pokud `InX < X0` nebo `InX > X4` |
| `Error` | `BOOL` | — | TRUE pokud `X0..X4` nejsou přísně rostoucí |

> **Poznámka:** V dokumentu `INTEGRATION_GUIDE.md` najdete hotový výpočet bodů `X0..X4` a `Y0..Y4` pro běžný 10k NTC termistor s děličem 10k na 12bitovém ADC (např. ESP32).

### `FB_Median3`

**Mediánový filtr ze 3 vzorků proti izolovaným špičkám ze senzorů.**

- **Zdroj:** [`pous/function-blocks/FB_Median3.st`](../../pous/function-blocks/FB_Median3.st)

Drží poslední tři vzorky a na výstup posílá prostřední hodnotu. Zcela odřízne jednorázové rušivé špičky (např. sepnutí stykače nebo odraz ultrazvuku), aniž by rozmazával reálnou skokovou změnu.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `InVal` | `REAL` | — | Vstupní vzorek signálu |
| `Reset` | `BOOL` | `FALSE` | Znovu inicializuje všechny 3 vzorky na aktuální `InVal` |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Medián z posledních 3 vzorků |

> **Poznámka:** Při prvním skenu nebo při `Reset` inicializuje všechny 3 vzorky na aktuální hodnotu, takže signál nenabíhá od nuly.

### `FB_SensorDiag`

**Diagnostika přerušeného/zkratovaného nebo zamrzlého čidla se záložní hodnotou.**

- **Zdroj:** [`pous/function-blocks/FB_SensorDiag.st`](../../pous/function-blocks/FB_SensorDiag.st)

Hlídá pokles pod `LowFaultLim` (zkrat/rozpojení) nebo překročení `HighFaultLim` po dobu `RangeDelay` a volitelně detekuje zamrznutí senzoru (změna menší než `MinDelta` po dobu `StuckTime`). Při chybě přepne `OutVal` na bezpečnou hodnotu `SafeValue`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje diagnostiku; při FALSE propouští `Val` přímo |
| `Val` | `REAL` | — | Měřená hodnota čidla ke kontrole |
| `LowFaultLim` | `REAL` | `10.0` | Dolní platná mez (zkrat / upadlý drát) |
| `HighFaultLim` | `REAL` | `4085.0` | Horní platná mez (saturace / rozpojení) |
| `RangeDelay` | `TIME` | `T#500ms` | Zpoždění před vyhlášením chyby rozsahu |
| `EnableStuckCheck` | `BOOL` | `FALSE` | Povolí detekci zamrzlé hodnoty |
| `MinDelta` | `REAL` | `1.0` | Minimální změna nutná k resetu hlídání zamrznutí |
| `StuckTime` | `TIME` | `T#60s` | Doba beze změny před vyhlášením `FaultStuck` |
| `SafeValue` | `REAL` | `0.0` | Bezpečná náhradní hodnota při poruše |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Původní `Val` bez poruchy, jinak `SafeValue` |
| `FaultLow` | `BOOL` | — | Chyba dolního limitu aktivní |
| `FaultHigh` | `BOOL` | — | Chyba horního limitu aktivní |
| `FaultStuck` | `BOOL` | — | Chyba zamrzlého čidla aktivní |
| `AnyFault` | `BOOL` | — | Logický součet všech poruch |

> **Poznámka:** U signálů, které se legitimně dlouhou dobu nemění (např. prázdná nádrž), nechte `EnableStuckCheck := FALSE`.

---

## Regulace a pohony

### `FB_AnalogToServo`

**Převod úhlu na šířku pulzu PWM pro standardní RC serva.**

- **Zdroj:** [`pous/function-blocks/FB_AnalogToServo.st`](../../pous/function-blocks/FB_AnalogToServo.st)

Převádí požadovaný úhel (`MinDeg..MaxDeg`) na přesnou šířku řídicího pulzu (`MinPulseMs..MaxPulseMs`) pro zadanou frekvenci PWM (výchozí 50 Hz / perioda 20 ms). Při vypnutí umí servo buď uvolnit (`OffOnDisable = TRUE`), nebo zaparkovat na `HomeDeg`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje řízení úhlu |
| `AngleDeg` | `REAL` | `90.0` | Požadovaný úhel serva ve stupních |
| `HomeDeg` | `REAL` | `90.0` | Parkovací úhel při vypnutí (`OffOnDisable = FALSE`) |
| `OffOnDisable` | `BOOL` | `TRUE` | TRUE vypne PWM (uvolní servo); FALSE drží `HomeDeg` |
| `MinDeg` | `REAL` | `0.0` | Minimální mechanický úhel |
| `MaxDeg` | `REAL` | `180.0` | Maximální mechanický úhel |
| `MinPulseMs` | `REAL` | `0.5` | Šířka pulzu pro `MinDeg` (ms) |
| `MaxPulseMs` | `REAL` | `2.5` | Šířka pulzu pro `MaxDeg` (ms) |
| `PwmFreqHz` | `REAL` | `50.0` | Frekvence hardwarového PWM (Hz) |
| `PwmMaxRaw` | `UINT` | `65535` | Maximální hodnota PWM registru |
| `Invert` | `BOOL` | `FALSE` | Obrátí směr pohybu serva |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `PwmOut` | `UINT` | — | Vypočtená hodnota PWM registru |
| `Clamped` | `BOOL` | — | TRUE pokud byl požadovaný úhel omezen na limit |
| `Error` | `BOOL` | — | TRUE při neplatném nastavení frekvence, úhlů nebo pulzů |

> **Poznámka:** Ujistěte se, že hardwarový PWM časovač daného pinu na MCU skutečně běží na `PwmFreqHz` (standardně 50 Hz). Výchozí Arduino frekvence 490/980 Hz způsobí chvění nebo přehřívání serva.

### `FB_HysteresisRelay`

**Termostat / dvoupolohový regulátor s hysterezí a ochranou relé.**

- **Zdroj:** [`pous/function-blocks/FB_HysteresisRelay.st`](../../pous/function-blocks/FB_HysteresisRelay.st)

Spíná kolem žádané hodnoty `SP` v pásmu o celkové šířce `Hyst` a zároveň hlídá minimální dobu sepnutí (`MinOnTime`) a rozepnutí (`MinOffTime`). Chrání kontakty relé i kompresory před krátkým cyklováním.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje výstup; při FALSE jej vypne |
| `PV` | `REAL` | — | Měřená veličina (PV) |
| `SP` | `REAL` | — | Žádaná hodnota (SP) |
| `Hyst` | `REAL` | `1.0` | Celková šířka pásma hystereze |
| `CoolMode` | `BOOL` | `FALSE` | FALSE = topení, TRUE = chlazení |
| `MinOnTime` | `TIME` | `T#5s` | Minimální doba sepnutí výstupu |
| `MinOffTime` | `TIME` | `T#5s` | Minimální doba rozepnutí výstupu |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Digitální výstup na relé / akční člen |

> **Poznámka:** Režim topení (`CoolMode = FALSE`): zapne při `SP - Hyst/2`, vypne při `SP + Hyst/2`. Režim chlazení (`CoolMode = TRUE`): opačně.

### `FB_LeadLag2`

**Střídání, souběh a automatický záskok dvou pohonů (Lead/Lag).**

- **Zdroj:** [`pous/function-blocks/FB_LeadLag2.st`](../../pous/function-blocks/FB_LeadLag2.st)

Rovnoměrně rozkládá opotřebení mezi dvě čerpadla, ventilátory nebo kompresory střídáním vedoucí jednotky při každém novém startu `CmdRun`. Při poruše okamžitě přepne na záložní jednotku a při `BoostReq` spustí obě zdravé jednotky.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Hlavní povolení obou výstupů |
| `CmdRun` | `BOOL` | — | Požadavek na chod alespoň jedné jednotky |
| `BoostReq` | `BOOL` | `FALSE` | Požadavek na současný chod obou zdravých jednotek |
| `Fault1` | `BOOL` | `FALSE` | Porucha jednotky 1 |
| `Fault2` | `BOOL` | `FALSE` | Porucha jednotky 2 |
| `AutoSwap` | `BOOL` | `TRUE` | Prohodí pořadí při každém novém startu |
| `SwapPulse` | `BOOL` | `FALSE` | Náběžná hrana ručně prohodí vedoucí jednotku |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Run1` | `BOOL` | — | Povel pro spuštění jednotky 1 |
| `Run2` | `BOOL` | — | Povel pro spuštění jednotky 2 |
| `LeadUnit` | `INT` | — | Aktuálně zvolená vedoucí jednotka (1 nebo 2) |
| `BothFault` | `BOOL` | — | TRUE pokud jsou obě jednotky v poruše |

> **Poznámka:** Výstupy `Run1`/`Run2` lze přímo propojit na dva bloky `FB_RuntimeCounter` pro sledování motohodin a vstupy `Fault1`/`Fault2` napájet z `FB_AlarmLatch`.

### `FB_MotorHBridge`

**Bezpečný ovladač DC motoru pro H-můstek s dead-time a koncáky.**

- **Zdroj:** [`pous/function-blocks/FB_MotorHBridge.st`](../../pous/function-blocks/FB_MotorHBridge.st)

Hlídá konflikt současně sepnutých povelů `CmdFwd` a `CmdRev` (`ConflictErr`), koncové spínače i povinnou pauzu `DeadTime` při změně směru, čímž brání proudovým špičkám a přetížení H-můstku.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje výstup pohonu |
| `CmdFwd` | `BOOL` | — | Povel vpřed |
| `CmdRev` | `BOOL` | — | Povel vzad |
| `LimitFwd` | `BOOL` | `FALSE` | Koncový spínač vpřed sepnut |
| `LimitRev` | `BOOL` | `FALSE` | Koncový spínač vzad sepnut |
| `SpeedPct` | `REAL` | `100.0` | Požadavek rychlosti (`0.0..100.0 %`) |
| `MaxPwmRaw` | `UINT` | `65535` | Maximální hodnota PWM registru (255/1023/65535) |
| `DeadTime` | `TIME` | `T#200ms` | Povinná pauza před otočením směru |
| `BrakeOnStop` | `BOOL` | `FALSE` | Aktivní brzdění při zastavení (jen pro integrované obvody) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutFwd` | `BOOL` | — | Směrový pin IN1 |
| `OutRev` | `BOOL` | — | Směrový pin IN2 |
| `PwmOut` | `UINT` | — | Škálovaná hodnota PWM pro `%QW` |
| `Direction` | `INT` | — | Aktivní směr: 0 = stop, 1 = vpřed, -1 = vzad |
| `Switching` | `BOOL` | — | TRUE během dead-time pauzy při změně směru |
| `ConflictErr` | `BOOL` | — | TRUE pokud jsou současně aktivní `CmdFwd` i `CmdRev` |

> **Poznámka:** POZOR: Parametr `BrakeOnStop := TRUE` používejte POUZE u integrovaných můstků (L298N, TB6612, DRV8871), které bezpečně podporují aktivní brzdění (`IN1 = IN2 = HIGH`), nikdy u vlastnoručně stavěných reléových nebo diskrétních MOSFET můstků.

### `FB_MotorPwmBoost`

**PWM regulace motoru/ventilátoru s Kick-Start pulzem a mrtvou zónou.**

- **Zdroj:** [`pous/function-blocks/FB_MotorPwmBoost.st`](../../pous/function-blocks/FB_MotorPwmBoost.st)

Překonává klidové tření malých DC motorů a 2/3drátových ventilátorů krátkým rozběhovým pulzem `KickPct` po dobu `KickTime`, a následně lineárně mapuje užitečnou rychlost mezi `MinRunPct` a `100 %`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje výstup pohonu |
| `SpeedPct` | `REAL` | `0.0` | Požadovaná rychlost (`0.0..100.0 %`) |
| `DeadbandPct` | `REAL` | `1.0` | Hranice, pod kterou motor stojí |
| `MinRunPct` | `REAL` | `30.0` | Minimální pracovní PWM nad mrtvou zónou |
| `KickPct` | `REAL` | `100.0` | Síla rozběhového pulzu (%) |
| `KickTime` | `TIME` | `T#250ms` | Doba trvání rozběhového pulzu (`T#0s` vypne) |
| `MaxPwmRaw` | `UINT` | `65535` | Maximální hodnota PWM registru |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `PwmOut` | `UINT` | — | Surový výstup PWM |
| `EffectivePct` | `REAL` | — | Skutečná výsledná střída v `%` |
| `Running` | `BOOL` | — | TRUE pokud motor běží nad mrtvou zónou |
| `KickActive` | `BOOL` | — | TRUE po dobu startovacího pulzu |

> **Poznámka:** Nastavením `KickTime := T#0s` kick-start vypnete a využijete pouze přemapování přes mrtvou zónu.

### `FB_RampGen`

**Asymetrický omezovač strmosti / generátor rampy (Soft-Start / Soft-Stop).**

- **Zdroj:** [`pous/function-blocks/FB_RampGen.st`](../../pous/function-blocks/FB_RampGen.st)

Plynule přibližuje výstup `OutVal` k cíli `Target` s nezávisle nastavitelnou rychlostí náběhu (`MaxStepUp`) a doběhu (`MaxStepDown`) v jednotkách za sekundu. Vhodné pro soft-start motorů, plynulý pohyb serv a stmívání LED.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Target` | `REAL` | — | Cílová hodnota |
| `MaxStepUp` | `REAL` | `50.0` | Maximální změna nahoru za 1 sekundu |
| `MaxStepDown` | `REAL` | `50.0` | Maximální změna dolů za 1 sekundu |
| `DtSec` | `REAL` | `0.05` | Doba cyklu PLC úlohy v sekundách |
| `Reset` | `BOOL` | `FALSE` | Okamžitě nastaví výstup na `ResetVal` |
| `ResetVal` | `REAL` | `0.0` | Hodnota nastavená při `Reset = TRUE` |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Omezená (rampovaná) výstupní hodnota |
| `AtTarget` | `BOOL` | — | TRUE jakmile `OutVal = Target` |

> **Poznámka:** Hodnota `DtSec` musí odpovídat periodě PLC úlohy. Vstup `Reset` slouží pro okamžitý skok na `ResetVal` (např. při nouzovém zastavení).

### `FB_SimplePID`

**PID regulátor s derivací z PV, anti-windup a bezrázovým manuálním režimem.**

- **Zdroj:** [`pous/function-blocks/FB_SimplePID.st`](../../pous/function-blocks/FB_SimplePID.st)

Derivační složku počítá ze změny měřené hodnoty `PV` (ne chyby), takže skok žádané hodnoty `SP` nezpůsobí ráz výstupu. Podmíněná integrace zastaví nárůst `I` složky v saturaci (anti-windup) a v `ManualMode` sleduje `ManualOut` pro bezrázový návrat do automatu.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje PID; při FALSE resetuje integrační složku |
| `ManualMode` | `BOOL` | `FALSE` | TRUE přepne do manuálního režimu se sledováním výstupu |
| `ManualOut` | `REAL` | `0.0` | Manuálně požadovaný výstup |
| `SP` | `REAL` | — | Žádaná hodnota (SP) |
| `PV` | `REAL` | — | Měřená veličina (PV) |
| `Kp` | `REAL` | `1.0` | Proporcionální zesílení (kladné) |
| `Ki` | `REAL` | `0.1` | Integrační zesílení (1/s; 0 vypne I složku) |
| `Kd` | `REAL` | `0.0` | Derivační zesílení (s; 0 vypne D složku) |
| `DtSec` | `REAL` | `0.05` | Doba cyklu PLC úlohy v sekundách |
| `Deadband` | `REAL` | `0.0` | Pásmo necitlivosti odchylky kolem SP |
| `OutMin` | `REAL` | `0.0` | Dolní omezení výstupu |
| `OutMax` | `REAL` | `100.0` | Horní omezení výstupu |
| `Reverse` | `BOOL` | `FALSE` | FALSE = topení, TRUE = chlazení |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Omezený výstup regulátoru |
| `Error` | `REAL` | — | Regulační odchylka (po pásmu necitlivosti) |
| `Saturated` | `BOOL` | — | TRUE pokud výstup narazil na `OutMin` nebo `OutMax` |

> **Poznámka:** Hodnota `DtSec` musí odpovídat periodě PLC úlohy v sekundách (např. `T#50ms` -> `0.05`). Pro P/PD režim nastavte `Ki := 0.0`, pro P/PI režim `Kd := 0.0`.

### `FB_SlowPWM`

**Pomalu spínané PWM pro SSR relé, topné spirály a stykače.**

- **Zdroj:** [`pous/function-blocks/FB_SlowPWM.st`](../../pous/function-blocks/FB_SlowPWM.st)

Převádí spojitý požadavek výkonu `0..100 %` (typicky z `FB_SimplePID`) na digitální výstup `Q` s nastavitelnou periodou `PeriodSec`. Parametr `MinPulseSec` odřízne extrémně krátké pulzy u nuly i u maxima, čímž šetří mechanická relé.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje výstup; při FALSE vynuluje fázi periody |
| `Duty` | `REAL` | `0.0` | Požadovaná střída (`0.0..100.0 %`) |
| `PeriodSec` | `REAL` | `4.0` | Délka PWM periody v sekundách (min 0.1 s) |
| `MinPulseSec` | `REAL` | `0.2` | Minimální doba sepnutí/rozepnutí v sekundách |
| `DtSec` | `REAL` | `0.05` | Doba cyklu PLC úlohy v sekundách |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Digitální výstup pro SSR nebo relé |

> **Poznámka:** Typická hodnota `PeriodSec`: `1.0 - 2.0 s` pro SSR relé spínané v nule, `10.0 - 30.0 s` pro elektromechanická relé.

---

## Bezpečnost a diagnostika

### `FB_AlarmLatch`

**Průmyslový alarm s filtrem zákmitů, podržením a potvrzením (ACK).**

- **Zdroj:** [`pous/function-blocks/FB_AlarmLatch.st`](../../pous/function-blocks/FB_AlarmLatch.st)

Ignoruje krátké zákmity kratší než `OnDelay`, skutečnou poruchu podrží a drží signál `Unacked` až do náběžné hrany na `Ack` (zaseknuté tlačítko tedy nezakryje nový alarm). Po potvrzení a odeznění poruchy se alarm sám zruší.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje vyhodnocení; při FALSE alarm smaže |
| `FaultIn` | `BOOL` | — | Vstup poruchového signálu |
| `OnDelay` | `TIME` | `T#500ms` | Prodleva před zapsáním alarmu |
| `AutoReset` | `BOOL` | `FALSE` | TRUE zruší alarm i bez ACK po odeznění poruchy |
| `Ack` | `BOOL` | — | Potvrzení alarmu (reaguje na náběžnou hranu) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `AlarmActive` | `BOOL` | — | Odrušená porucha právě trvá |
| `AlarmLatched` | `BOOL` | — | Alarm je aktivní nebo čeká na potvrzení |
| `Unacked` | `BOOL` | — | TRUE do potvrzení (pro blikání / houkačku) |
| `NewAlarmPulse` | `BOOL` | — | Pulz 1 cyklus při vzniku nového alarmu |

> **Poznámka:** Výstup `Unacked` zapojte do `FB_BlinkPattern` pro blikající kontrolku nebo bzučák a kombinaci `AlarmLatched AND NOT Unacked` pro trvale svítící potvrzenou poruchu.

### `FB_CommWatchdog`

**Hlídač komunikace (Heartbeat / Fail-Safe) proti zamrznutí výstupů.**

- **Zdroj:** [`pous/function-blocks/FB_CommWatchdog.st`](../../pous/function-blocks/FB_CommWatchdog.st)

Sleduje libovolnou změnu (náběžnou i sestupnou hranu) bitu `Heartbeat` z nadřazeného PLC, HMI nebo serveru. Pokud nedojde k přepnutí během `Timeout`, aktivuje se `SafeMode`, kterým lze bezpečně odstavit topení, ventily či pohony.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje hlídač; při FALSE je `SafeMode = TRUE` |
| `Heartbeat` | `BOOL` | — | Pulzující bit životaschopnosti ze serveru / HMI |
| `Timeout` | `TIME` | `T#5s` | Maximální prodleva bez změny před vyhlášením poruchy |
| `AutoRecover` | `BOOL` | `TRUE` | TRUE samo zruší poruchu po obnovení hran |
| `AckReset` | `BOOL` | `FALSE` | Ruční reset poruchy |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `CommOK` | `BOOL` | — | TRUE pokud komunikace běží bez výpadku |
| `Fault` | `BOOL` | — | Podržený příznak výpadku komunikace |
| `SafeMode` | `BOOL` | — | Bezpečný stav (`Fault OR NOT Enable`) |

> **Poznámka:** V bezpečnostně citlivých aplikacích nastavte `AutoRecover := FALSE`, aby bylo po obnově spojení nutné ruční potvrzení přes `AckReset`.

### `FB_RuntimeCounter`

**Bezztrátové počítadlo motohodin s obnovou stavu a servisním alarmem.**

- **Zdroj:** [`pous/function-blocks/FB_RuntimeCounter.st`](../../pous/function-blocks/FB_RuntimeCounter.st)

Sčítá přímo `DtSec` v akumulátoru místo samoresetujícího se časovače `TON` (který by každou sekundu ztratil jeden cyklus). Přes `LoadEn`/`LoadSec` lze po restartu MCU obnovit stav z EEPROM/FRAM nebo Modbusu.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Run` | `BOOL` | — | TRUE po dobu chodu zařízení |
| `DtSec` | `REAL` | `0.05` | Doba cyklu PLC úlohy v sekundách |
| `ServiceHours` | `UDINT` | `100` | Limit hodin pro `ServiceDue` (0 vypne) |
| `LoadEn` | `BOOL` | `FALSE` | Náběžná hrana načte `LoadSec` do čítače |
| `LoadSec` | `UDINT` | `0` | Přednastavená hodnota v sekundách |
| `Reset` | `BOOL` | `FALSE` | Náběžná hrana vynuluje počítadlo |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `TotalSec` | `UDINT` | — | Celkový součet v sekundách |
| `Hours` | `UDINT` | — | Celé odpracované hodiny |
| `Minutes` | `UINT` | — | Zbývající minuty (`0..59`) |
| `Seconds` | `UINT` | — | Zbývající sekundy (`0..59`) |
| `ServiceDue` | `BOOL` | — | TRUE pokud `Hours >= ServiceHours` (> 0) |

> **Poznámka:** Výstup `TotalSec` (`UDINT`) vystavte přes dva 16bitové Modbus registry (`%MD`) pro dlouhodobé ukládání v HMI/SCADA.

### `FB_StallDetect`

**Detekce zaseknutí pohonu a ztráty zpětné vazby s bezpečným odpojením.**

- **Zdroj:** [`pous/function-blocks/FB_StallDetect.st`](../../pous/function-blocks/FB_StallDetect.st)

Ověřuje, že pohon skutečně reaguje na povel `Cmd`. V režimu `PulseMode = FALSE` čeká na kontakt stykače/koncáku; v `PulseMode = TRUE` hlídá po rozběhové pauze `StartupIgnore` pravidelné změny hran snímače pohybu. Při chybě ihned vypne `SafeCmd`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje hlídání; při FALSE poruchu smaže |
| `Cmd` | `BOOL` | — | Požadovaný povel pro spuštění pohonu |
| `Feedback` | `BOOL` | — | Pomocný kontakt, koncák nebo pulzní snímač pohybu |
| `PulseMode` | `BOOL` | `FALSE` | FALSE = stavová vazba, TRUE = změna hran |
| `StartupIgnore` | `TIME` | `T#0s` | Rozběhová pauza před zahájením kontroly |
| `Timeout` | `TIME` | `T#5s` | Maximální prodleva bez vazby (`T#0s` vypne) |
| `AutoReset` | `BOOL` | `FALSE` | TRUE smaže poruchu po vypnutí `Cmd` |
| `AckReset` | `BOOL` | `FALSE` | Ruční reset poruchy náběžnou hranou |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `SafeCmd` | `BOOL` | — | Bezpečný povel pro pohon (`FALSE` při poruše) |
| `Fault` | `BOOL` | — | Podržená porucha zaseknutí / chybějící vazby |
| `Monitoring` | `BOOL` | — | TRUE během aktivního hlídání pohybu |

> **Poznámka:** Pro pomalejší snímače otáček nebo pohybu nastavte `Timeout` alespoň na 2-3násobek nejdelší běžné prodlevy mezi pulzy.

---

## Řízení procesů a časování

### `FB_FlowTotalizer`

**Průtokový totalizér a dávkovač (pulzní režim i integrace `L/min`).**

- **Zdroj:** [`pous/function-blocks/FB_FlowTotalizer.st`](../../pous/function-blocks/FB_FlowTotalizer.st)

Sčítá proteklý objem buď z pulzů (`UsePulseMode = TRUE`), nebo integrací spojitého průtoku `RatePerMin` (`UsePulseMode = FALSE`). Má oddělený reset dávky i celkového součtu a signál `BatchDone` pro vypnutí čerpadla či ventilu.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje načítání objemu |
| `UsePulseMode` | `BOOL` | `TRUE` | TRUE = hrany `PulseIn`; FALSE = integrace `RatePerMin` |
| `PulseIn` | `BOOL` | `FALSE` | Digitální pulzní vstup vodoměru |
| `UnitsPerPulse` | `REAL` | `1.0` | Objem přičtený na jeden pulz |
| `RatePerMin` | `REAL` | `0.0` | Okamžitý průtok (jednotky/min) |
| `DtSec` | `REAL` | `0.05` | Doba cyklu PLC úlohy v sekundách |
| `BatchTarget` | `REAL` | `0.0` | Cílový objem dávky (0 vypne `BatchDone`) |
| `ResetBatch` | `BOOL` | `FALSE` | Náběžná hrana vynuluje jen `BatchVal` |
| `ResetTotal` | `BOOL` | `FALSE` | Náběžná hrana vynuluje vše |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `TotalVal` | `REAL` | — | Celkový načítaný objem |
| `BatchVal` | `REAL` | — | Objem aktuální dávky |
| `Remaining` | `REAL` | — | Zbývající objem do `BatchTarget` |
| `BatchDone` | `BOOL` | — | TRUE při dosažení `BatchTarget` (> 0) |
| `PulseCount` | `UDINT` | — | Bezztrátový čítač pulzů (`UDINT`) |

> **Poznámka:** Pulzní režim čte vstup v rytmu PLC cyklu (vhodné pro pomalejší vodoměry do několika Hz). Pro dlouhodobé bezztrátové součty sledujte `PulseCount` (`UDINT`), protože `REAL` nad cca 7 platných číslic ztrácí desetinná místa.

### `FB_StepSeq`

**Krokový sekvencer se skokem a hlídáním timeoutu každého kroku.**

- **Zdroj:** [`pous/function-blocks/FB_StepSeq.st`](../../pous/function-blocks/FB_StepSeq.st)

Čistý základ pro stavové automaty (krok `0` = klid, `1..MaxStep` = aktivní kroky) s integrovaným watchdogem každého kroku. Pokud přechod nepřijde do `StepTimeout`, sekvence se zastaví na zaseknutém kroku a zvedne `TimeoutFault`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje sekvencer; při FALSE skočí na krok 0 |
| `Reset` | `BOOL` | `FALSE` | Resetuje na krok 0 a maže timeout chybu |
| `NextStep` | `BOOL` | — | Podmínka přechodu na další krok |
| `EdgeMode` | `BOOL` | `TRUE` | TRUE = hrana; FALSE = podmínka s 1cyklovou pauzou |
| `MaxStep` | `INT` | `5` | Poslední krok před návratem na 0 |
| `JumpEn` | `BOOL` | `FALSE` | Náběžná hrana skočí na `JumpTarget` a smaže chybu |
| `JumpTarget` | `INT` | `0` | Cílový krok pro skok |
| `StepTimeout` | `TIME` | `T#10s` | Max. doba v jednom kroku (`T#0s` vypne) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Step` | `INT` | — | Aktuální číslo kroku (`0..MaxStep`) |
| `StepEntered` | `BOOL` | — | Pulz 1 cyklus při každé změně kroku |
| `StepTimeOK` | `BOOL` | — | TRUE pokud běží aktivní krok bez poruchy času |
| `TimeoutFault` | `BOOL` | — | TRUE při překročení `StepTimeout` |

> **Poznámka:** Při napájení z trvalých podmínek čidel nastavte `EdgeMode := FALSE`, aby jednocyklová pojistka zabránila přeskočení více kroků najednou.

### `FB_TimeWindow`

**Denní a týdenní časový spínač s podporou oken přes půlnoc.**

- **Zdroj:** [`pous/function-blocks/FB_TimeWindow.st`](../../pous/function-blocks/FB_TimeWindow.st)

Vyhodnocuje časové plány podle hodiny, minuty a volitelně dne v týdnu dodaných z NTP, RTC nebo Modbusu. Správně zpracuje noční intervaly typu `22:00..06:00` včetně příslušnosti k předchozímu dni při filtrování podle masky `DayMask`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje výstup |
| `CurHour` | `UINT` | `0` | Aktuální hodina (`0..23`) |
| `CurMin` | `UINT` | `0` | Aktuální minuta (`0..59`) |
| `CurDay` | `UINT` | `1` | Aktuální den (`1 = Po .. 7 = Ne`) |
| `StartHour` | `UINT` | `6` | Hodina začátku okna (`0..23`) |
| `StartMin` | `UINT` | `0` | Minuta začátku okna (`0..59`) |
| `StopHour` | `UINT` | `22` | Hodina konce okna (`0..23`) |
| `StopMin` | `UINT` | `0` | Minuta konce okna (`0..59`) |
| `UseDayMask` | `BOOL` | `FALSE` | TRUE zapne filtrování podle dnů v týdnu |
| `DayMask` | `UINT` | `127` | Bitová maska dnů (bit 0 = Po .. bit 6 = Ne) |
| `ForceOn` | `BOOL` | `FALSE` | Manuální vynucení zapnutí |
| `ForceOff` | `BOOL` | `FALSE` | Manuální vynucení vypnutí (nejvyšší priorita) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Výsledný spínaný výstup |
| `InWindow` | `BOOL` | — | TRUE pokud aktuální čas spadá do okna |
| `TimeErr` | `BOOL` | — | TRUE při neplatné hodnotě hodiny, minuty nebo dne |

> **Poznámka:** Bity `DayMask`: bit 0 = Po (1), bit 1 = Út (2), ..., bit 6 = Ne (64). Časté hodnoty: `31` = Po-Pá, `96` = So-Ne, `127` = každý den. `ForceOff` má nejvyšší prioritu.

---

## Komunikace a Modbus

### `FB_Pack8`

**Sbalí 8 bitů BOOL do jednoho registru UINT (0..255).**

- **Zdroj:** [`pous/function-blocks/FB_Pack8.st`](../../pous/function-blocks/FB_Pack8.st)

Používá čistou `UINT` aritmetiku bez bitových masek, takže se bez problémů přeloží v každé verzi MatIEC. Dvě instance spojíte do jednoho 16bitového Modbus registru výrazem `Reg := Low.OutReg + (High.OutReg * 256);`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `B0` | `BOOL` | `FALSE` | Vstup bitu 0 (váha 1) |
| `B1` | `BOOL` | `FALSE` | Vstup bitu 1 (váha 2) |
| `B2` | `BOOL` | `FALSE` | Vstup bitu 2 (váha 4) |
| `B3` | `BOOL` | `FALSE` | Vstup bitu 3 (váha 8) |
| `B4` | `BOOL` | `FALSE` | Vstup bitu 4 (váha 16) |
| `B5` | `BOOL` | `FALSE` | Vstup bitu 5 (váha 32) |
| `B6` | `BOOL` | `FALSE` | Vstup bitu 6 (váha 64) |
| `B7` | `BOOL` | `FALSE` | Vstup bitu 7 (váha 128) |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `OutReg` | `UINT` | — | Sbalená hodnota bajtu (`0..255`) |
| `ActiveCount` | `UINT` | — | Počet aktivních vstupů (`0..8`) |
| `AnyOn` | `BOOL` | — | TRUE pokud je alespoň jeden bit aktivní |

> **Poznámka:** Lze přímo napojit i na `DayMask` bloku `FB_TimeWindow` ze sedmi přepínačů dnů (`B0` = Po .. `B6` = Ne).

### `FB_Unpack8`

**Rozbalí dolní nebo horní bajt registru UINT na 8 výstupů BOOL.**

- **Zdroj:** [`pous/function-blocks/FB_Unpack8.st`](../../pous/function-blocks/FB_Unpack8.st)

Extrahuje bity `0..7` (`UseHighByte = FALSE`) nebo `8..15` (`UseHighByte = TRUE`) z 16bitového Modbus registru pomocí čistého celočíselného dělení a operace `MOD`.

#### Vstupy (`VAR_INPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Povoluje rozbalení |
| `InReg` | `UINT` | — | 16bitový zdrojový registr (např. Modbus `%MW` / `%IW`) |
| `UseHighByte` | `BOOL` | `FALSE` | FALSE = bity 0..7; TRUE = bity 8..15 |
| `ClearOnDisable` | `BOOL` | `TRUE` | TRUE vynuluje výstupy při `Enable = FALSE` |

#### Výstupy (`VAR_OUTPUT`)

| Název | Typ | Výchozí | Popis |
| :--- | :--- | :--- | :--- |
| `B0` | `BOOL` | — | Výstup bitu 0 |
| `B1` | `BOOL` | — | Výstup bitu 1 |
| `B2` | `BOOL` | — | Výstup bitu 2 |
| `B3` | `BOOL` | — | Výstup bitu 3 |
| `B4` | `BOOL` | — | Výstup bitu 4 |
| `B5` | `BOOL` | — | Výstup bitu 5 |
| `B6` | `BOOL` | — | Výstup bitu 6 |
| `B7` | `BOOL` | — | Výstup bitu 7 |
| `ByteVal` | `UINT` | — | Extrahovaná hodnota bajtu (`0..255`) |
| `ActiveCount` | `UINT` | — | Počet aktivních výstupů (`0..8`) |
| `AnyOn` | `BOOL` | — | TRUE pokud je alespoň jeden bit aktivní |

> **Poznámka:** Pokud mají výstupy při vypnutí `Enable` podržet poslední platný stav, nastavte `ClearOnDisable := FALSE`.


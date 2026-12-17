# Changelog

All notable changes to **uPLC-Core** are documented in this file.

## [1.0.0] - 2026-12-17

### Added
- Initial public release with **24 native OpenPLC Editor v4 (`plc-library`) IEC 61131-3 ST Function Blocks (also MatIEC-compatible)** organized into 6 categories:
  - **I/O & UI:** `FB_ButtonCtrl`, `FB_BlinkPattern`, `FB_QuadEncoder`
  - **Signal & Sensors:** `FB_Median3`, `FB_AnalogScaleFilter`, `FB_LinearLUT5`, `FB_SensorDiag`
  - **Control & Actuators:** `FB_HysteresisRelay`, `FB_SimplePID`, `FB_SlowPWM`, `FB_RampGen`, `FB_MotorHBridge`, `FB_MotorPwmBoost`, `FB_AnalogToServo`, `FB_LeadLag2`
  - **Safety & Diagnostics:** `FB_CommWatchdog`, `FB_AlarmLatch`, `FB_StallDetect`, `FB_RuntimeCounter`
  - **Process & Scheduling:** `FB_StepSeq`, `FB_FlowTotalizer`, `FB_TimeWindow`
  - **Communications & Modbus:** `FB_Pack8`, `FB_Unpack8`
- Combined library file: `dist/uPLC-Core_all.st`.
- 4 complete ST example programs under `examples/`.
- Full bilingual documentation in English (`README.md`, `docs/en/`) and Czech (`README.cs.md`, `docs/cs/`).
- Lightweight Python sanity checker: `tools/validate_st.py`.
- Native OpenPLC Editor v4 library layout (`project.json`, `library.json`, flat `pous/function-blocks/FB_*.st`, `devices/`, `datatypes/`, `build/`).

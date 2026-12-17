# Contributing / Přispívání

## English
Thank you for contributing to **uPLC-Core**!

When adding or modifying a Function Block:
1. Place the block directly in `pous/function-blocks/FB_<PascalCase>.st` (flat OpenPLC Editor v4 layout) with `FUNCTION_BLOCK FB_<PascalCase>` on line 1.
2. Keep `.st` files **pure ASCII** with standard `(* ... *)` comments only (no `//`).
3. Avoid `ARRAY` types inside Function Blocks and avoid `TIME_TO_REAL` / `REAL_TO_TIME` conversions so blocks compile cleanly in both **STruC++** (OpenPLC v4) and **MatIEC** (OpenPLC v3).
4. Keep `pous/programs/` empty (place sample programs under `examples/`) so **Build → Build Library** stays clean.
5. Regenerate or update `dist/uPLC-Core_all.st` and update both English (`docs/en/`) and Czech (`docs/cs/`) documentation.
6. Run the validator before opening a Pull Request:
   ```bash
   python3 tools/validate_st.py
   ```

---

## Česky
Děkujeme za každý příspěvek do knihovny **uPLC-Core**!

Při přidávání nebo úpravě funkčního bloku dodržujte prosím tyto zásady:
1. Blok uložte přímo do `pous/function-blocks/FB_<PascalCase>.st` (nativní plochý layout OpenPLC Editoru v4) s deklarací `FUNCTION_BLOCK FB_<PascalCase>` hned na prvním řádku.
2. Soubory `.st` udržujte v čistém **ASCII** kódování a používejte pouze komentáře `(* ... *)` (žádné `//`).
3. Vyhněte se polím `ARRAY` uvnitř FB a převodům `TIME_TO_REAL` / `REAL_TO_TIME`, aby bloky zůstaly přenositelné mezi **STruC++** (OpenPLC v4) i **MatIEC** (OpenPLC v3).
4. Složku `pous/programs/` ponechte prázdnou (ukázkové programy patří do `examples/`), aby zůstalo čisté **Build → Build Library**.
5. Aktualizujte kombinovaný soubor `dist/uPLC-Core_all.st` i anglickou (`docs/en/`) a českou (`docs/cs/`) dokumentaci.
6. Před vytvořením Pull Requestu spusťte kontrolní skript:
   ```bash
   python3 tools/validate_st.py
   ```

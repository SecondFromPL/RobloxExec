# RobloxExec

Publiczny zestaw skryptów Luau dla planowanego klienta Android. `manifest.json` określa kolejność uruchamiania. Każdy wpis zawiera:

- `order`: kolejność rosnąca; wartości muszą być unikalne;
- `path`: ścieżkę do pliku `.luau` w tym repozytorium;
- `on_error`: `stop` zatrzymuje dalsze skrypty, `continue` pomija wadliwy skrypt i uruchamia następny.

Pierwszy skrypt tworzy przycisk `R` i otwierany nim panel w `PlayerGui`. Można go uruchamiać ponownie: usuwa poprzedni panel przed utworzeniem nowego.

**Stan:** repozytorium zawiera manifest i skrypt UI. Klient APK oraz most do VM Luau są w przygotowaniu; sama obecność tych plików nie uruchamia ich w aplikacji Roblox.

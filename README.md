# RobloxExec

Publiczny zestaw skryptów Luau dla planowanego klienta Android. `manifest.json` określa kolejność uruchamiania. Każdy wpis zawiera:

- `order`: kolejność rosnąca; wartości muszą być unikalne;
- `path`: ścieżkę do pliku `.luau` w tym repozytorium;
- `on_error`: `stop` zatrzymuje dalsze skrypty, `continue` pomija wadliwy skrypt i uruchamia następny.

Pierwszy skrypt tworzy przycisk `R` i otwierany nim panel w `PlayerGui`. Można go uruchamiać ponownie: usuwa poprzedni panel przed utworzeniem nowego.

`bootstrap.luau` jest źródłem kodu osadzanego w planowanym APK. Przy wejściu do gry pobiera identyfikator commita gałęzi `main`, następnie manifest i wszystkie skrypty z tego samego commita. Po pełnym pobraniu zapisuje zestaw do lokalnego cache. Przy błędzie sieci korzysta z ostatniego kompletnego zestawu. Błędy kompilacji i wykonania są obsługiwane zgodnie z `on_error`.

Kod natywny klienta jest dostosowany z projektu [Basalt Android](https://github.com/am0y/basalt-android) na licencji MIT. Informacje o licencjach są w `third_party/` i w lokalnie zbudowanym APK. Baza klienta to Roblox 2.744.1081 ARM64; biblioteki i klasy Arceus nie są używane.

**Stan:** lokalne APK zostało zbudowane i przeszło statyczną kontrolę podpisu oraz zawartości. Nie było instalowane ani uruchamiane w grze, więc wykonanie skryptów i zgodność tej starszej wersji z serwerami Roblox pozostają niepotwierdzone.

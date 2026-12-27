# RobloxExec

Publiczny zestaw skryptów Luau dla planowanego klienta Android. `manifest.json` określa kolejność uruchamiania. Każdy wpis zawiera:

- `order`: kolejność rosnąca; wartości muszą być unikalne;
- `path`: ścieżkę do pliku `.luau` w tym repozytorium;
- `on_error`: `stop` zatrzymuje dalsze skrypty, `continue` pomija wadliwy skrypt i uruchamia następny.

`scripts/01_ui.luau` tworzy jeden panel w `PlayerGui`, otwierany pływającym przyciskiem `R`. Następne skrypty manifestu dodają własne zakładki. Obecnie są to `Ja`, `Teleport`, `Pojazdy` i `Emotki`.

Nowa zakładka rejestruje się przez `RobloxExecUI:section(id, etykieta, kolejność)`. Panel udostępnia API w `getgenv().RobloxExecUI` i `_G.RobloxExecUI`. Sekcja ma metody `label`, `button`, `field`, `list`, `status`, `own` i `onDestroy`:

```lua
local shared = (type(getgenv) == "function" and getgenv()) or _G
local panel = assert(shared.RobloxExecUI or _G.RobloxExecUI)
local sekcja = panel:section("przyklad", "Przykład", 50)
sekcja:button("Uruchom", function()
    sekcja:status("Wykonano")
end)
```

Ponowne załadowanie pliku z tym samym ID zastępuje jego zakładkę. `onDestroy` powinien wyłączać pętle i połączenia zdarzeń tego pliku. Ponowne załadowanie `01_ui.luau` usuwa poprzedni panel i jego sekcje.

## Uruchomienie na PC

W executorze Windows obsługującym `game:HttpGet` i `loadstring` wykonaj:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/SecondFromPL/RobloxExec/main/pc_loader.lua"))()
```

`pc_loader.lua` pobiera manifest i uruchamia panel oraz zakładki w tej samej kolejności co APK. Na ekranie pojawi się przycisk `R`. Plik APK jest przeznaczony dla Androida ARM64; powyższy kod korzysta z klienta Roblox i executora na PC.

`bootstrap.luau` jest źródłem kodu osadzanego w APK. Przy wejściu do gry pobiera manifest i skrypty z publicznej gałęzi `main`. Po pełnym pobraniu zapisuje zestaw do lokalnego cache. Przy błędzie sieci korzysta z ostatniego kompletnego zestawu. Błędy kompilacji i wykonania są obsługiwane zgodnie z `on_error`.

Kod natywny klienta jest dostosowany z projektu [Basalt Android](https://github.com/am0y/basalt-android) na licencji MIT. Informacje o licencjach są w `third_party/` i w lokalnie zbudowanym APK. Baza klienta to Roblox 2.744.1081 ARM64; biblioteki i klasy Arceus nie są używane.

**Stan:** lokalne APK zostało zbudowane i przeszło statyczną kontrolę podpisu oraz zawartości. Nie było instalowane ani uruchamiane w grze, więc wykonanie skryptów i zgodność tej starszej wersji z serwerami Roblox pozostają niepotwierdzone.

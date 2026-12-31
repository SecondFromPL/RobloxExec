# Aktualizacje panelu 2.750

Źródłem panelu jest `make_panel_modules.py`. Po zmianie jego instrukcji uruchom w katalogu roboczym zawierającym `RobloxExec` i `analysis`:

```powershell
python .\RobloxExec\updates\750\make_panel_modules.py
```

Generator wymaga lokalnego `analysis/luau_750/build_host/luau-compile.exe`. Zapisuje `panel.bundle` tutaj oraz `panel_750.h` w `analysis/robloxexec_build/port750_probe`. Do aktualizacji panelu na telefonie wypchnij nowy `panel.bundle` na `main`. APK pobiera go przy starcie procesu z `raw.githubusercontent.com`; po dołączeniu do gry uruchamia pobraną wersję i zapisuje ją lokalnie po pełnym uruchomieniu panelu. Jeżeli sieć jest niedostępna, działa ostatnia zapisana paczka, a w ostateczności panel osadzony w APK. Gdy pobieranie trwa dłużej niż osiem sekund od pierwszego sprawdzenia gry, bieżąca sesja użyje dostępnej wersji, a nowa będzie dostępna przy następnym uruchomieniu.

Format `panel.bundle`: `RE750PK1`, liczba modułów `uint32 LE`, następnie dla każdego modułu długość `uint32 LE` i źródło UTF-8 Luau, na końcu CRC32 `uint32 LE`. Loader ogranicza paczkę do 128 KiB, 512 modułów i 1024 bajtów na moduł; kompiluje każdy moduł przed zapisaniem. Paczka jest pobierana przez HTTPS z tego repozytorium. Zmiany w kodzie natywnym wymagają nowego APK; loader jest przypięty do silnika Roblox 2.750.2046 ARM64.

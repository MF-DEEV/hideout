# Ghost: plan projektu

Ghost przygotowuje Maca do udostępniania ekranu. Wycisza powiadomienia, chowa prywatne okna i ostrzega, gdy na ekran wchodzi coś poufnego. Po skończonym udostępnianiu przywraca wszystko tak, jak było.

## 1. Ustalenia

| Temat               | Decyzja                                                                        |
| ------------------- | ------------------------------------------------------------------------------ |
| Platforma           | natywna apka macOS: Swift 6 + SwiftUI, AppKit tam, gdzie SwiftUI nie sięga     |
| Minimalny system    | macOS 26 Tahoe (Liquid Glass jest dopiero od 26). Testy na 26 i 27 Golden Gate |
| Licencja            | open source, MIT                                                               |
| Repo                | prywatne `MF-DEEV/ghost`, folder `~/Desktop/Projekty/ghost`                    |
| Koszt               | zero: bez konta Apple Developer, bez notaryzacji                               |
| Język UI            | angielski                                                                      |
| Wygląd              | tylko natywne komponenty i Liquid Glass, ma wyglądać jak część systemu         |
| Gdzie widać Ghosta  | do wyboru: pasek menu, notch, pływająca pigułka, nic (tylko dźwięk)            |
| Automatyka          | wyciszanie samo, chowanie okien po jednym kliknięciu                           |
| Co uruchamia Ghosta | rozmowy i nagrywanie, osobne przełączniki                                      |
| OCR                 | w wersji 2                                                                     |
| Profile             | jeden zestaw reguł na start                                                    |
| Nazwa               | „Ghost” roboczo, docelowa przed publikacją                                     |

Dwie zmiany względem tego, co proponowałem wcześniej:

- macOS 26 zamiast 14, bo Liquid Glass nie działa na starszych systemach, a zamienniki dla 14 i 15 to podwójna robota i inny wygląd.
- Bez oficjalnego Homebrew: od września 2026 Homebrew wyłącza paczki, które nie przechodzą Gatekeepera, a bez notaryzacji nie przejdziemy.

## 2. Moduły

### 2.1 Detection: wykrywanie udostępniania

Apple nie daje API, które mówi „ktoś nagrywa ekran”, więc Ghost zgaduje po oknach i procesach.

- Skaner okien: co sekundę `CGWindowListCopyWindowInfo` i szukanie znanych okien: pasek „You're sharing your screen” w Zoomie, pasek „… is sharing your screen” w Chrome, Arc i Safari (Meet, Teams w przeglądarce), Teams, Slack huddle, Discord, FaceTime, Webex.
- Skaner procesów: procesy pomocnicze, np. `CptHost` w Zoomie, oraz nagrywanie: OBS, QuickTime, CleanShot, Loom, `screencapture`.
- Sygnatury w pliku `signatures.json` (apka, nazwa okna lub procesu, typ: rozmowa albo nagrywanie). Nowa apka to nowy wpis, bez zmian w kodzie.
- Tryb ręczny: globalny skrót i przycisk „Go Ghost” przed rozmową. To jedyna metoda, która działa zawsze.
- Stan: `idle`, `sharing(app, kind)`, `manual`. Opóźnienie na start (ok. 1 s) i na koniec (ok. 5 s), żeby Ghost nie mrugał przy przełączaniu okien.
- Do sprawdzenia w spike'u: dokładne nazwy okien w każdej apce i czy da się złapać już okno wyboru udostępniania (wtedy Ghost działa, zanim pierwsza klatka wyjdzie).

### 2.2 Quiet: wyciszanie

- Trybu Skupienia nie da się włączyć przez API. Ghost dołącza dwa Skróty („Ghost Focus On” i „Ghost Focus Off”, akcja „Set Focus”) i odpala je przez `shortcuts run`.
- Onboarding instaluje Skróty jednym kliknięciem (podpisany plik `.shortcut`).
- Ghost wyłącza tylko to, co sam włączył. Jeśli Skupienie było włączone wcześniej, nie rusza go.
- Do sprawdzenia: wyciszenie dźwięków systemowych.

### 2.3 Curtain: chowanie okien

- Reguły per apka: schowaj całą apkę, zminimalizuj okna pasujące do wzorca w tytule albo nic nie rób.
- Domyślna lista: Messages, WhatsApp, Messenger, Telegram, Signal, Mail, Passwords, 1Password, Bitwarden, Keychain Access, Photos oraz karty przeglądarki z bankiem albo trybem prywatnym (po tytule).
- Jak: `NSRunningApplication.hide()` dla całych apek (bez uprawnień) i Accessibility API do minimalizacji pojedynczych okien.
- Ikony na pulpicie: okno na poziomie pulpitu z tapetą zasłania ikony bez restartu Findera.
- Jedno kliknięcie: po wykryciu udostępniania przycisk „Hide private apps (4)”. Bez nazw apek, bo widzowie widzą wszystko, co Ghost pokazuje.
- Przywracanie: Ghost zapamiętuje, co schował, i odkrywa tylko to.

### 2.4 Watch: ostrzeżenia

- W trakcie udostępniania Ghost śledzi apkę na wierzchu i tytuł jej okna.
- Reguły: lista apek + wzorce tytułów (`.env`, `id_rsa`, `credentials`, „Passwords”, „Bank”, „Private Browsing”, „Incognito”).
- Reakcja: charakterystyczny dźwięk, neutralna czerwona kropka (bez tekstu) i opcjonalnie od razu ponowne schowanie okna.
- Ważne: od macOS 15.4 `sharingType = .none` nie chowa okna przed ScreenCaptureKit, którego używa m.in. Zoom (zgłoszenia na forach Apple, jeszcze sprawdzimy u siebie). Każde okno Ghosta może być widoczne dla widzów, więc w trakcie udostępniania żadne ostrzeżenie nie może zawierać nazwy apki ani tytułu okna.

### 2.5 Scan: OCR (wersja 2)

- Zrzut ekranu przez ScreenCaptureKit co 1-2 s, tylko w trakcie udostępniania.
- Rozpoznawanie tekstu przez Vision (tryb szybki), wszystko na urządzeniu, nic nie zapisywane.
- Wzorce z walidacją sum kontrolnych: klucze API (`sk-`, `ghp_`, `AKIA`, `xoxb-`, JWT), `-----BEGIN … PRIVATE KEY-----`, karty (Luhn), IBAN, PESEL.
- Ta sama reakcja co w Watch.

## 3. Gdzie widać Ghosta (do wyboru w ustawieniach)

- Pasek menu (domyślnie): `MenuBarExtra` w stylu okna. Pokazuje status, wykrytą apkę, przełącznik Ghosta i szybkie akcje. Ikona: SF Symbol, wypełniona, gdy Ghost działa.
- Notch: zwinięty to mała kropka statusu przy wycięciu, po najechaniu rozwija się w panel z akcjami. Na Macach bez notcha pigułka u góry na środku. Na start `DynamicNotchKit` (MIT), a jeśli nie dogada się z Liquid Glass, własny `NSPanel`.
- Pływająca pigułka (później): mała szklana kapsuła do przeciągania.
- Nic: tylko dźwięki. Ustawienia otwierają się po ponownym uruchomieniu apki albo skrótem.

Wybrać można kilka naraz, np. pasek menu i notch.

## 4. Okna apki

- Onboarding (pierwsze uruchomienie): krótko, co robi Ghost, potem karty uprawnień. Każda ma status i przycisk, który otwiera właściwe miejsce w Ustawieniach systemowych:
  - Screen Recording (tytuły okien, a w v2 OCR),
  - Accessibility (minimalizacja okien, tytuł aktywnego okna),
  - instalacja Skrótów do Skupienia.
- Ustawienia w stylu Ustawień systemowych (`NavigationSplitView` z paskiem bocznym, `Form` w stylu `.grouped`). Sekcje:
  - General (start z systemem, skrót, gdzie widać Ghosta),
  - Detection (apki do rozmów i nagrywania, przełączniki),
  - Quiet,
  - Curtain (lista reguł, dodawanie apek z listy zainstalowanych),
  - Watch (wzorce, dźwięk, automatyczne chowanie),
  - Permissions (status uprawnień),
  - About.

## 5. Design

Zasada: tylko natywne klocki, zero własnych kolorów i fontów.

- Liquid Glass: `glassEffect(_:in:)`, `GlassEffectContainer` do grupowania (szkło nie może próbkować innego szkła), `glassEffectID` do morfowania między stanami, przyciski `.buttonStyle(.glass)` i `.glassProminent`, w AppKit `NSGlassEffectView`. Szkła używamy oszczędnie, tylko na elementach unoszących się nad treścią, zgodnie z wytycznymi Apple.
- Typografia i ikony: systemowy font, SF Symbols, kolor akcentu z systemu.
- Zgodność z systemem: tryb jasny i ciemny, suwak przezroczystości szkła z macOS 27, Reduce Transparency, Increase Contrast, Reduce Motion. Natywne API obsługują to same, więc trzeba to tylko sprawdzić na zrzutach.
- Ruch: szkło morfuje między stanem zwiniętym i rozwiniętym, ikona podskakuje (`symbolEffect`) przy włączeniu Ghosta. Wszystko wyłączone przy Reduce Motion.
- Ikona apki: zrobiona w Icon Composer (`.icon`), działa w trybach jasnym, ciemnym, tinted i clear.
- Proces przy implementacji UI: `ui-ux-pro-max` prowadzi (to UI produktu), reguły anty-szablonowe z taste-skill, wszystkie teksty przez humanizer, zrzuty każdego miejsca w trybie jasnym i ciemnym przed oddaniem.
- Wzorce: Centrum sterowania, Ustawienia systemowe, przykład Landmarks od Apple.

## 6. Prywatność

- Zero telemetrii. Sieć tylko do sprawdzania aktualizacji, gdy repo będzie publiczne.
- Tytuły okien i wyniki OCR nigdy nie trafiają na dysk ani do logów (`os.Logger` z `privacy: .private`).
- Reguły i ustawienia lokalnie w `~/Library/Application Support/Ghost`.
- Apka bez sandboxa, bo Accessibility i lista procesów tego wymagają. Przez to i tak nie trafi do App Store.

## 7. Dystrybucja bez notaryzacji

- Podpis: stały, samopodpisany certyfikat w Pęku kluczy, jak w Vorssaincie. Przy podpisie ad hoc każdy build ma inną tożsamość i macOS kasuje uprawnienia Screen Recording i Accessibility po każdej aktualizacji. Klucz certyfikatu trzeba zbackupować.
- Paczka: DMG z `hdiutil` w GitHub Releases.
- Pierwsze uruchomienie: Gatekeeper zablokuje apkę. README pokazuje dwie drogi: Ustawienia systemowe → Prywatność i ochrona → „Open Anyway” albo `xattr -dr com.apple.quarantine /Applications/Ghost.app`.
- Aktualizacje: Sparkle 2 z kluczem EdDSA (za darmo). Włączamy dopiero przy publicznym repo, bo appcast musi być dostępny bez logowania.
- Homebrew: oficjalny cask odpada. Własny tap `MF-DEEV/homebrew-tap` w wersji 2, jeśli będzie sens.

## 8. Biblioteki

Apple: SwiftUI, AppKit, CoreGraphics, ApplicationServices (Accessibility), ScreenCaptureKit, Vision, ServiceManagement (start z systemem), `os.Logger`.

Zewnętrzne (wszystkie MIT):

- `KeyboardShortcuts` (sindresorhus): globalny skrót z natywnym polem do nagrywania,
- `DynamicNotchKit`: notch,
- `Sparkle`: aktualizacje (później).

## 9. Struktura repo

```
ghost/
  Ghost.xcodeproj            (foldery synchronizowane, mało konfliktów)
  Ghost/
    App/                     cykl życia, apka bez ikony w Docku (LSUIElement)
    Detection/               skanery, sygnatury, maszyna stanów
    Quiet/                   Skróty, Skupienie
    Curtain/                 reguły, chowanie, zasłona pulpitu, przywracanie
    Watch/                   śledzenie aktywnego okna, ostrzeżenia
    Surfaces/                MenuBar/, Notch/, Pill/
    Settings/  Onboarding/  Support/
    Resources/               signatures.json, dźwięki, Ghost.icon, Localizable.xcstrings
  GhostTests/
    Fixtures/windowlists/    zapisane listy okien z prawdziwych sesji
  scripts/                   build.sh, signing.sh, dmg.sh, check.sh
  docs/                      SIGNATURES.md (jak dodać apkę)
  README.md  LICENSE
```

## 10. Testy i weryfikacja

- Jednostkowe (Swift Testing): dopasowanie reguł, wzorce i sumy kontrolne (Luhn, IBAN, PESEL), maszyna stanów z opóźnieniami, przywracanie (odkrywa tylko to, co schował Ghost).
- Fixtury wykrywania: listy okien zapisane w JSON podczas prawdziwego udostępniania w każdej apce. Testy na nich łapią regresje sygnatur.
- E2E automatyczne: lokalna strona z `getDisplayMedia()` odpalona w Chrome i Safari wywołuje prawdziwy pasek udostępniania, więc da się sprawdzić wykrywanie przeglądarek bez rozmowy. Nagrywanie w QuickTime też da się odpalić skryptem.
- E2E ręczne (checklista): Zoom, Meet, Teams, Slack huddle, Discord, FaceTime, OBS. Ghost włącza się w ciągu 2 s, wyłącza po końcu i wszystko przywraca.
- Lokalnie przed każdym oddaniem: `scripts/check.sh` = `swift-format lint` + build + testy. CI na GitHub Actions po upublicznieniu repo (wtedy za darmo).

## 11. Etapy

| #   | Etap                    | Co powstaje                                                                                                           | Gotowe, gdy                                                                                                                                            |
| --- | ----------------------- | --------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| M0  | Spike (1-2 dni)         | prototypy w osobnym folderze                                                                                          | znamy sygnatury Zoom, Meet, Teams; wiemy, czy `sharingType` działa na 26.6; `shortcuts run` przełącza Skupienie; DynamicNotchKit działa z Liquid Glass |
| M1  | Szkielet                | projekt Xcode, apka w pasku menu, puste Ustawienia, onboarding z uprawnieniami, stały podpis, `build.sh` i `check.sh` | apka się instaluje, a uprawnienia przeżywają ponowny build                                                                                             |
| M2  | Wykrywanie + wyciszanie | Detection, Quiet, tryb ręczny                                                                                         | pierwsza używalna wersja: start udostępniania w Zoomie lub Meet wycisza powiadomienia, koniec odcisza                                                  |
| M3  | Chowanie                | Curtain, zasłona pulpitu, przycisk „Hide private apps”                                                                | chowa i przywraca bez strat                                                                                                                            |
| M4  | Ostrzeżenia             | Watch                                                                                                                 | wejście na `.env` w trakcie udostępniania daje dźwięk i kropkę                                                                                         |
| M5  | Notch                   | Surfaces/Notch, wybór miejsca w ustawieniach                                                                          | notch i pasek menu przełączają się bez restartu                                                                                                        |
| M6  | Wydanie                 | ikona, README z GIF-em, DMG, release na GitHubie                                                                      | da się zainstalować z DMG na czystym koncie                                                                                                            |

Wersja 2: OCR, profile, reakcja już na okno wyboru udostępniania, pigułka, Sparkle i tap Homebrew po upublicznieniu, sprawdzanie, co dokładnie jest udostępniane (jedno okno czy cały ekran).

## 12. Ryzyka

- Wykrywanie to zgadywanie: apki zmieniają nazwy okien. Mitygacja: sygnatury w JSON, fixtury w testach, tryb ręczny zawsze pod ręką.
- Ghost jest widoczny dla widzów: brak niezawodnego `sharingType`. Mitygacja: w trakcie udostępniania tylko neutralne kropki i dźwięki.
- Uprawnienia odstraszają: onboarding tłumaczy każde jednym zdaniem i pokazuje, co działa bez nich (Quiet i chowanie całych apek działają bez żadnych).
- Bez notaryzacji: tarcie przy pierwszej instalacji. Mitygacja: jasna instrukcja w README, z GIF-em.
- Skróty do Skupienia: zależą od apki Skróty i akcji „Set Focus”, sprawdzamy w M0.

## Źródła

- [Apple: Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [WWDC25: Build a SwiftUI app with the new design](https://developer.apple.com/videos/play/wwdc2025/323/)
- [Apple: Landmarks, Building an app with Liquid Glass](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass)
- [LiquidGlassReference (GitHub)](https://github.com/conorluddy/LiquidGlassReference)
- [macOS 27 Golden Gate, co nowego (9to5Mac)](https://9to5mac.com/2026/09/14/macos-27-golden-gate-now-available-here-is-everything-new/)
- [Forum Apple: sharingType .none przechwytywane przez ScreenCaptureKit od 15.4](https://developer.apple.com/forums/thread/792152)
- [Forum Apple: wykrywanie udostępniania ekranu](https://developer.apple.com/forums/thread/667549)
- [Homebrew 5.0.0: wyłączanie casków bez Gatekeepera](https://brew.sh/2025/11/12/homebrew-5.0.0)
- [DynamicNotchKit (GitHub)](https://github.com/MrKai77/DynamicNotchKit)
- [Muzzle (Product Hunt)](https://www.producthunt.com/products/muzzle)

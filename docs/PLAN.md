# Ghost: plan projektu

Ghost przygotowuje Maca do udostępniania ekranu. Wycisza powiadomienia, proponuje schowanie prywatnych okien i ostrzega, gdy na ekran wchodzi coś poufnego. Po skończonym udostępnianiu przywraca wszystko tak, jak było.

## 1. Ustalenia

| Temat               | Decyzja                                                                                |
| ------------------- | -------------------------------------------------------------------------------------- |
| Platforma           | natywna apka macOS: Swift 6 + SwiftUI, AppKit tam, gdzie SwiftUI nie sięga             |
| Minimalny system    | macOS 26 Tahoe (Liquid Glass jest dopiero od 26). Testy na 26 i 27 Golden Gate         |
| Licencja            | open source, MIT                                                                       |
| Repo                | prywatne `MF-DEEV/ghost`, folder `~/Desktop/Projekty/ghost`                            |
| Koszt               | zero: bez konta Apple Developer, bez notaryzacji                                       |
| Język UI            | angielski                                                                              |
| Wygląd              | tylko natywne komponenty i Liquid Glass, ma wyglądać jak część systemu                 |
| Gdzie widać Ghosta  | do wyboru: pasek menu, notch, pływająca pigułka albo nic (wtedy tylko skróty i dźwięk) |
| Automatyka          | wyciszanie samo, chowanie okien po jednym kliknięciu                                   |
| Co uruchamia Ghosta | rozmowy i nagrywanie, osobne przełączniki                                              |
| OCR                 | w wersji 2                                                                             |
| Profile             | jeden zestaw reguł na start                                                            |
| Nazwa               | „Ghost” roboczo, docelowa przed upublicznieniem repo                                   |
| Projekt Xcode       | generowany z `project.yml` przez XcodeGen, sam `.xcodeproj` nie trafia do repo         |

Dwie zmiany względem tego, co proponowałem wcześniej:

- macOS 26 zamiast 14, bo Liquid Glass nie działa na starszych systemach, a zamienniki dla 14 i 15 to podwójna robota i inny wygląd.
- Bez oficjalnego Homebrew: od września 2026 Homebrew wyłącza paczki, które nie przechodzą Gatekeepera, a bez notaryzacji nie przejdziemy.

## 2. Moduły

### 2.1 Detection: wykrywanie udostępniania

Apple nie daje API, które mówi „ktoś nagrywa ekran”, więc Ghost zgaduje po oknach i procesach.

- Skaner okien: co sekundę `CGWindowListCopyWindowInfo` i szukanie znanych okien: pasek „You're sharing your screen” w Zoomie, pasek „… is sharing your screen” w Chrome, Arc i Safari (Meet, Teams w przeglądarce), Teams, Slack huddle, Discord, FaceTime, Webex. Nazwy okien są widoczne tylko z uprawnieniem Screen Recording.
- Skaner procesów: procesy, które istnieją tylko w trakcie udostępniania albo nagrywania, np. `CptHost` w Zoomie. Sam fakt, że działa OBS, CleanShot czy Loom, nic nie znaczy, bo te apki chodzą cały dzień. Dla nich M0 musi znaleźć sygnał, który jest tylko podczas nagrywania, a jak się nie da, zostaje tryb ręczny.
- Sygnatury w pliku `signatures.json` (apka, nazwa okna lub procesu, typ: rozmowa albo nagrywanie). Nowa apka to nowy wpis, bez zmian w kodzie.
- Tryb ręczny: globalny skrót i przycisk „Go Ghost” przed rozmową. To jedyna metoda, która działa zawsze.
- Stan to zbiór aktywnych źródeł, np. {Zoom, nagrywanie QuickTime, tryb ręczny}. Ghost działa, dopóki zbiór nie jest pusty, więc koniec jednego źródła nie wyłącza go, gdy trwa drugie.
- Opóźnienie na start (ok. 1 s) i na koniec (ok. 5 s), żeby Ghost nie mrugał przy przełączaniu okien.
- Zniknięcie paska to jeszcze nie koniec. Chrome ma na pasku przycisk „Hide”, Zoom pozwala schować swoje kontrolki, a cofnięcie uprawnienia Screen Recording w trakcie czyści wszystkie nazwy okien. W takich przypadkach Ghost czeka (stan „hold”) i przywraca dopiero, gdy rozmowa naprawdę się skończy albo użytkownik to potwierdzi (kliknięciem albo skrótem „Go Ghost”, który działa też przy powierzchni „nic”). M0 szuka drugiego sygnału, który trwa przez całe udostępnianie.
- Do sprawdzenia w M0: dokładne nazwy okien w każdej apce i czy da się złapać już okno wyboru udostępniania (wtedy Ghost działa, zanim pierwsza klatka wyjdzie).

### 2.2 Quiet: wyciszanie

- Trybu Skupienia nie da się włączyć przez API. Ghost dołącza dwa Skróty („Ghost Focus On” i „Ghost Focus Off”, akcja „Set Focus”) i odpala je przez `shortcuts run`.
- Onboarding instaluje Skróty jednym kliknięciem (plik `.shortcut` podpisany przez `shortcuts sign`).
- Ghost wyłącza tylko to, co sam włączył. Jeśli Skupienie było włączone wcześniej albo użytkownik zmienił je w trakcie rozmowy (np. na „Work”), Ghost go nie rusza. Do tego trzeba umieć odczytać bieżące Skupienie, co sprawdza M0.
- Skupienie synchronizuje się z iPhone'em, jeśli włączone jest „Share across devices”. Onboarding o tym mówi.
- Wyciszenie dźwięków systemowych: do sprawdzenia w M2.

### 2.3 Curtain: chowanie okien

- Reguły per apka: schowaj całą apkę, zminimalizuj okna pasujące do wzorca w tytule albo nic nie rób.
- Domyślna lista: Messages, WhatsApp, Messenger, Telegram, Signal, Mail, Passwords, 1Password, Bitwarden, Keychain Access, Photos oraz karty przeglądarki z bankiem albo trybem prywatnym (po tytule).
- Ghost nigdy nie chowa apki ani okna, przez które trwa udostępnianie. Dotyczy to też komunikatorów z listy (WhatsApp czy Messenger same umieją udostępniać ekran) i okna przeglądarki z kartą Meet.
- Jak: `NSRunningApplication.hide()` dla całych apek (bez uprawnień) i Accessibility API do minimalizacji pojedynczych okien.
- Ikony na pulpicie: okno na poziomie pulpitu z tapetą zasłania ikony bez restartu Findera.
- Jedno kliknięcie: po wykryciu udostępniania przycisk „Hide private apps (4)”. Bez nazw apek, dopóki M0 nie potwierdzi, że okna Ghosta są niewidoczne dla widzów (patrz 2.4). Przy powierzchni „nic” to samo robi skrót klawiszowy.
- Przywracanie: Ghost odkrywa tylko to, co sam schował, i nie rusza okien, które były schowane albo zminimalizowane wcześniej.
- Dziennik przywracania: co Ghost schował i co włączył (bundle ID, PID, ID okien, flaga „Skupienie włączone przez Ghosta”, bez tytułów) trafia na bieżąco do pliku. Po crashu albo wymuszonym zamknięciu Ghost przy następnym starcie odtwarza stan sprzed. Przy normalnym wyjściu przywraca wszystko przed zamknięciem.

### 2.4 Watch: ostrzeżenia

- W trakcie udostępniania Ghost śledzi apkę na wierzchu i tytuł jej okna.
- Reguły: lista apek + wzorce tytułów (`.env`, `id_rsa`, `credentials`, „Passwords”, „Bank”, „Private Browsing”, „Incognito”).
- Reakcja: charakterystyczny dźwięk, czerwona kropka i opcjonalnie od razu ponowne schowanie okna. Jeśli użytkownik celowo wróci do schowanej apki, Ghost ostrzega raz i do końca tego udostępniania jej nie chowa, żeby nie walczyć z użytkownikiem.
- Widoczność dla widzów: fora Apple piszą, że od macOS 15.4 `sharingType = .none` nie chowa okna przed ScreenCaptureKit. Test na tym Macu (macOS 26.6.2, 10.12.2026) pokazał coś odwrotnego: okno z `.none` nie trafiło ani do strumienia ScreenCaptureKit, ani do `screencapture`, a zwykłe okno obok trafiło. Zoom, Meet i Teams mogą przechwytywać inaczej, więc M0 sprawdza je osobno.
- Zasada do czasu M0: wszystkie okna Ghosta mają `sharingType = .none`, ale w trakcie udostępniania nie pokazują nazw apek ani tytułów. Jeśli M0 potwierdzi, że Zoom, Meet i Teams respektują `.none`, ostrzeżenia mogą pokazywać szczegóły.

### 2.5 Scan: OCR (wersja 2)

- Zrzut ekranu przez ScreenCaptureKit co 1-2 s, tylko w trakcie udostępniania.
- Rozpoznawanie tekstu przez Vision (tryb szybki), wszystko na urządzeniu, nic nie zapisywane.
- Wzorce z walidacją sum kontrolnych: klucze API (`sk-`, `ghp_`, `AKIA`, `xoxb-`, JWT), `-----BEGIN … PRIVATE KEY-----`, karty (Luhn), IBAN, PESEL.
- Ta sama reakcja co w Watch.

## 3. Gdzie widać Ghosta (do wyboru w ustawieniach)

- Pasek menu (domyślnie): `MenuBarExtra` w stylu okna. Pokazuje status, wykrytą apkę, przełącznik Ghosta i szybkie akcje. Ikona: SF Symbol, wypełniona, gdy Ghost działa.
- Notch: zwinięty to mała kropka statusu przy wycięciu, po najechaniu rozwija się w panel z akcjami. Na Macach bez notcha pigułka u góry na środku. Na start `DynamicNotchKit` (MIT), a jeśli nie dogada się z Liquid Glass, własny `NSPanel`.
- Pływająca pigułka (później): mała szklana kapsuła do przeciągania.
- Nic: żadnego okna ani ikony. Ghost działa przez skróty („Go Ghost” i „Hide private apps”) i dźwięki. Ustawienia otwierają się po ponownym uruchomieniu apki z Findera albo Spotlight, a wyjście jest w Ustawieniach.

Pasek menu, notch i pigułkę można łączyć, np. pasek menu i notch. „Nic” wyklucza pozostałe.

## 4. Okna apki

- Onboarding (pierwsze uruchomienie): krótko, co robi Ghost, potem karty uprawnień. Każda ma status i przycisk, który otwiera właściwe miejsce w Ustawieniach systemowych:
  - Screen Recording (nazwy okien do automatycznego wykrywania, a w v2 OCR),
  - Accessibility (minimalizacja okien, tytuł aktywnego okna),
  - instalacja Skrótów do Skupienia.
- Ustawienia w stylu Ustawień systemowych (`NavigationSplitView` z paskiem bocznym, `Form` w stylu `.grouped`). Sekcje:
  - General (start z systemem, skróty, gdzie widać Ghosta),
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
- Zgodność z systemem: tryb jasny i ciemny, ustawienie Liquid Glass Clear/Tinted (jest już w macOS 26), suwak przezroczystości z macOS 27, Reduce Transparency, Increase Contrast, Reduce Motion. Natywne API obsługują to same, więc trzeba to tylko sprawdzić na zrzutach.
- Ruch: szkło morfuje między stanem zwiniętym i rozwiniętym, ikona podskakuje (`symbolEffect`) przy włączeniu Ghosta. Wszystko wyłączone przy Reduce Motion.
- Ikona apki: zrobiona w Icon Composer (`.icon`), działa w trybach jasnym, ciemnym, tinted i clear.
- Proces przy implementacji UI: `ui-ux-pro-max` prowadzi (to UI produktu), reguły anty-szablonowe z taste-skill, wszystkie teksty przez humanizer, zrzuty każdego miejsca w trybie jasnym, ciemnym i z Reduce Transparency przed oddaniem.
- Wzorce: Centrum sterowania, Ustawienia systemowe, przykład Landmarks od Apple.

## 6. Prywatność

- Zero telemetrii. Sieć tylko do sprawdzania aktualizacji, gdy repo będzie publiczne.
- Tytuły okien i wyniki OCR nigdy nie trafiają na dysk ani do logów (`os.Logger` z `privacy: .private`). Dziennik przywracania zapisuje tylko identyfikatory.
- Reguły i ustawienia lokalnie w `~/Library/Application Support/Ghost`.
- Apka bez sandboxa, bo Accessibility i lista procesów tego wymagają. Przez to i tak nie trafi do App Store.

## 7. Dystrybucja bez notaryzacji

- Podpis: stały, samopodpisany certyfikat („Ghost Local Signing” we własnym pęku kluczy), jak w Vorssaincie. Przy podpisie ad hoc każdy build ma inną tożsamość i macOS kasuje uprawnienia Screen Recording i Accessibility po każdej aktualizacji. Klucz certyfikatu trzeba zbackupować (gdzie: do ustalenia z Dawidem).
- Paczka: DMG z `hdiutil` w GitHub Releases.
- Pierwsze uruchomienie: Gatekeeper zablokuje apkę. README pokazuje dwie drogi: Ustawienia systemowe → Prywatność i ochrona → „Open Anyway” albo `xattr -dr com.apple.quarantine /Applications/Ghost.app`.
- Aktualizacje: Sparkle 2 z kluczem EdDSA (za darmo). Włączamy po upublicznieniu repo, bo appcast musi być dostępny bez logowania.
- Homebrew: oficjalny cask odpada. Własny tap `MF-DEEV/homebrew-tap` po upublicznieniu, jeśli będzie sens.

## 8. Biblioteki

Apple: SwiftUI, AppKit, CoreGraphics, ApplicationServices (Accessibility), ScreenCaptureKit, Vision, ServiceManagement (start z systemem), `os.Logger`.

Zewnętrzne:

- `KeyboardShortcuts` (sindresorhus, MIT): globalne skróty z natywnym polem do nagrywania,
- `DynamicNotchKit` (MIT, macOS 13+): notch,
- `Sparkle` (MIT, z fragmentami na BSD): aktualizacje po upublicznieniu.

Narzędzia: XcodeGen (`brew install xcodegen`) do generowania projektu, `swift-format` z toolchaina.

## 9. Struktura repo

```
ghost/
  AGENTS.md  CLAUDE.md  README.md  LICENSE  .gitignore
  .swift-format
  project.yml                XcodeGen; Ghost.xcodeproj generowany, w .gitignore
  Ghost/
    App/                     cykl życia, apka bez ikony w Docku (LSUIElement), dziennik przywracania
    Detection/               skanery, sygnatury, zbiór aktywnych źródeł
    Quiet/                   Skróty, Skupienie
    Curtain/                 reguły, chowanie, zasłona pulpitu, przywracanie
    Watch/                   śledzenie aktywnego okna, ostrzeżenia
    Surfaces/                MenuBar/, Notch/, Pill/
    Settings/  Onboarding/  Support/
    Resources/               signatures.json, dźwięki, Ghost.icon, Localizable.xcstrings
  GhostTests/
    Fixtures/windowlists/    oczyszczone listy okien z prawdziwych sesji
  spike/                     kod z M0, nie wchodzi do apki; surowe zrzuty w spike/dumps/ (w .gitignore)
  scripts/                   build.sh, signing.sh, dmg.sh, check.sh, scrub (czyszczenie fixtur)
  docs/
    PLAN.md  DECISIONS.md  RESEARCH.md  M0-SPIKE.md
    M0-RESULTS.md            wyniki M0
    m0/                      zrzuty z M0
    SIGNATURES.md            jak dodać apkę
```

## 10. Testy i weryfikacja

- Jednostkowe (Swift Testing): dopasowanie reguł, wzorce i sumy kontrolne (Luhn, IBAN, PESEL), zbiór źródeł z opóźnieniami i stanem „hold”, przywracanie (odkrywa tylko to, co schował Ghost), odtwarzanie z dziennika po crashu.
- Fixtury wykrywania: listy okien zapisane w JSON podczas prawdziwego udostępniania w każdej apce, oczyszczone skryptem `scripts/scrub`. Testy na nich łapią regresje sygnatur.
- E2E automatyczne: lokalna strona z `getDisplayMedia()` odpalona w Chrome i Safari wywołuje prawdziwy pasek udostępniania, więc da się sprawdzić wykrywanie przeglądarek bez rozmowy. Nagrywanie w QuickTime też da się odpalić skryptem.
- E2E ręczne (checklista): Zoom, Meet, Teams, Slack huddle, Discord, FaceTime, OBS. Ghost włącza się w ciągu 2 s, wyłącza po końcu i wszystko przywraca. Do tego: schowany pasek Chrome, dwa źródła naraz, crash w trakcie (`kill -9`) i ponowne uruchomienie.
- macOS 27: ten Mac ma 26.6.2, więc w M6, przed wydaniem, test na macOS 27 w darmowej maszynie wirtualnej (UTM) albo po aktualizacji systemu.
- Lokalnie przed każdym oddaniem: `scripts/check.sh` = `swift-format lint` + build + testy. CI na GitHub Actions po upublicznieniu repo (wtedy za darmo).

## 11. Etapy

| #   | Etap                    | Co powstaje                                                                                                          | Gotowe, gdy                                                                                                                                                                                                              |
| --- | ----------------------- | -------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| M0  | Spike (1-2 dni)         | prototypy w `spike/`, `docs/M0-RESULTS.md`                                                                           | znamy sygnatury Zoom, Meet (Chrome), Teams i nagrywania QuickTime; wiemy, czy te trzy respektują `sharingType = .none`; `shortcuts run` przełącza Skupienie i umiemy odczytać bieżące; wiemy, czy DynamicNotchKit pasuje |
| M1  | Szkielet                | `project.yml`, apka w pasku menu, puste Ustawienia, onboarding z uprawnieniami, stały podpis, `build.sh`, `check.sh` | apka się instaluje, a uprawnienia przeżywają ponowny build                                                                                                                                                               |
| M2  | Wykrywanie + wyciszanie | Detection, Quiet, tryb ręczny, dziennik przywracania                                                                 | pierwsza używalna wersja: start udostępniania w Zoomie lub Meet wycisza powiadomienia, koniec odcisza, crash nie zostawia włączonego Skupienia                                                                           |
| M3  | Chowanie                | Curtain, zasłona pulpitu, przycisk „Hide private apps”                                                               | chowa i przywraca bez strat, nie chowa apki, przez którą trwa rozmowa                                                                                                                                                    |
| M4  | Ostrzeżenia             | Watch                                                                                                                | wejście na `.env` w trakcie udostępniania daje dźwięk i kropkę                                                                                                                                                           |
| M5  | Notch                   | Surfaces/Notch, wybór miejsca w ustawieniach                                                                         | notch i pasek menu przełączają się bez restartu                                                                                                                                                                          |
| M6  | Wydanie                 | ikona, README z GIF-em, DMG, release na GitHubie, test na macOS 27                                                   | da się zainstalować z DMG na czystym koncie                                                                                                                                                                              |

Po upublicznieniu repo: Sparkle, CI, ewentualnie tap Homebrew.

Wersja 2: OCR, profile, reakcja już na okno wyboru udostępniania, pigułka, sprawdzanie, co dokładnie jest udostępniane (jedno okno czy cały ekran).

## 12. Ryzyka

- Wykrywanie to zgadywanie: apki zmieniają nazwy okien. Mitygacja: sygnatury w JSON, fixtury w testach, tryb ręczny zawsze pod ręką.
- Fałszywy koniec udostępniania (schowany pasek, cofnięte uprawnienie): Ghost przywróciłby wszystko w trakcie rozmowy. Mitygacja: stan „hold” i drugi sygnał z M0.
- Ghost widoczny dla widzów: na 26.6.2 `sharingType = .none` działa dla ScreenCaptureKit, ale Zoom, Meet i Teams nie są jeszcze sprawdzone. Mitygacja: do czasu M0 bez nazw i tytułów w oknach Ghosta.
- Uprawnienia odstraszają: onboarding tłumaczy każde jednym zdaniem. Bez Screen Recording działa tylko tryb ręczny i wykrywanie po procesach (np. Zoom), a chowanie całych apek działa bez żadnych uprawnień.
- Crash w trakcie: zostawiłby włączone Skupienie i schowane okna. Mitygacja: dziennik przywracania.
- Bez notaryzacji: tarcie przy pierwszej instalacji. Mitygacja: jasna instrukcja w README, z GIF-em.
- Skróty do Skupienia: zależą od apki Skróty i akcji „Set Focus” (akcja istnieje na 26.6.2), odczyt bieżącego Skupienia sprawdzamy w M0.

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

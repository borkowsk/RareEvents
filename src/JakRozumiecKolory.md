Przygotuję teraz zwięzłą ściągę w formacie Markdown wyjaśniającą znaczenie kolorów oraz kanału przezroczystości (alfa) we wszystkich przeportowanych modelach.
Dialog z GEMINI: https://gemini.google.com/app/8912826688fb0b11?hl=pl

# Ściąga: jak rozumieć kolory w modelach

Każdy model wykorzystuje kolory (oraz kanał przezroczystości **Alfa**) w nieco inny sposób — czasem czysto wizualny, a czasem jako bezpośredni zapis parametrów lub „genotypu” organizmu.

---

## 1. Modele ze słupkami (`ModelPierwszy` – `ModelCzwarty`)

### `ModelPierwszy` — „Kto pierwszy ten lepszy”
* **Zielony pas tła** — symboliczne podłoże/środowisko, wszystkie pozycje są tak samo dobre.
* **Słupki zielone (z lekką domieszką czerwieni)** — standardowi konkurenci rosnący w identycznym tempie (`* 1.03` na krok).
* **Żółto-pomarańczowy słupek (`#FFCC00`)** — wyróżniony pierwszy osobnik (pojawia się w 80% uruchomień, gdy startuje solo).

### `ModelDrugi` — „Kto ma lepsze miejsce ten lepszy”
* **Elipsy na podłożu i kolor słupków** — wizualizują jakość miejsca (`eR`, czyli tempo wzrostu).
  * *Uwaga historyczna:* w oryginalnym kodzie kanał zielony jest przycinany do maksimum (`255`), więc w praktyce większość miejsc i słupków ma odcień intensywnej zieleni (bez płynnego przejścia do czerwieni).
* **Jaskrawożółty słupek (`#FFFF00`)** — zwycięzca, który jako pierwszy osiągnął limit wysokości (kończy symulację).

### `ModelTrzeci` — „Lepiej mieć najlepsze miejsce (Abcd)”
* **Kolorowa mapa tła (dolna połowa)** — wieloczynnikowe środowisko wygenerowane matematycznie (`R`, `G`, `B`).
* **Kolor słupka** — średni kolor pikseli tła dokładnie pod tym słupkiem.
* **Znaczenie w symulacji** — tempo wzrostu słupka zależy od iloczynu wszystkich trzech składowych (`R × G × B`). Im jaśniejsze miejsce (wysokie `R`, `G` i `B` naraz), tym szybszy wzrost.
* **Żółty słupek (`#FFFF00`)** — pierwszy słupek, który osiągnął `limit`.

### `ModelCzwarty` — „W zmiennym środowisku”
* **Falująca mapa tła** — środowisko zmienia się w czasie (co klatkę odświeżana jest część linii).
* **Kolor słupka** — aktualizowany na bieżąco na podstawie aktualnego koloru tła pod nim.
* **Znaczenie** — wysokie `R`, `G` i `B` jednocześnie oznaczają korzystne warunki (wzrost). Gdy tło pod słupkiem ciemnieje, stałe koszty metaboliczne (`-0.005`) przeważają i słupek maleje aż do „śmierci” (poniżej `0.5`).

---

## 2. Modele ewolucyjne (`ModelEvol1`, `ModelEvol2`)

W tych modelach kolor **nie jest tylko dekoracją** — to zakodowane w 32 bitach (`ARGB`) cechy i stan energetyczny osobnika.

### `ModelEvol1` — „Im kolor bliższy białego tym lepszy”
* **Czarny (przezroczysty)** — puste pole.
* **Kolor piksela (`R`, `G`, `B`)** — „genom” składający się z 24 bitów.
* **Przystosowanie (siła w walce)** — liczba jedynek (`1`) w zapisie binarnym składowych `R`, `G` i `B`.
  * Im więcej jedynek w genach, tym kolor jest **jaśniejszy (bliższy bieli `#FFFFFF`)** i tym osobnik ma większą przewagę w walce.
  * Symulacja kończy się, gdy białe osobniki (`#FFFFFF`) przekroczą 75% próbek w kroku.

### `ModelEvol2` — ekosystem autotrofów i heterotrofów

#### Warstwa 1: Środowisko (tło)
* **Żółty gradient z góry na dół** — natężenie światła (zapisane w kanale `Alfa`).
  * **Góra (ciemniejsza/przezroczysta)** — mniej światła.
  * **Dół (intensywnie żółty)** — więcej światła dla fotosyntezy.

#### Warstwa 2 i 3: Osobniki (`ARGB`)
Każdy piksel (autotrof lub heterotrof) ma swoje „geny” oraz energię zapisane w kanałach koloru:

| Kanał | Znaczenie u **Autotrofa** (dolna/większa skala) | Znaczenie u **Heterotrofa** (skala 1:1) |
| :--- | :--- | :--- |
| **`A` (Alfa / przezroczystość)** | **Energia** (0 = martwy, 255 = maksimum). Im bardziej wyrazisty/nieprzezroczysty piksel, tym osobnik ma więcej energii. | **Energia** (0 = martwy, 255 = maksimum). |
| **`R` (Czerwony)** | Uposażenie startowe potomka (młodsze 6 bitów) oraz koszt jego budowy. | **Maska ataku** — im więcej wspólnych bitów (`1`) z maską obrony ofiary (`B`), tym skuteczniejsze zjadanie. |
| **`G` (Zielony)** | **Chlorofil** — im lepiej dopasowany do aktualnego natężenia światła (`lht`), tym wydajniejsza fotosynteza (wpływa też na koszt potomka). | **Próg/ostrożność przy rozmnażaniu** — im wyższe `G`, tym więcej energii musi zdobyć w danym kroku, by zostać w miejscu i spróbować się rozmnożyć zamiast szukać innego pola. |
| **`B` (Niebieski)** | **Maska obrony** przed heterotrofami (im mniej jedynek w `B`, tym trudniej go ugryźć, ale skrajna obrona `B = 0` blokuje rozmnażanie karą `512`). | **Maska obrony** przed innymi heterotrofami (drapieżnictwo). |

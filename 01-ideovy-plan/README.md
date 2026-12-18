# 01 – Ideový plán projektu

## 1. Název projektu
**Vector Space Shooter**

---

## 2. O čem hra je
Vector Space Shooter je jednoduchá 2D vesmírná střílečka. Ovládáš raketu, sestřeluješ asteroidy, sbíráš XP a při každém novém levelu si vybereš vylepšení. Hra se časem zrychluje a cílem je přežít co nejdéle a nahrát co nejvyšší skóre.

---

## 3. Jak se to hraje
- **Ovládání:**
  - `WASD` / `Šipky` – pohyb rakety po obrazovce
  - `Mezerník` – střelba
  - `1` / `2` / `3` – výběr vylepšení při Level Upu
  - `R` – restart po prohře
  - `U` – testovací cheat (přidá XP)
- **Typy asteroidů:**
  - **Oranžový:** klasický, padá rovně dolů
  - **Fialový:** větší a má víc životů
  - **Červený:** menší, rychlejší a letí přímo na hráče
- **Vylepšení (Level Up):**
  - Rychlejší střelba (max. level 5)
  - Více střel najednou – 1, 2 nebo 3 lasery (max. level 3)
  - Oprava lodě (+1 život)
- **Konec hry:** Hráč má 3 životy. Když o všechny přijde, ukáže se Game Over s dosaženým levelem a skóre.

---

## 4. Vzhled a zvuky
- **Grafika:** Minimalistický tmavý vesmír s barevně odlišenými asteroidy, zelenými střelami a jednoduchým textovým UI (skóre, životy, level a XP bar). Při zásahu nebo výbuchu objekty krátce probliknou nebo se rozletí.
- **Zvuky a hudba:** Zatím bez zvuku, v další fázi se přidají jednoduché efekty pro střelbu, výbuchy a hudba do pozadí.

---

## 5. Použité technologie
- **Engine:** Godot 4
- **Jazyk:** GDScript
- **Verzování:** Git a GitHub

---

## 6. Hypotézy
1. Hráč hned pochopí ovládání i to, co který asteroid dělá, bez potřeby dlouhého návodu.
2. Zrychlování hry a výběr upgradů bude hráče nutit dávat si další pokusy, aby překonal svoje skóre.

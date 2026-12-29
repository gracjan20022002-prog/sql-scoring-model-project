<div align="center">

**Polski** · [English](README.en.md)

# Hurtownia danych spółek z GPW

**Wyniki finansowe i ceny akcji dziesięciu spółek z warszawskiej giełdy w jednej hurtowni danych<br>
na SQL Serverze, z dwoma raportami w Power BI.**

![SQL Server](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927)
![Power BI](https://img.shields.io/badge/Power_BI-2_raporty-F2C811)

[Droga danych](#droga-danych) · [Model danych](#model-danych) · [Raporty](#raporty-w-power-bi) · [Uruchomienie](#uruchomienie)

</div>

![Raport o wynikach finansowych: przychody, zysk netto, EBITDA i marże kwartał po kwartale](https://github.com/user-attachments/assets/cd342c17-7f0c-4c2e-b639-4c47f1e013a1)

## O projekcie

Projekt zestawia kwartalne wyniki finansowe spółek z cenami ich akcji z tych samych kwartałów. Dzięki temu
widać, czy kurs idzie za wynikami, czy się od nich odrywa. Dane przechodzą przez warstwy bronze, silver i gold,
a na końcu czytają je raporty w Power BI.

Spółki: Asseco Poland, Benefit Systems, Cyber_Folks, Digital Network, Kruk, LPP, Synektik, Text, Vercom i XTB.

| Obszar | Zakres |
|---|---|
| Wyniki finansowe | przychody, zysk netto, EBITDA i EBIT; 15 kwartałów, od I kwartału 2022 do III kwartału 2025 |
| Ceny akcji | otwarcie, maksimum, minimum i zamknięcie z tych samych 15 kwartałów |
| Hurtownia | 6 tabel, 5 widoków i 2 procedury ładujące |
| Raporty | 2 w Power BI, z wyborem spółki i okresu |

### Źródła danych

| Plik | Źródło |
|---|---|
| `docs/sm_financials.csv` | kwartalne wyniki spółek z serwisu [BiznesRadar](https://www.biznesradar.pl) |
| `docs/sm_metrics.csv` | kwartalne notowania z serwisu [Stooq](https://stooq.pl), pobrane w grudniu 2025 |

Dane służą wyłącznie do nauki i pokazania projektu. Licencja MIT obejmuje kod, a nie dane w plikach CSV.

## Droga danych

1. **Bronze.** Procedura `bronze.load_bronze` czyści tabele i wczytuje do nich pliki CSV poleceniem `BULK INSERT`.
   Dane zostają takie, jakie przyszły.
2. **Silver.** Procedura `silver.load_silver` usuwa zbędne spacje i powtórzone spółki, ujednolica nazwy branż
   (`Tech` → `Technology`) i zamienia zapis kwartału na datę jego końca (`I Q 2022` → `2022-03-31`). Usuwa też
   ceny z kwartałów, dla których nie ma jeszcze wyników finansowych. Tak odpada IV kwartał 2025.
3. **Gold.** Trzy widoki układają dane w model do raportów: jeden opisuje spółki, dwa przechowują liczby.
4. **Raporty.** Dwa kolejne widoki liczą wskaźniki funkcjami okna. Power BI czyta te widoki i dokłada kilka własnych miar.

Obie procedury mierzą czas ładowania każdej tabeli i wypisują komunikat, gdy coś się nie uda.

## Model danych

| Widok | Rodzaj | Co zawiera |
|---|---|---|
| `gold.dim_company` | wymiar | spółka, ticker, sektor i branża |
| `gold.fact_results` | fakty | wyniki finansowe, wiersz na spółkę i kwartał |
| `gold.fact_stockprice` | fakty | ceny akcji, wiersz na spółkę i kwartał |

Oba widoki z faktami łączą się z tym samym wymiarem, więc wyniki i ceny da się porównać dla jednej spółki
i jednego kwartału. Opis kolumn jest w [słowniku danych](docs/data_dictionary.md).

## Raporty w Power BI

### Wyniki finansowe

Przychody ze średnią z czterech kwartałów, zysk netto i EBITDA razem z marżami oraz zmiany kwartał do
kwartału. Raport jest na górze tej strony i w pliku [PDF](docs/Scoring%20Model%20Dashboard.pdf).

### Ceny i ryzyko

Zmienność ceny w kwartale, spadek od maksimum do minimum, stosunek ceny do przychodów oraz zmiana kursu
rok do roku na tle zmiany przychodów. Raport jest też w pliku [PDF](docs/SM%20Stock%20Price%20Dashboard.pdf).

![Raport o cenach akcji: zmienność, spadek, cena do przychodów i zmiana rok do roku](https://github.com/user-attachments/assets/3ff3176c-a047-40af-bea0-d80335861e27)

### Sygnał rozjazdu

Widok z cenami oznacza kwartały, w których kurs i przychody poszły w przeciwne strony względem poprzedniego roku:

| Przychody rok do roku | Cena rok do roku | Oznaczenie |
|---|---|---|
| wzrosły | spadła | `Undervalued Signal` |
| spadły | wzrosła | `Overvalued Signal` |
| pozostałe przypadki | | `Level` |

To prosta reguła, która wskazuje, gdzie warto zajrzeć głębiej. Nie jest wyceną ani poradą inwestycyjną.

## Struktura repozytorium

```
├── scripts/
│   ├── schemas_load.sql       baza i trzy schematy
│   ├── bronze/                tabele i procedura ładująca pliki CSV
│   ├── silver/                tabele i procedura czyszcząca dane
│   └── gold/                  widoki: wymiar i dwa widoki z faktami
├── datasets/                  widoki do raportów i opis obu raportów
├── tests/                     kontrola jakości danych i zapytania analityczne
└── docs/                      pliki CSV, raporty Power BI, diagramy, słownik danych
```

## Uruchomienie

Potrzebne są SQL Server i SQL Server Management Studio. Raporty otwiera Power BI Desktop.

1. `scripts/schemas_load.sql` zakłada bazę `ScoringModel`. **Jeśli taka baza już istnieje, skrypt ją usuwa.**
2. `scripts/bronze/sm_bronze.SQL` i `scripts/silver/sm_silver.sql` zakładają tabele.
3. `scripts/bronze/sp_bronze.sql` szuka plików CSV w `C:\sql-scoring-model-project\docs`. Gdy repozytorium leży gdzie
   indziej, trzeba w nim zmienić dwie ścieżki.
4. `sp_bronze.sql` i `sp_silver.sql` tworzą procedury. Potem uruchamia się je po kolei:
   `EXEC bronze.load_bronze;` i `EXEC silver.load_silver;`.
5. `scripts/gold/sm_gold.sql` i dwa pliki SQL z folderu `datasets/` tworzą widoki.

## Ograniczenia

- Dane kończą się na III kwartale 2025 i nie odświeżają się same.
- Notowania ze Stooq są skorygowane, więc starsze ceny są niższe od kursów z dnia sesji.
- Wyniki pokazują stan z przełomu 2025 i 2026 roku. Spółki poprawiają czasem dane za wcześniejsze kwartały.
- Stosunek ceny do przychodów nie uwzględnia liczby akcji. Pokazuje kierunek zmian w jednej spółce, ale nie służy
  do porównywania spółek między sobą.
- Spadek w kwartale to różnica między maksimum a minimum, bez sprawdzania, które było pierwsze.
- Ścieżki do plików CSV są wpisane w procedurze na stałe.

## Współpraca z AI

| Autor | Asystent AI |
|---|---|
| zebranie danych, model danych, procedury i widoki w T-SQL | opisy i komentarze w plikach |
| raporty i miary w Power BI | przegląd gotowego projektu, wskazanie błędów i propozycje poprawek |
| wprowadzenie poprawek i sprawdzenie ich na bazie | dokumentacja |

USE ProjektPBD_dev;
GO

-- vw_KosztyProduktow
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Koszt materiałów, koszt całkowity i marża każdego produktu oraz informacja, czy cena jest wyższa od kosztu.
CREATE OR ALTER VIEW dbo.vw_KosztyProduktow
AS
SELECT
    p.ProduktID,
    p.Nazwa AS NazwaProduktu,
    k.NazwaKategorii,
    p.CzasProdukcjiGodz,
    p.KosztRobocizny,
    ISNULL(SUM(sp.IloscPotrzebna * kom.KosztJednostkowy), 0) AS KosztMaterialow,
    p.KosztRobocizny + ISNULL(SUM(sp.IloscPotrzebna * kom.KosztJednostkowy), 0) AS KosztCalkowity,
    p.CenaSprzedazy,
    p.CenaSprzedazy - (p.KosztRobocizny + ISNULL(SUM(sp.IloscPotrzebna * kom.KosztJednostkowy), 0)) AS Marza,
    CASE
        WHEN p.CenaSprzedazy > (p.KosztRobocizny + ISNULL(SUM(sp.IloscPotrzebna * kom.KosztJednostkowy), 0))
            THEN 1 ELSE 0
    END AS CzyCenaWyzszaOdKosztu
FROM dbo.Produkty p
    JOIN dbo.KategorieProduktow k ON k.KategoriaID = p.KategoriaID
    LEFT JOIN dbo.SkladProduktu sp ON sp.ProduktID = p.ProduktID
    LEFT JOIN dbo.Komponenty kom ON kom.KomponentID = sp.KomponentID
GROUP BY
    p.ProduktID,
    p.Nazwa,
    k.NazwaKategorii,
    p.CzasProdukcjiGodz,
    p.KosztRobocizny,
    p.CenaSprzedazy;
GO

-- vw_StanMagazynu
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Bieżący stan magazynu, produkcja zaplanowana na magazyn i pod zamówienia oraz bilans względem stanu docelowego.
CREATE OR ALTER VIEW dbo.vw_StanMagazynu
AS
WITH PlanAgregacja AS (
    SELECT
        ProduktID,
        SUM(IloscZaplanowana) AS LacznieZaplanowano,
        SUM(IloscWyprodukowana) AS LacznieWyprodukowano,
        SUM(CASE WHEN CzyZrealizowane = 0 AND ZamowienieID IS NULL
                 THEN IloscZaplanowana - IloscWyprodukowana ELSE 0 END) AS PozostaloNaMagazyn,
        SUM(CASE WHEN CzyZrealizowane = 0 AND ZamowienieID IS NOT NULL
                 THEN IloscZaplanowana - IloscWyprodukowana ELSE 0 END) AS PozostaloPodZamowienia
    FROM dbo.PlanProdukcji
    GROUP BY ProduktID)
SELECT
    p.ProduktID,
    p.Nazwa AS NazwaProduktu,
    k.NazwaKategorii,
    p.StanMagazynowy,
    p.DocelowaIlosc,
    ISNULL(pl.LacznieZaplanowano, 0) AS LacznieZaplanowano,
    ISNULL(pl.LacznieWyprodukowano, 0) AS LacznieWyprodukowano,
    ISNULL(pl.PozostaloNaMagazyn, 0) AS PozostaloNaMagazyn,
    ISNULL(pl.PozostaloPodZamowienia, 0) AS PozostaloPodZamowienia,
    p.StanMagazynowy + ISNULL(pl.PozostaloNaMagazyn, 0) - p.DocelowaIlosc AS BilansWzgledemDocelowego
FROM dbo.Produkty p
    JOIN dbo.KategorieProduktow k ON k.KategoriaID = p.KategoriaID
    LEFT JOIN PlanAgregacja pl ON pl.ProduktID = p.ProduktID;
GO

-- vw_PodsumowanieZamowien
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Wartość każdego zamówienia przed i po rabacie, wpłaty, zwroty i kwota pozostała do zapłaty.
CREATE OR ALTER VIEW dbo.vw_PodsumowanieZamowien
AS
WITH SumaPozycji AS (
    SELECT ZamowienieID,
           SUM(Ilosc * CenaJednostkowa) AS WartoscBrutto
    FROM dbo.PozycjeZamowienia
    GROUP BY ZamowienieID),
SumaWplat AS (
    SELECT ZamowienieID,
           SUM(CASE WHEN StatusPlatnosci = N'Zaksiegowana' THEN Kwota ELSE 0 END) AS KwotaZaksiegowana,
           SUM(CASE WHEN StatusPlatnosci = N'Zwrocona' THEN Kwota ELSE 0 END) AS KwotaZwrocona
    FROM dbo.Platnosci
    GROUP BY ZamowienieID)
SELECT z.ZamowienieID,
       z.DataZamowienia,
       z.WymaganaDataRealizacji,
       z.SzacowanaDataRealizacji,
       z.Region,
       s.NazwaStatusu AS StatusZamowienia,
       kl.KlientID,
       CASE
           WHEN kl.TypKlienta = 1 THEN ISNULL(kl.NazwaFirmy, kl.Imie + N' ' + kl.Nazwisko)
           ELSE kl.Imie + N' ' + kl.Nazwisko
       END AS NazwaKlienta,
       ISNULL(spz.WartoscBrutto, 0) AS WartoscPrzedRabatem,
       z.RabatProcent,
       CAST(ISNULL(spz.WartoscBrutto, 0) * (1.0 - z.RabatProcent / 100.0) AS DECIMAL(12, 2)) AS WartoscPoRabacie,
       ISNULL(sw.KwotaZaksiegowana, 0) AS KwotaZaksiegowana,
       ISNULL(sw.KwotaZwrocona, 0) AS KwotaZwrocona,
       CAST(ISNULL(spz.WartoscBrutto, 0) * (1.0 - z.RabatProcent / 100.0) AS DECIMAL(12, 2))
           - ISNULL(sw.KwotaZaksiegowana, 0) AS PozostaloDoZaplaty
FROM dbo.Zamowienia z
    JOIN dbo.Klienci kl ON kl.KlientID = z.KlientID
    JOIN dbo.StatusyZam s ON s.StatusID = z.StatusID
    LEFT JOIN SumaPozycji spz ON spz.ZamowienieID = z.ZamowienieID
    LEFT JOIN SumaWplat sw ON sw.ZamowienieID = z.ZamowienieID;
GO

-- vw_SprzedazKategoriiOkresy
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Sprzedaż kategorii produktów (ilość i przychód po rabacie) w dniach, tygodniach i miesiącach, bez anulowanych zamówień.
CREATE OR ALTER VIEW dbo.vw_SprzedazKategoriiOkresy
AS
SELECT k.KategoriaID,
       k.NazwaKategorii,
       YEAR(z.DataZamowienia) AS Rok,
       MONTH(z.DataZamowienia) AS Miesiac,
       DAY(z.DataZamowienia) AS Dzien,
       DATEPART(ISO_WEEK, z.DataZamowienia) AS NrTygodniaISO,
       SUM(pz.Ilosc) AS IloscZamowiona,
       SUM(pz.Ilosc * pz.CenaJednostkowa * (1.0 - z.RabatProcent / 100.0)) AS LacznyPrzychod
FROM dbo.KategorieProduktow k
    JOIN dbo.Produkty p ON p.KategoriaID = k.KategoriaID
    JOIN dbo.PozycjeZamowienia pz ON pz.ProduktID = p.ProduktID
    JOIN dbo.Zamowienia z ON z.ZamowienieID = pz.ZamowienieID
WHERE z.StatusID <> 6
GROUP BY
    k.KategoriaID,
    k.NazwaKategorii,
    YEAR(z.DataZamowienia),
    MONTH(z.DataZamowienia),
    DAY(z.DataZamowienia),
    DATEPART(ISO_WEEK, z.DataZamowienia);
GO

-- vw_PlanProdukcjiHarmonogram
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Pozycje planu produkcji z dostępnymi godzinami dnia i liczbą roboczogodzin zajętych przez każdą pozycję.
CREATE OR ALTER VIEW dbo.vw_PlanProdukcjiHarmonogram
AS
SELECT pp.PlanID,
       pp.DataProdukcji,
       mp.Godziny AS DostepneGodzinyDnia,
       p.ProduktID,
       p.Nazwa AS NazwaProduktu,
       pp.ZamowienieID,
       pp.IloscZaplanowana,
       pp.IloscWyprodukowana,
       pp.CzyZrealizowane,
       p.CzasProdukcjiGodz,
       CAST(pp.IloscZaplanowana * p.CzasProdukcjiGodz AS DECIMAL(10, 2)) AS ZaplanowaneGodziny,
       mp.Uwagi AS UwagiDoDnia
FROM dbo.PlanProdukcji pp
    JOIN dbo.Produkty p ON p.ProduktID = pp.ProduktID
    LEFT JOIN dbo.MocePrzerobowe mp ON mp.Data = pp.DataProdukcji;
GO

-- vw_OfertaDlaKlienta
-- Autor: Alan Bieszczad, Sprawdzający: Szymon Piechnik, Sebastian Rogóż
-- Oferta widoczna dla klienta: produkty, ceny i dostępność w magazynie.
CREATE OR ALTER VIEW dbo.vw_OfertaDlaKlienta
AS
SELECT p.ProduktID,
       p.Nazwa AS NazwaProduktu,
       k.NazwaKategorii,
       p.CenaSprzedazy,
       p.StanMagazynowy,
       CASE WHEN p.StanMagazynowy > 0 THEN 1 ELSE 0 END AS CzyDostepny
FROM dbo.Produkty p
    JOIN dbo.KategorieProduktow k ON k.KategoriaID = p.KategoriaID;
GO
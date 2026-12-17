--vw_KosztyProduktow
--Autor: AB Sprawdzajacy: 

USE ProjektPBD_dev;
GO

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

CREATE OR ALTER VIEW dbo.vw_StanMagazynu
AS
SELECT p.Nazwa
-- Dane testowe: szkielet wygenerowany za pomocą Google Gemini Plus, poprawiony ręcznie z pomocą Claude.
-- Skrypt uruchamiać po procedurach (korzysta z dbo.ZaplanujProdukcje), a przed triggerami.

USE ProjektPBD_dev;
GO

SET NOCOUNT ON;
SET DATEFIRST 7;

BEGIN TRY
    BEGIN TRAN;

    -- 1. KategorieProduktow (8)
    ;WITH src AS (
        SELECT * FROM (VALUES
            (1, N'Krzesła'),
            (2, N'Biurka komputerowe'),
            (3, N'Biurka gamingowe'),
            (4, N'Stoły'),
            (5, N'Fotele biurowe'),
            (6, N'Fotele gamingowe'),
            (7, N'Stojaki na projektory'),
            (8, N'Tablice interaktywne')
        ) v(Kolejnosc, NazwaKategorii)
    )
    INSERT INTO KategorieProduktow (NazwaKategorii)
    SELECT s.NazwaKategorii
    FROM src s
    WHERE NOT EXISTS (SELECT 1 FROM KategorieProduktow t WHERE t.NazwaKategorii = s.NazwaKategorii)
    ORDER BY s.Kolejnosc;

    -- 2. StatusyZam (6, stałe identyfikatory używane w procedurach, widokach i triggerach)
    SET IDENTITY_INSERT StatusyZam ON;
    INSERT INTO StatusyZam (StatusID, NazwaStatusu)
    SELECT v.StatusID, v.NazwaStatusu
    FROM (VALUES
        (1, N'Złożone'),
        (2, N'Opłacone'),
        (3, N'W realizacji'),
        (4, N'Wysłane'),
        (5, N'Doręczone'),
        (6, N'Anulowane')
    ) v(StatusID, NazwaStatusu)
    WHERE NOT EXISTS (SELECT 1 FROM StatusyZam s WHERE s.StatusID = v.StatusID);
    SET IDENTITY_INSERT StatusyZam OFF;

    -- 3. Komponenty (30)
    DECLARE @i INT = 1;
    WHILE @i <= 30
    BEGIN
        DECLARE @nazwaKomp NVARCHAR(120) = N'Komponent #' + RIGHT(N'00' + CAST(@i AS NVARCHAR(3)), 3) + N' — ' +
            CASE @i % 3
                WHEN 0 THEN N'Profil stalowy'
                WHEN 1 THEN N'Panel / Tworzywo'
                ELSE N'Złączka / Osprzęt'
            END;
        DECLARE @typMat NVARCHAR(30) = CASE @i % 3
            WHEN 0 THEN N'Metal'
            WHEN 1 THEN N'Tworzywo'
            ELSE N'Element łączący'
        END;
        DECLARE @kosztKomp DECIMAL(10, 2) = CAST(5.00 + (@i * 4.75) + ((@i % 5) * 3.20) AS DECIMAL(10, 2));

        IF NOT EXISTS (SELECT 1 FROM Komponenty WHERE Nazwa = @nazwaKomp)
            INSERT INTO Komponenty (Nazwa, TypMaterialu, KosztJednostkowy)
            VALUES (@nazwaKomp, @typMat, @kosztKomp);

        SET @i += 1;
    END;

    -- 4. MocePrzerobowe (od 2026-09-01 do 2027-12-31)
    DECLARE @d DATE = '2026-09-01';
    DECLARE @dniDodane INT = 0;
    WHILE @d <= '2027-12-31'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM MocePrzerobowe WHERE Data = @d)
        BEGIN
            DECLARE @godz INT = CASE
                WHEN DATEPART(WEEKDAY, @d) IN (1, 7) THEN 0
                WHEN @dniDodane % 15 = 0 THEN 24
                WHEN @dniDodane % 7 = 0 THEN 48
                ELSE 40
            END;
            DECLARE @uwagi NVARCHAR(100) = CASE
                WHEN DATEPART(WEEKDAY, @d) IN (1, 7) THEN N'Dzień wolny — brak zmian produkcyjnych'
                WHEN @godz = 48 THEN N'Dodatkowa zmiana — zwiększony popyt'
                WHEN @godz = 24 THEN N'Skrócona zmiana / konserwacja'
                ELSE N'Standardowy dzień produkcyjny'
            END;

            INSERT INTO MocePrzerobowe (Data, Godziny, Uwagi)
            VALUES (@d, @godz, @uwagi);
        END;

        SET @d = DATEADD(DAY, 1, @d);
        SET @dniDodane += 1;
    END;

    -- 5. Produkty (25, kategorie przypisywane po kolei)
    DECLARE @nazwyProd TABLE (id INT, nazwa NVARCHAR(120));
    INSERT INTO @nazwyProd VALUES
        (1, N'Krzesło konferencyjne K1'),        (2, N'Biurko komputerowe B120'),
        (3, N'Biurko gamingowe Raptor'),         (4, N'Stół laboratoryjny S160'),
        (5, N'Fotel biurowy Ergo'),              (6, N'Fotel gamingowy Nitro'),
        (7, N'Stojak mobilny na projektor P1'),  (8, N'Tablica interaktywna 65"'),
        (9, N'Krzesło szkolne K2'),              (10, N'Biurko narożne B160'),
        (11, N'Biurko gamingowe Raptor XL'),     (12, N'Stół komputerowy dwuosobowy'),
        (13, N'Fotel biurowy Ergo Plus'),        (14, N'Fotel gamingowy Nitro Pro'),
        (15, N'Stojak na projektor z półką P2'), (16, N'Tablica interaktywna 75"'),
        (17, N'Krzesło obrotowe K3'),            (18, N'Biurko z regulacją wysokości'),
        (19, N'Biurko gamingowe LED'),           (20, N'Stół konferencyjny S240'),
        (21, N'Fotel kierowniczy Prestige'),     (22, N'Fotel gamingowy Nitro Compact'),
        (23, N'Stojak teleskopowy P3'),          (24, N'Tablica interaktywna 86"'),
        (25, N'Krzesło składane K4');

    DECLARE @cntKat INT = (SELECT COUNT(*) FROM KategorieProduktow);

    DECLARE @p INT = 1;
    WHILE @p <= 25
    BEGIN
        DECLARE @nazwaProd NVARCHAR(120) = (SELECT nazwa FROM @nazwyProd WHERE id = @p);
        DECLARE @katID INT = (
            SELECT KategoriaID FROM (
                SELECT KategoriaID, ROW_NUMBER() OVER (ORDER BY KategoriaID) AS rn
                FROM KategorieProduktow
            ) k WHERE k.rn = ((@p - 1) % @cntKat) + 1
        );
        DECLARE @cena DECIMAL(10, 2) = CAST(120.00 + (@p * 38.50) + ((@p % 4) * 25.00) AS DECIMAL(10, 2));
        DECLARE @czas DECIMAL(5, 2) = CAST(0.50 + ((@p % 8) * 0.35) AS DECIMAL(5, 2));
        DECLARE @robocizna DECIMAL(10, 2) = CAST(20.00 + (@p * 6.40) AS DECIMAL(10, 2));
        DECLARE @stan INT = 5 + ((@p * 3) % 35);
        DECLARE @docel INT = @stan + 10 + (@p % 15);

        IF NOT EXISTS (SELECT 1 FROM Produkty WHERE Nazwa = @nazwaProd)
            INSERT INTO Produkty (
                KategoriaID, Nazwa, CenaSprzedazy, CzasProdukcjiGodz,
                KosztRobocizny, StanMagazynowy, DocelowaIlosc
            )
            VALUES (@katID, @nazwaProd, @cena, @czas, @robocizna, @stan, @docel);

        SET @p += 1;
    END;

    -- 6. SkladProduktu (dla każdego produktu 5 różnych komponentów)
    ;WITH ProdList AS (
        SELECT ProduktID, ROW_NUMBER() OVER (ORDER BY ProduktID) AS p_rn
        FROM Produkty
    ),
    KompList AS (
        SELECT KomponentID, ROW_NUMBER() OVER (ORDER BY KomponentID) AS k_rn
        FROM Komponenty
    ),
    KompCount AS (
        SELECT COUNT(*) AS cnt FROM Komponenty
    ),
    Nums5 AS (
        SELECT TOP (5) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS o
        FROM sys.all_columns
    ),
    Pairs AS (
        SELECT
            pl.ProduktID,
            kl.KomponentID,
            1 + ((pl.p_rn + kl.k_rn) % 4) AS IloscPotrzebna
        FROM ProdList pl
        CROSS JOIN KompCount kc
        CROSS JOIN Nums5 n5
        JOIN KompList kl ON kl.k_rn = (((pl.p_rn * 3 + n5.o * 5 - 1) % kc.cnt) + 1)
    )
    INSERT INTO SkladProduktu (ProduktID, KomponentID, IloscPotrzebna)
    SELECT DISTINCT pa.ProduktID, pa.KomponentID, pa.IloscPotrzebna
    FROM Pairs pa
    WHERE NOT EXISTS (
        SELECT 1 FROM SkladProduktu sp
        WHERE sp.ProduktID = pa.ProduktID AND sp.KomponentID = pa.KomponentID
    );

    -- 7. Klienci (150)
    DECLARE @imiona TABLE (id INT, imie NVARCHAR(30));
    INSERT INTO @imiona VALUES
        (1, N'Jan'), (2, N'Anna'), (3, N'Marek'), (4, N'Katarzyna'), (5, N'Tomasz'),
        (6, N'Agnieszka'), (7, N'Piotr'), (8, N'Magdalena'), (9, N'Krzysztof'), (10, N'Monika');

    DECLARE @nazwiska TABLE (id INT, nazwisko NVARCHAR(30));
    INSERT INTO @nazwiska VALUES
        (1, N'Kowalski'), (2, N'Nowak'), (3, N'Wiśniewski'), (4, N'Wójcik'), (5, N'Kamiński'),
        (6, N'Lewandowski'), (7, N'Zieliński'), (8, N'Szymański'), (9, N'Woźniak'), (10, N'Dąbrowski');

    DECLARE @miasta TABLE (id INT, miasto NVARCHAR(80), region NVARCHAR(60));
    INSERT INTO @miasta VALUES
        (1, N'Warszawa', N'Mazowieckie'),
        (2, N'Kraków', N'Małopolskie'),
        (3, N'Wrocław', N'Dolnośląskie'),
        (4, N'Poznań', N'Wielkopolskie'),
        (5, N'Gdańsk', N'Pomorskie'),
        (6, N'Rzeszów', N'Podkarpackie'),
        (7, N'Katowice', N'Śląskie'),
        (8, N'Łódź', N'Łódzkie');

    DECLARE @k INT = 1;
    WHILE @k <= 150
    BEGIN
        DECLARE @typ BIT = CASE WHEN @k % 2 = 0 THEN 1 ELSE 0 END;
        DECLARE @imie NVARCHAR(30) = (SELECT imie FROM @imiona WHERE id = ((@k - 1) % 10) + 1);
        DECLARE @nazwisko NVARCHAR(30) = (SELECT nazwisko FROM @nazwiska WHERE id = (((@k * 3) - 1) % 10) + 1);
        DECLARE @miasto NVARCHAR(80) = (SELECT miasto FROM @miasta WHERE id = ((@k - 1) % 8) + 1);
        DECLARE @email NVARCHAR(120) = N'klient' + CAST(@k AS NVARCHAR(10)) + N'@test-pbd.pl';
        DECLARE @tel VARCHAR(20) = '5' + RIGHT('00000000' + CAST(@k * 7919 AS VARCHAR(10)), 8);
        DECLARE @adres NVARCHAR(150) = N'ul. Przemysłowa ' + CAST(@k AS NVARCHAR(10));

        DECLARE @nazwaFirmy NVARCHAR(150) = CASE
            WHEN @typ = 1 THEN N'Firma ' + @nazwisko + N' Sp. z o.o. #' + CAST(@k AS NVARCHAR(10))
            ELSE NULL
        END;
        DECLARE @nip VARCHAR(15) = CASE
            WHEN @typ = 1 THEN RIGHT('0000000000' + CAST(5000000000 + (@k * 137) AS VARCHAR(15)), 10)
            ELSE NULL
        END;

        IF NOT EXISTS (SELECT 1 FROM Klienci WHERE Email = @email)
            INSERT INTO Klienci (
                TypKlienta, NazwaFirmy, Imie, Nazwisko, NIP, Email, Telefon, Adres, Miasto
            )
            VALUES (
                @typ, @nazwaFirmy, @imie, @nazwisko, @nip, @email, @tel, @adres, @miasto
            );

        SET @k += 1;
    END;

    -- 8. Zamowienia (300; starsze doręczone, nowsze w toku, co dziesiąte anulowane)
    DECLARE @cntKlienci INT = (SELECT COUNT(*) FROM Klienci);

    DECLARE @z INT = 1;
    WHILE @z <= 300
    BEGIN
        DECLARE @klientID INT = (
            SELECT KlientID FROM (
                SELECT KlientID, ROW_NUMBER() OVER (ORDER BY KlientID) AS rn
                FROM Klienci
            ) c WHERE c.rn = (((@z * 7) - 1) % @cntKlienci) + 1
        );

        DECLARE @dataZam DATETIME2 = DATEADD(
            MINUTE,
            (@z * 437) % 1000,
            DATEADD(DAY, (@z * 113) % 105, CAST('2026-09-02T08:00:00' AS DATETIME2))
        );

        DECLARE @wymagana DATE = CASE
            WHEN @z % 4 = 0 THEN NULL
            ELSE DATEADD(DAY, 3 + (@z % 12), CAST(@dataZam AS DATE))
        END;

        DECLARE @szacowana DATE = CASE
            WHEN @wymagana IS NOT NULL THEN DATEADD(DAY, -1 + (@z % 3), @wymagana)
            ELSE DATEADD(DAY, 2 + (@z % 7), CAST(@dataZam AS DATE))
        END;
        IF @szacowana < CAST(@dataZam AS DATE)
            SET @szacowana = DATEADD(DAY, 2, CAST(@dataZam AS DATE));

        DECLARE @statusID INT = CASE
            WHEN @z % 10 = 0 THEN 6
            WHEN @dataZam < DATEADD(DAY, -21, SYSDATETIME()) THEN 5
            ELSE 1 + (@z % 4)
        END;

        DECLARE @rabat DECIMAL(5, 2) = CASE (@z % 6)
            WHEN 0 THEN 15.00
            WHEN 1 THEN 0.00
            WHEN 2 THEN 5.00
            WHEN 3 THEN 10.00
            WHEN 4 THEN 0.00
            ELSE 2.50
        END;

        DECLARE @region NVARCHAR(60) = (
            SELECT m.region
            FROM Klienci k
            JOIN @miasta m ON m.miasto = k.Miasto
            WHERE k.KlientID = @klientID
        );

        INSERT INTO Zamowienia (
            KlientID, DataZamowienia, WymaganaDataRealizacji,
            SzacowanaDataRealizacji, StatusID, RabatProcent, Region
        )
        VALUES (
            @klientID, @dataZam, @wymagana,
            @szacowana, @statusID, @rabat, @region
        );

        SET @z += 1;
    END;

    -- 9. PozycjeZamowienia (1 do 4 pozycji na każde zamówienie)
    ;WITH ZamList AS (
        SELECT ZamowienieID, ROW_NUMBER() OVER (ORDER BY ZamowienieID) AS z_rn
        FROM Zamowienia
    ),
    ProdList2 AS (
        SELECT ProduktID, CenaSprzedazy, ROW_NUMBER() OVER (ORDER BY ProduktID) AS p_rn
        FROM Produkty
    ),
    ProdCnt AS (
        SELECT COUNT(*) AS cnt FROM Produkty
    ),
    Nums4 AS (
        SELECT TOP (4) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
        FROM sys.all_columns
    ),
    ItemsToInsert AS (
        SELECT
            zl.ZamowienieID,
            pl.ProduktID,
            1 + ((zl.z_rn + n4.n) % 6) AS Ilosc,
            pl.CenaSprzedazy AS CenaJednostkowa
        FROM ZamList zl
        CROSS JOIN ProdCnt pc
        CROSS JOIN Nums4 n4
        JOIN ProdList2 pl
            ON pl.p_rn = (((zl.z_rn * 5 + n4.n * 4 - 1) % pc.cnt) + 1)
        WHERE n4.n < (1 + (zl.z_rn % 4))
    )
    INSERT INTO PozycjeZamowienia (ZamowienieID, ProduktID, Ilosc, CenaJednostkowa)
    SELECT DISTINCT ZamowienieID, ProduktID, Ilosc, CenaJednostkowa
    FROM ItemsToInsert iti
    WHERE NOT EXISTS (
        SELECT 1 FROM PozycjeZamowienia pz
        WHERE pz.ZamowienieID = iti.ZamowienieID AND pz.ProduktID = iti.ProduktID
    );

    -- 10. Platnosci (złożone bez płatności, pozostałe opłacone, anulowane dodatkowo ze zwrotem)
    ;WITH KwotyZam AS (
        SELECT
            z.ZamowienieID,
            z.DataZamowienia,
            z.StatusID,
            CAST(
                SUM(pz.Ilosc * pz.CenaJednostkowa) * (1.0 - (z.RabatProcent / 100.0))
                AS DECIMAL(12, 2)
            ) AS KwotaPoRabacie
        FROM Zamowienia z
        JOIN PozycjeZamowienia pz ON pz.ZamowienieID = z.ZamowienieID
        GROUP BY z.ZamowienieID, z.DataZamowienia, z.StatusID, z.RabatProcent
    ),
    Wplaty AS (
        SELECT ZamowienieID, KwotaPoRabacie, N'Zaksiegowana' AS StatusPlatnosci,
               DATEADD(MINUTE, 15 + (ZamowienieID % 120), DataZamowienia) AS DataPlatnosci
        FROM KwotyZam
        WHERE StatusID <> 1
        UNION ALL
        SELECT ZamowienieID, KwotaPoRabacie, N'Zwrocona',
               DATEADD(DAY, 1, DATEADD(MINUTE, 15 + (ZamowienieID % 120), DataZamowienia))
        FROM KwotyZam
        WHERE StatusID = 6
    )
    INSERT INTO Platnosci (ZamowienieID, Kwota, MetodaPlatnosci, StatusPlatnosci, DataPlatnosci)
    SELECT
        w.ZamowienieID,
        CASE WHEN w.KwotaPoRabacie > 0 THEN w.KwotaPoRabacie ELSE 1.00 END,
        CASE w.ZamowienieID % 3
            WHEN 0 THEN N'Przelew'
            WHEN 1 THEN N'BLIK'
            ELSE N'Karta'
        END,
        w.StatusPlatnosci,
        w.DataPlatnosci
    FROM Wplaty w
    WHERE NOT EXISTS (SELECT 1 FROM Platnosci p WHERE p.ZamowienieID = w.ZamowienieID);

    -- 11. PlanProdukcji (przez dbo.ZaplanujProdukcje, więc z poszanowaniem mocy przerobowych)
    DECLARE @planZam INT, @planProd INT, @planIlosc INT, @planOd DATE, @planKoniec DATE;

    DECLARE kursorPlan CURSOR LOCAL STATIC FOR
        SELECT CAST(NULL AS INT), ProduktID, 5 + (ProduktID % 6), CAST('2026-09-01' AS DATE)
        FROM Produkty
        UNION ALL
        SELECT pz.ZamowienieID, pz.ProduktID, pz.Ilosc, DATEADD(DAY, 1, CAST(z.DataZamowienia AS DATE))
        FROM PozycjeZamowienia pz
        JOIN Zamowienia z ON z.ZamowienieID = pz.ZamowienieID
        WHERE z.StatusID <> 6
          AND pz.ZamowienieID % 3 = 0
        ORDER BY 4, 1;

    OPEN kursorPlan;
    FETCH NEXT FROM kursorPlan INTO @planZam, @planProd, @planIlosc, @planOd;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.ZaplanujProdukcje @planProd, @planIlosc, @planZam, @planOd, @planKoniec OUTPUT;
        FETCH NEXT FROM kursorPlan INTO @planZam, @planProd, @planIlosc, @planOd;
    END;

    CLOSE kursorPlan;
    DEALLOCATE kursorPlan;

    UPDATE PlanProdukcji
    SET IloscWyprodukowana = IloscZaplanowana,
        CzyZrealizowane = 1
    WHERE DataProdukcji < CAST(SYSDATETIME() AS DATE);

    -- 12. Podniesienie CenaSprzedazy na podstawie realnego kosztu materiałów + robocizny
    --     (narzut od 25% do 55%, zależnie od ProduktID)
    ;WITH Koszty AS (
        SELECT
            p.ProduktID,
            p.KosztRobocizny + ISNULL(SUM(sp.IloscPotrzebna * k.KosztJednostkowy), 0) AS KosztCalkowity
        FROM dbo.Produkty p
        LEFT JOIN dbo.SkladProduktu sp ON sp.ProduktID = p.ProduktID
        LEFT JOIN dbo.Komponenty k ON k.KomponentID = sp.KomponentID
        GROUP BY p.ProduktID, p.KosztRobocizny
    )
    UPDATE p
    SET p.CenaSprzedazy = CAST(
        ROUND(ko.KosztCalkowity * (1.25 + ((p.ProduktID % 7) * 0.05)), 2)
        AS DECIMAL(10, 2)
    )
    FROM dbo.Produkty p
    JOIN Koszty ko ON ko.ProduktID = p.ProduktID;

    -- 13. Aktualizacja cen jednostkowych w PozycjeZamowienia
    UPDATE pz
    SET pz.CenaJednostkowa = p.CenaSprzedazy
    FROM dbo.PozycjeZamowienia pz
    JOIN dbo.Produkty p ON p.ProduktID = pz.ProduktID;

    -- 14. Przeliczenie kwot w Platnosci na nowo (z uwzględnieniem rabatu)
    ;WITH NoweKwoty AS (
        SELECT
            z.ZamowienieID,
            CAST(
                SUM(pz.Ilosc * pz.CenaJednostkowa) * (1.0 - (z.RabatProcent / 100.0))
                AS DECIMAL(12, 2)
            ) AS NowaKwota
        FROM dbo.Zamowienia z
        JOIN dbo.PozycjeZamowienia pz ON pz.ZamowienieID = z.ZamowienieID
        GROUP BY z.ZamowienieID, z.RabatProcent
    )
    UPDATE pl
    SET pl.Kwota = CASE WHEN nk.NowaKwota > 0 THEN nk.NowaKwota ELSE 1.00 END
    FROM dbo.Platnosci pl
    JOIN NoweKwoty nk ON nk.ZamowienieID = pl.ZamowienieID;

    -- 15. Historia statusów dla wygenerowanych zamówień
    INSERT INTO HistoriaStatusowZamowien (ZamowienieID, StatusID, DataZmiany, Komentarz)
    SELECT z.ZamowienieID, z.StatusID, z.DataZamowienia, N'Dane wygenerowane'
    FROM Zamowienia z
    WHERE NOT EXISTS (SELECT 1 FROM HistoriaStatusowZamowien h WHERE h.ZamowienieID = z.ZamowienieID);

    COMMIT TRAN;
    PRINT N'Wygenerowano, zaktualizowano i przeliczono dane pomyślnie.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    THROW;
END CATCH;
GO
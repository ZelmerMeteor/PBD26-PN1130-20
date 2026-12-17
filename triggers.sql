USE ProjektPBD_dev
GO

IF OBJECT_ID(N'dbo.HistoriaStatusowZamowien', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HistoriaStatusowZamowien (
        HistoriaID    INT IDENTITY(1,1) CONSTRAINT PK_HistoriaStatusowZamowien PRIMARY KEY,
        ZamowienieID  INT NOT NULL CONSTRAINT FK_HistoriaStatusow_Zamowienia REFERENCES dbo.Zamowienia (ZamowienieID) ON DELETE CASCADE,
        StatusID      INT NOT NULL CONSTRAINT FK_HistoriaStatusow_Statusy REFERENCES dbo.StatusyZam (StatusID),
        DataZmiany    DATETIME2 NOT NULL CONSTRAINT DF_HistoriaStatusow_Data DEFAULT SYSDATETIME(),
        Komentarz     NVARCHAR(200) NULL);
END;
GO

IF COL_LENGTH(N'dbo.Zamowienia', N'KwotaKaryLubZaliczki') IS NULL
BEGIN
    ALTER TABLE dbo.Zamowienia
    ADD KwotaKaryLubZaliczki DECIMAL(12, 2) NOT NULL
        CONSTRAINT DF_Zamowienia_KaraZaliczka DEFAULT 0
        CONSTRAINT CK_Zamowienia_KaraZaliczka CHECK (KwotaKaryLubZaliczki >= 0);
END;
GO

--trg_Produkty_SprawdzCeme
--Autor: AB, Sprawdzajacy:
CREATE OR ALTER TRIGGER dbo.trg_Produkty_SprawdzCene
ON dbo.Produkty
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        OUTER APPLY (
            SELECT
                ISNULL(i.KosztRobocizny, 0) + ISNULL(SUM(sp.IloscPotrzebna * kom.KosztJednostkowy), 0) AS KosztProdukcji
            FROM dbo.SkladProduktu sp
            LEFT JOIN dbo.Komponenty kom ON kom.KomponentID = sp.KomponentID
            WHERE sp.ProduktID = i.ProduktID) k
        WHERE i.CenaSprzedazy <= k.KosztProdukcji)
    BEGIN;
        THROW 50010, N'Cena sprzedazy produktu musi byc wyzsza od kosztu produkcji.', 1;
    END;
END;
GO

--trg_PozycjeZamowienia_UstawCene
--Autor: AB, Sprawdzajacy: 
CREATE OR ALTER TRIGGER dbo.trg_PozycjeZamowienia_UstawCene
ON dbo.PozycjeZamowienia
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(CenaJednostkowa) OR EXISTS (SELECT 1 FROM inserted WHERE CenaJednostkowa <=0)
    BEGIN
        UPDATE pz
        SET pz.CenaJednostkowa = p.CenaSprzedazy
        FROM dbo.PozycjeZamowienia pz
            JOIN inserted i ON i.ZamowienieId = pz.ZamowienieID AND i.ProduktID = pz.ProduktID
            JOIN dbo.Produkty p ON p.ProduktID = pz.ProduktID
        WHERE i.CenaJednostkowa <= 0;
    END;
END;
GO

--trg_SkladKomponenty_SprawdzCeneProduktu
--Autor: AB, Sprawdzajacy:
CREATE OR ALTER TRIGGER dbo.trg_SkladKomponenty_SprawdzCeneProduktu
ON dbo.SkladProduktu
AFTER INSERT, UPDATE, DELETE
AS 
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM dbo.Produkty p
        WHERE p.ProduktID IN (
            SELECT ProduktID FROM inserted
            UNION
            SELECT ProduktID FROM deleted)
        AND p.CenaSprzedazy <= (
            SELECT ISNULL(p.KosztRobocizny, 0) + ISNULL(sp.IloscPotrzebna * kom.KosztJednostkowy,0)
            FROM dbo.SkladProduktu sp
                LEFT JOIN dbo.Komponenty kom ON kom.KomponentID = sp.KomponentID
            WHERE sp.ProduktId = p.ProduktID))
    BEGIN;
        THROW 50011, N'Zmiana skladu powoduje, ze koszt produkcji produktu przekracza lub rowna sie cenie sprzedazy', 1;
    END;
END;
GO

--trg_Zamowienia_HistoriaStatusu
--Autor: AB, Sprawdzajacy:
CREATE OR ALTER TRIGGER dbo.trg_Zamowienia_HistoriaStatusu
ON dbo.Zamowienia
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    --Nowe zamowienia
    INSERT INTO dbo.HistoriaStatusowZamowien (ZamowienieID, StatusID, DataZmiany, Komentarz)
    SELECT i.ZamowienieID,
           i.StatusID,
           SYSDATETIME(),
           N'Utworzenie zamowienia'
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.ZamowienieID = i.ZamowienieID);

    --Zmiana statusu w istniejacym zamowieniu
    INSERT INTO dbo.HistoriaStatusowZamowien (ZamowienieID, StatusID, DataZmiany, Komentarz)
    SELECT i.ZamowienieID,
           i.StatusID,
           SYSDATETIME(),
           N'Zmiana statusu zamowienia'
    FROM inserted i
        JOIN deleted d ON d.ZamowienieID = i.ZamowienieID
    WHERE i.StatusID <> d.StatusID;
END;
GO

--trg_Platnosci_KontrolaKwoty
--Autor: AB, Sprwadzajacy: 
CREATE OR ALTER TRIGGER dbo.trg_Platnosci_KontrolaKwoty
ON dbo.Platnosci
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM (
            SELECT DISTINCT ZamowienieID FROM inserted) z_ids
                JOIN dbo.Zamowienia z ON z.ZamowienieID = z_ids.ZamowienieID
            OUTER APPLY (
                SELECT ISNULL(SUM(pl.Kwota), 0) AS SumaZaksiegowana
                FROM dbo.Platnosci pl
                WHERE pl.ZamowienieID = z.ZamowienieID AND pl.StatusPlatnosci=N'Zaksiegowana') wp)
    BEGIN;
        THROW 50020, N'Suma ksiegowanych platnosci przekracza wartosc zamowienia po rabacie',1;
    END;
END;
GO

--trg_PlanProdukcji_AktualizujMagazyn
--Autor: AB, Sprawdzajacy:
CREATE OR ALTER TRIGGER dbo.trg_PlanProdukcji_AktualizujMagazyn
ON dbo.PlanProdukcji
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(IloscWyprodukowana)
    BEGIN
        UPDATE p
        SET p.StanMagazynowy = p.StanMagazynowy + roznica.Przyrost
        FROM dbo.Produkty p
        JOIN (
            SELECT i.ProduktID,
                   SUM(i.IloscWyprodukowana - d.IloscWyprodukowana) AS Przyrost
            FROM inserted i
                JOIN deleted d ON d.PlanID = i.PlanID
            WHERE i.IloscWyprodukowana > d.IloscWyprodukowana
            GROUP BY i.ProduktID) roznica ON roznica.ProduktID = p.ProduktID;
    END;
END;
GO
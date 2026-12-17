USE ProjektPBD_dev;
GO

DROP TRIGGER IF EXISTS dbo.trg_PozycjeZamowienia_UstawCene;
GO

-- trg_Produkty_SprawdzCene
-- Autor: Alan Bieszczad, Sprawdzający: Sebastian Rogóż
-- Przy dodaniu produktu lub zmianie jego ceny albo kosztu robocizny pilnuje, żeby cena sprzedaży była wyższa od kosztu produkcji.
CREATE OR ALTER TRIGGER dbo.trg_Produkty_SprawdzCene
ON dbo.Produkty
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT (UPDATE(CenaSprzedazy) OR UPDATE(KosztRobocizny))
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM dbo.vw_KosztyProduktow v
        WHERE v.ProduktID IN (SELECT ProduktID FROM inserted)
          AND v.CzyCenaWyzszaOdKosztu = 0)
        THROW 50051, N'Cena sprzedaży produktu musi być wyższa od kosztu produkcji.', 1;
END;
GO

-- trg_SkladKomponenty_SprawdzCeneProduktu
-- Autor: Alan Bieszczad, Sprawdzający: Sebastian Rogóż
-- Nie pozwala zmienić składu produktu tak, żeby koszt produkcji osiągnął lub przekroczył cenę sprzedaży.
CREATE OR ALTER TRIGGER dbo.trg_SkladKomponenty_SprawdzCeneProduktu
ON dbo.SkladProduktu
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM dbo.vw_KosztyProduktow v
        WHERE v.ProduktID IN (SELECT ProduktID FROM inserted)
          AND v.CzyCenaWyzszaOdKosztu = 0)
        THROW 50052, N'Zmiana składu powoduje, że koszt produkcji przekracza cenę sprzedaży.', 1;
END;
GO

-- trg_Komponenty_SprawdzCeneProduktow
-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Nie pozwala podnieść kosztu komponentu tak, żeby koszt produkcji któregoś produktu osiągnął lub przekroczył jego cenę.
CREATE OR ALTER TRIGGER dbo.trg_Komponenty_SprawdzCeneProduktow
ON dbo.Komponenty
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(KosztJednostkowy) AND EXISTS (
        SELECT 1
        FROM dbo.vw_KosztyProduktow v
        JOIN dbo.SkladProduktu sp ON sp.ProduktID = v.ProduktID
        WHERE sp.KomponentID IN (SELECT KomponentID FROM inserted)
          AND v.CzyCenaWyzszaOdKosztu = 0)
        THROW 50053, N'Zmiana kosztu komponentu powoduje, że koszt produktu nie jest niższy od jego ceny.', 1;
END;
GO

-- trg_PozycjeZamowienia_ZamrozCene
-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Cena jednostkowa pozycji jest ustalana przy składaniu zamówienia i później nie można jej zmienić.
CREATE OR ALTER TRIGGER dbo.trg_PozycjeZamowienia_ZamrozCene
ON dbo.PozycjeZamowienia
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(CenaJednostkowa)
        THROW 50054, N'Cena jednostkowa pozycji zamówienia jest zamrożona.', 1;
END;
GO

-- trg_Zamowienia_HistoriaStatusu
-- Autor: Alan Bieszczad, Sprawdzający: Sebastian Rogóż
-- Zapisuje w historii utworzenie zamówienia i każdą zmianę jego statusu wraz z datą.
CREATE OR ALTER TRIGGER dbo.trg_Zamowienia_HistoriaStatusu
ON dbo.Zamowienia
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.HistoriaStatusowZamowien (ZamowienieID, StatusID, DataZmiany, Komentarz)
    SELECT i.ZamowienieID,
           i.StatusID,
           SYSDATETIME(),
           N'Utworzenie zamówienia'
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.ZamowienieID = i.ZamowienieID);

    INSERT INTO dbo.HistoriaStatusowZamowien (ZamowienieID, StatusID, DataZmiany, Komentarz)
    SELECT i.ZamowienieID,
           i.StatusID,
           SYSDATETIME(),
           N'Zmiana statusu zamówienia'
    FROM inserted i
        JOIN deleted d ON d.ZamowienieID = i.ZamowienieID
    WHERE i.StatusID <> d.StatusID;
END;
GO

-- trg_Zamowienia_PrzejscieStatusu
-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Pozwala tylko na przejścia Złożone -> Opłacone -> W realizacji -> Wysłane -> Doręczone
-- oraz na anulowanie zamówienia, dopóki nie zostało wysłane.
CREATE OR ALTER TRIGGER dbo.trg_Zamowienia_PrzejscieStatusu
ON dbo.Zamowienia
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(StatusID) AND EXISTS (
        SELECT 1
        FROM inserted i
            JOIN deleted d ON d.ZamowienieID = i.ZamowienieID
        WHERE i.StatusID <> d.StatusID
          AND NOT (
                (d.StatusID BETWEEN 1 AND 4 AND i.StatusID = d.StatusID + 1)
             OR (d.StatusID BETWEEN 1 AND 3 AND i.StatusID = 6)))
        THROW 50036, N'Niedozwolona zmiana statusu zamówienia.', 1;
END;
GO

-- trg_Platnosci_KontrolaKwoty
-- Autor: Alan Bieszczad, Sprawdzający: Sebastian Rogóż
-- Nie pozwala, żeby suma zaksięgowanych płatności przekroczyła wartość zamówienia po rabacie.
CREATE OR ALTER TRIGGER dbo.trg_Platnosci_KontrolaKwoty
ON dbo.Platnosci
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM dbo.vw_PodsumowanieZamowien v
        WHERE v.ZamowienieID IN (SELECT ZamowienieID FROM inserted)
          AND v.KwotaZaksiegowana > v.WartoscPoRabacie)
        THROW 50050, N'Suma zaksięgowanych płatności przekracza wartość zamówienia po rabacie.', 1;
END;
GO

-- trg_PlanProdukcji_AktualizujMagazyn
-- Autor: Alan Bieszczad, Sprawdzający: Sebastian Rogóż
-- Po zgłoszeniu produkcji na magazyn (pozycja planu bez zamówienia) zwiększa stan magazynowy o nowo wyprodukowane sztuki;
-- sztuki produkowane pod zamówienie trafiają od razu do zamówienia, więc stanu nie zmieniają.
CREATE OR ALTER TRIGGER dbo.trg_PlanProdukcji_AktualizujMagazyn
ON dbo.PlanProdukcji
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(IloscWyprodukowana)
        RETURN;

    UPDATE p
    SET p.StanMagazynowy += r.Przyrost
    FROM dbo.Produkty p
        JOIN (
            SELECT i.ProduktID,
                   SUM(i.IloscWyprodukowana - d.IloscWyprodukowana) AS Przyrost
            FROM inserted i
                JOIN deleted d ON d.PlanID = i.PlanID
            WHERE i.ZamowienieID IS NULL
              AND i.IloscWyprodukowana > d.IloscWyprodukowana
            GROUP BY i.ProduktID) r ON r.ProduktID = p.ProduktID;
END;
GO
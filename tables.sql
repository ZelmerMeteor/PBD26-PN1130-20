-- Autor: SR Sprawdzający:


CREATE DATABASE ProjektPBD_dev;
GO
USE ProjektPBD_dev;
GO

DROP TABLE IF EXISTS PlanProdukcji;
DROP TABLE IF EXISTS MocePrzerobowe;
DROP TABLE IF EXISTS Platnosci;
DROP TABLE IF EXISTS PozycjeZamowienia;
DROP TABLE IF EXISTS Zamowienia;
DROP TABLE IF EXISTS StatusyZam;
DROP TABLE IF EXISTS SkladProduktu;
DROP TABLE IF EXISTS Komponenty;
DROP TABLE IF EXISTS Produkty;
DROP TABLE IF EXISTS KategorieProduktow;
DROP TABLE IF EXISTS Klienci;
GO

CREATE TABLE Klienci
(
    KlientID   INT IDENTITY (1,1)
        CONSTRAINT PK_Klienci PRIMARY KEY,
    TypKlienta BIT           NOT NULL, -- 0 = osoba prywatna, 1 = firma
    NazwaFirmy NVARCHAR(150) NULL,
    Imie       NVARCHAR(30)  NOT NULL,
    Nazwisko   NVARCHAR(30)  NOT NULL,
    NIP        VARCHAR(15)   NULL,
    Email      NVARCHAR(120) NOT NULL
        CONSTRAINT UQ_Klienci_Email UNIQUE,
    Telefon    VARCHAR(20)   NOT NULL,
    Adres      NVARCHAR(150) NOT NULL,
    Miasto     NVARCHAR(80)  NOT NULL,
    CONSTRAINT CK_Klienci_TypPodmiotu CHECK (
        (TypKlienta = 0 AND NazwaFirmy IS NULL AND NIP IS NULL)
            OR
        (TypKlienta = 1 AND NazwaFirmy IS NOT NULL AND NIP IS NOT NULL)
        )
);

CREATE TABLE KategorieProduktow
(
    KategoriaID    INT IDENTITY (1,1)
        CONSTRAINT PK_KategorieProduktow PRIMARY KEY,
    NazwaKategorii NVARCHAR(80) NOT NULL
        CONSTRAINT UQ_Kategorie_Nazwa UNIQUE
);

CREATE TABLE Komponenty
(
    KomponentID      INT IDENTITY (1,1)
        CONSTRAINT PK_Komponenty PRIMARY KEY,
    Nazwa            NVARCHAR(120)  NOT NULL
        CONSTRAINT UQ_Komponenty_Nazwa UNIQUE,
    TypMaterialu     NVARCHAR(30)   NOT NULL
        CONSTRAINT CK_Komponenty_Typ CHECK (TypMaterialu IN (N'Metal', N'Tworzywo', N'Element łączący')),
    KosztJednostkowy DECIMAL(10, 2) NOT NULL
        CONSTRAINT CK_Komponenty_Koszt CHECK (KosztJednostkowy >= 0)
);

CREATE TABLE StatusyZam
(
    StatusID     INT IDENTITY (1,1)
        CONSTRAINT PK_StatusyZam PRIMARY KEY,
    NazwaStatusu NVARCHAR(30) NOT NULL
        CONSTRAINT UQ_StatusyZam_Nazwa UNIQUE
);

CREATE TABLE MocePrzerobowe
(
    Data    DATE
        CONSTRAINT PK_MocePrzerobowe PRIMARY KEY,
    Godziny INT           NOT NULL
        CONSTRAINT CK_Moce_Godziny CHECK (Godziny >= 0),
    Uwagi   NVARCHAR(100) NULL
);

CREATE TABLE Produkty
(
    ProduktID         INT IDENTITY (1,1)
        CONSTRAINT PK_Produkty PRIMARY KEY,
    KategoriaID       INT            NOT NULL
        CONSTRAINT FK_Produkty_Kategorie REFERENCES KategorieProduktow (KategoriaID),
    Nazwa             NVARCHAR(120)  NOT NULL
        CONSTRAINT UQ_Produkty_Nazwa UNIQUE,
    CenaSprzedazy     DECIMAL(10, 2) NOT NULL
        CONSTRAINT CK_Produkty_Cena CHECK (CenaSprzedazy > 0),
    CzasProdukcjiGodz DECIMAL(5, 2)  NOT NULL
        CONSTRAINT CK_Produkty_Czas CHECK (CzasProdukcjiGodz > 0),
    KosztRobocizny    DECIMAL(10, 2) NOT NULL
        CONSTRAINT CK_Produkty_Robocizna CHECK (KosztRobocizny >= 0),
    StanMagazynowy    INT            NOT NULL
        CONSTRAINT DF_Produkty_Stan DEFAULT 0
        CONSTRAINT CK_Produkty_Stan CHECK (StanMagazynowy >= 0),
    DocelowaIlosc     INT            NOT NULL
        CONSTRAINT DF_Produkty_Docelowa DEFAULT 0
        CONSTRAINT CK_Produkty_Docelowa CHECK (DocelowaIlosc >= 0)
);

CREATE TABLE SkladProduktu
(
    ProduktID      INT NOT NULL
        CONSTRAINT FK_Sklad_Produkty REFERENCES Produkty (ProduktID) ON DELETE CASCADE,
    KomponentID    INT NOT NULL
        CONSTRAINT FK_Sklad_Komponenty REFERENCES Komponenty (KomponentID),
    IloscPotrzebna INT NOT NULL
        CONSTRAINT CK_Sklad_Ilosc CHECK (IloscPotrzebna > 0),
    CONSTRAINT PK_SkladProduktu PRIMARY KEY (ProduktID, KomponentID)
);

CREATE TABLE Zamowienia
(
    ZamowienieID            INT IDENTITY (1,1)
        CONSTRAINT PK_Zamowienia PRIMARY KEY,
    KlientID                INT           NOT NULL
        CONSTRAINT FK_Zamowienia_Klienci REFERENCES Klienci (KlientID),
    DataZamowienia          DATETIME2     NOT NULL
        CONSTRAINT DF_Zamowienia_Data DEFAULT SYSDATETIME(),
    WymaganaDataRealizacji  DATE          NULL, -- NULL = tryb ASAP (jak najszybciej)
    SzacowanaDataRealizacji DATE          NOT NULL,
    StatusID                INT           NOT NULL
        CONSTRAINT DF_Zamowienia_Status DEFAULT 1
        CONSTRAINT FK_Zamowienia_Statusy REFERENCES StatusyZam (StatusID),
    RabatProcent            DECIMAL(5, 2) NOT NULL
        CONSTRAINT DF_Zamowienia_Rabat DEFAULT 0
        CONSTRAINT CK_Zamowienia_Rabat CHECK (RabatProcent BETWEEN 0 AND 100),
    Region                  NVARCHAR(60)  NOT NULL,
    CONSTRAINT CK_Zamowienia_Daty CHECK (
        WymaganaDataRealizacji IS NULL OR WymaganaDataRealizacji >= CAST(DataZamowienia AS DATE)
        )
);

CREATE TABLE PozycjeZamowienia
(
    ZamowienieID    INT            NOT NULL
        CONSTRAINT FK_Pozycje_Zamowienia REFERENCES Zamowienia (ZamowienieID) ON DELETE CASCADE,
    ProduktID       INT            NOT NULL
        CONSTRAINT FK_Pozycje_Produkty REFERENCES Produkty (ProduktID),
    Ilosc           INT            NOT NULL
        CONSTRAINT CK_Pozycje_Ilosc CHECK (Ilosc > 0),
    CenaJednostkowa DECIMAL(10, 2) NOT NULL
        CONSTRAINT CK_Pozycje_Cena CHECK (CenaJednostkowa > 0),
    CONSTRAINT PK_PozycjeZamowienia PRIMARY KEY (ZamowienieID, ProduktID)
);

CREATE TABLE Platnosci
(
    PlatnoscID      INT IDENTITY (1,1)
        CONSTRAINT PK_Platnosci PRIMARY KEY,
    ZamowienieID    INT            NOT NULL
        CONSTRAINT FK_Platnosci_Zamowienia REFERENCES Zamowienia (ZamowienieID),
    Kwota           DECIMAL(12, 2) NOT NULL
        CONSTRAINT CK_Platnosci_Kwota CHECK (Kwota > 0),
    MetodaPlatnosci NVARCHAR(20)   NOT NULL
        CONSTRAINT CK_Platnosci_Metoda CHECK (MetodaPlatnosci IN (N'Przelew', N'Karta', N'BLIK')),
    StatusPlatnosci NVARCHAR(20)   NOT NULL
        CONSTRAINT DF_Platnosci_Status DEFAULT N'Zaksiegowana'
        CONSTRAINT CK_Platnosci_Status CHECK (StatusPlatnosci IN (N'Zaksiegowana', N'Zwrocona')),
    DataPlatnosci   DATETIME2      NOT NULL
        CONSTRAINT DF_Platnosci_Data DEFAULT SYSDATETIME()
);

CREATE TABLE PlanProdukcji
(
    PlanID             INT IDENTITY (1,1)
        CONSTRAINT PK_PlanProdukcji PRIMARY KEY,
    ProduktID          INT  NOT NULL
        CONSTRAINT FK_Plan_Produkty REFERENCES Produkty (ProduktID),
    DataProdukcji      DATE NOT NULL
        CONSTRAINT FK_Plan_Moce FOREIGN KEY REFERENCES MocePrzerobowe (Data),
    ZamowienieID       INT  NULL
        CONSTRAINT FK_Plan_Zamowienia REFERENCES Zamowienia (ZamowienieID),
    IloscZaplanowana   INT  NOT NULL
        CONSTRAINT CK_Plan_Zaplanowana CHECK (IloscZaplanowana > 0),
    IloscWyprodukowana INT  NOT NULL
        CONSTRAINT DF_Plan_Wyprodukowana DEFAULT 0
        CONSTRAINT CK_Plan_Wyprodukowana CHECK (IloscWyprodukowana >= 0),
    CzyZrealizowane    BIT  NOT NULL
        CONSTRAINT DF_Plan_Zrealizowane DEFAULT 0
);
GO
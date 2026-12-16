CREATE TABLE [Klienci] (
  [KlientID] int PRIMARY KEY IDENTITY(1, 1),
  [TypKlienta] bit NOT NULL,
  [NazwaFirmy] nvarchar(150),
  [Imie] nvarchar(30),
  [Nazwisko] nvarchar(30),
  [NIP] varchar(15),
  [Email] nvarchar(120) UNIQUE NOT NULL,
  [Telefon] varchar(20) NOT NULL,
  [Adres] nvarchar(150) NOT NULL,
  [Miasto] nvarchar(80) NOT NULL
)
GO

CREATE TABLE [KategorieProduktow] (
  [KategoriaID] int PRIMARY KEY IDENTITY(1, 1),
  [NazwaKategorii] nvarchar(80) UNIQUE NOT NULL
)
GO

CREATE TABLE [Produkty] (
  [ProduktID] int PRIMARY KEY IDENTITY(1, 1),
  [KategoriaID] int NOT NULL,
  [Nazwa] nvarchar(120) UNIQUE NOT NULL,
  [CenaSprzedazy] decimal(10,2) NOT NULL,
  [CzasProdukcjiGodz] decimal(5,2) NOT NULL,
  [StanMagazynowy] int NOT NULL DEFAULT (0),
  [DocelowaIlosc] int NOT NULL DEFAULT (0),
  [KosztRobocizny] decimal(10,2) NOT NULL
)
GO

CREATE TABLE [Komponenty] (
  [KomponentID] int PRIMARY KEY IDENTITY(1, 1),
  [Nazwa] nvarchar(120) UNIQUE NOT NULL,
  [TypMaterialu] nvarchar(30) NOT NULL,
  [KosztJednostkowy] decimal(10,2) NOT NULL
)
GO

CREATE TABLE [SkladProduktu] (
  [ProduktID] int,
  [KomponentID] int,
  [IloscPotrzebna] int NOT NULL,
  PRIMARY KEY ([ProduktID], [KomponentID])
)
GO

CREATE TABLE [Zamowienia] (
  [ZamowienieID] int PRIMARY KEY IDENTITY(1, 1),
  [KlientID] int NOT NULL,
  [DataZamowienia] datetime2 NOT NULL DEFAULT (SYSDATETIME()),
  [WymaganaDataRealizacji] date NOT NULL,
  [SzacowanaDataRealizacji] date NOT NULL,
  [StatusID] int NOT NULL DEFAULT (0),
  [RabatProcent] decimal(5,2) NOT NULL DEFAULT (0),
  [Region] nvarchar(60) NOT NULL
)
GO

CREATE TABLE [StatusyZam] (
  [StatusID] int PRIMARY KEY IDENTITY(1, 1),
  [NazwaStatusu] nvarchar(30)
)
GO

CREATE TABLE [PozycjeZamowienia] (
  [ZamowienieID] int,
  [ProduktID] int,
  [Ilosc] int NOT NULL,
  [CenaJednostkowa] decimal(10,2) NOT NULL,
  PRIMARY KEY ([ZamowienieID], [ProduktID])
)
GO

CREATE TABLE [Platnosci] (
  [PlatnoscID] int PRIMARY KEY IDENTITY(1, 1),
  [ZamowienieID] int NOT NULL,
  [Kwota] decimal(12,2) NOT NULL,
  [MetodaPlatnosci] nvarchar(20) NOT NULL,
  [StatusPlatnosci] nvarchar(20) NOT NULL DEFAULT 'Zaksiegowana',
  [DataPlatnosci] datetime2 NOT NULL DEFAULT (SYSDATETIME())
)
GO

CREATE TABLE [MocePrzerobowe] (
  [Data] date PRIMARY KEY,
  [Godziny] int NOT NULL,
  [Uwagi] nvarchar(30)
)
GO

CREATE TABLE [PlanProdukcji] (
  [PlanID] int PRIMARY KEY IDENTITY(1, 1),
  [ProduktID] int NOT NULL,
  [DataProdukcji] date NOT NULL,
  [ZamowienieID] int,
  [IloscZaplanowana] int NOT NULL,
  [IloscWyprodukowana] int NOT NULL DEFAULT (0),
  [CzyZrealizowane] bit NOT NULL DEFAULT (0)
)
GO

ALTER TABLE [Produkty] ADD FOREIGN KEY ([KategoriaID]) REFERENCES [KategorieProduktow] ([KategoriaID])
GO

ALTER TABLE [SkladProduktu] ADD FOREIGN KEY ([ProduktID]) REFERENCES [Produkty] ([ProduktID])
GO

ALTER TABLE [SkladProduktu] ADD FOREIGN KEY ([KomponentID]) REFERENCES [Komponenty] ([KomponentID])
GO

ALTER TABLE [Zamowienia] ADD FOREIGN KEY ([KlientID]) REFERENCES [Klienci] ([KlientID])
GO

ALTER TABLE [Zamowienia] ADD FOREIGN KEY ([StatusID]) REFERENCES [StatusyZam] ([StatusID])
GO

ALTER TABLE [PozycjeZamowienia] ADD FOREIGN KEY ([ZamowienieID]) REFERENCES [Zamowienia] ([ZamowienieID])
GO

ALTER TABLE [PozycjeZamowienia] ADD FOREIGN KEY ([ProduktID]) REFERENCES [Produkty] ([ProduktID])
GO

ALTER TABLE [Platnosci] ADD FOREIGN KEY ([ZamowienieID]) REFERENCES [Zamowienia] ([ZamowienieID])
GO

ALTER TABLE [PlanProdukcji] ADD FOREIGN KEY ([ProduktID]) REFERENCES [Produkty] ([ProduktID])
GO

ALTER TABLE [PlanProdukcji] ADD FOREIGN KEY ([DataProdukcji]) REFERENCES [MocePrzerobowe] ([Data])
GO

ALTER TABLE [PlanProdukcji] ADD FOREIGN KEY ([ZamowienieID]) REFERENCES [Zamowienia] ([ZamowienieID])
GO

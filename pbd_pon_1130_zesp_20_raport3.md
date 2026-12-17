---

# Podstawy baz danych


dzień i godz zajęć: pn 11:15 

nr zespołu: 20

Autorzy:
- Sebastian Rogóż SR
- Szymon Piechnik SP
- Alan Bieszczad AB

[link do repozytorium git](https://github.com/ZelmerMeteor/PBD26-PN1130-20.git)

---

# 1. Wymagania i funkcje systemu

### Funkcje:

#### Sprzedaż/obsługa zamówień:

- system przechowuje historię zamówień klienta
- zmiana statusu zamówienia,
- automatyczna rezerwacja produktów z magazynu po złożeniu zamówienia,
- jeśli nie da się wyprodukować towaru w terminie podanym przez klienta, to klientowi oferowany jest najbliższy możliwy termin
- ręczne przyznanie rabatu do zamówienia przez kierownika sprzedaży,
- zwrot zarezerwowanych produktów do magazynu w przypadku anulowania zamówienia

#### Produkcja

- zgłoszenie zakończenia produkcji (stan magazynu rośnie),
- odrzucanie wadliwych produktów
- planowanie produkcji z uwzględnieniem mocy przerobowych (ograniczona dzienna liczba dostępnych roboczogodzin),
- jeśli produktu brakuje w magazynie to system automatycznie dodaje go do planu produkcji

#### Magazyn:

- śledzenie bieżących stanów wyprodukowanych produktów
- automatyczna aktualizacja stanu przy realizacji zamówienia,

#### Definiowanie produktu:

- z jakich części się składa(typ i ilość) i ile czasu wymaga do wyprodukowania,
- koszt produkcji na podstawie czasu i materiałów,
- kontrola, czy cena sprzedaży jest wyższa od kosztu produkcji

#### Klient:

- rejestracja klienta jako osoby prywatnej albo firmy
- edycja danych klienta: adres, kontakt, adres dostawy
- Historia zamówień w określonym przedziale czasowym wraz z przyznanymi rabatami
- przeglądanie oferty: produkty, ceny, dostępność w magazynie
- podgląd statusu własnych zamówień i szacowanego terminu realizacji
- anulowanie zamówienia przed wysyłką

#### Statusy:

- status śledzi etap realizacji każdego zamówienia : (złożone -> opłacone -> w realizacji-> wysłane -> doręczone || anulowane),
- system zapisuje historię zmian statusu wraz z datami,
- przez co można sprawdzić jak długo trwała realizacja zamówienia,

#### Płatności:

- obsługa płatności za zamówienie jedna z dostępnych metod (przelew, karta, blik),
- system pilnuje czy suma zaksięgowanych płatności pokrywa wartość zamówienia po uwzględnieniu rabatu,
- przy anulowaniu opłaconego zamówienia system rejestruje zwrot pieniędzy

#### Raporty/analityka:

- koszty produkcji: jednostkowe i dla grup produktów (tygodniowo, miesięcznie, kwartalnie i rocznie),
- bieżące stany magazynowe i produkty zaplanowane do produkcji,
- sprzedaż grup produktów w tygodniach i miesiącach,
- plan produkcji poszczególnych produktów w wybranym przedziale czasu.

### Historie użytkowników

- Klient chce zrobić duże zamówienie dla swojej firmy - w zależności od kosztu zamówienia oraz jego historii zamówień, naliczany jest mu rabat. System rezerwuje produkty, które klient uwzględnił w zamówieniu i ewentualnie zleca produkcję aktualnie niedostępnych.
- W trakcie kontroli jakości okazuje się, że monter źle wykonał zadanie i wykonany mebel nie nadaje się do sprzedaży. Kierownik zgłasza konieczność wyprodukowania jeszcze jednego egzemplarza, jeżeli nie ma marginesu czasu, opóźnienie jest rejestrowane i komunikowane klientowi.
- Klient z powodu złej sytuacji finansowej wycofuje się z zamówienia. Wyprodukowane meble zostają w magazynie i są przeznaczane na rzecz innych zamówień. Od klienta pobierana jest umówiona kara za anulowanie/zatrzymywana jest zaliczka. Status zamówienia jest aktualizowany na anulowany.

# 2. Diagram bazy

![[schemat.png]]


# 3. Opis tabel

Autor: SR, Sprawdzający: SP

### Klienci

Przechowuje informacje na temat klientów, którzy złożyli w firmie zamówienie. Może przechowywać zarówno klientów indywidualnych oraz firmy.

```sql
CREATE TABLE Klienci
(
    KlientID   INT IDENTITY (1,1)
        CONSTRAINT PK_Klienci PRIMARY KEY,
    TypKlienta BIT           NOT NULL,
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
GO
```

| Nazwa atrybutu | Typ           | Opis/Uwagi                                                                  |
| :------------- | :------------ | :-------------------------------------------------------------------------- |
| KlientID       | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Identyfikator klienta.            |
| TypKlienta     | BIT           | NOT NULL . Typ klienta: 0 – osoba prywatna, 1 – firma.                      |
| NazwaFirmy     | NVARCHAR(150) | NULL . Nazwa firmy (wymagana tylko gdy TypKlienta = 1 ).                    |
| Imie           | NVARCHAR(30)  | NOT NULL . Imię klienta lub osoby kontaktowej firmy.                        |
| Nazwisko       | NVARCHAR(30)  | NOT NULL . Nazwisko klienta lub osoby kontaktowej firmy.                    |
| NIP            | VARCHAR(15)   | NULL . Numer identyfikacji podatkowej (wymagany tylko gdy TypKlienta = 1 ). |
| Email          | NVARCHAR(120) | NOT NULL , UNIQUE ( UQ_Klienci_Email ). Adres e-mail klienta.               |
| Telefon        | VARCHAR(20)   | NOT NULL . Numer telefonu kontaktowego.                                     |
| Adres          | NVARCHAR(150) | NOT NULL . Ulica i numer domu/lokalu.                                       |
| Miasto         | NVARCHAR(80)  | NOT NULL . Miejscowość.                                                     |

Więzy integralności na poziomie tabeli:

- CK_Klienci_TypPodmiotu – wymusza spójność danych względem typu klienta: dla osoby prywatnej ( 0 ) pola NazwaFirmy i NIP muszą być NULL , natomiast dla firmy ( 1 ) oba muszą być uzupełnione.

### Kategorie produktów

Przechowuje mapowanie indeksów na nazwy kategorii produktów.

```sql
CREATE TABLE KategorieProduktow
(
    KategoriaID    INT IDENTITY (1,1)
        CONSTRAINT PK_KategorieProduktow PRIMARY KEY,
    NazwaKategorii NVARCHAR(80) NOT NULL
        CONSTRAINT UQ_Kategorie_Nazwa UNIQUE
);
GO
```

| Nazwa atrybutu | Typ          | Opis/Uwagi                                                                 |
| :------------- | :----------- | :------------------------------------------------------------------------- |
| KategoriaID    | INT          | PK IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator kategorii. |
| NazwaKategorii | NVARCHAR(80) | NOT NULL , UNIQUE ( UQ_Kategorie_Nazwa ). Nazwa grupy produktów.           |

### Komponenty

Przechowuje informacje o różnych elementach z których produkowane są meble w firmie: ich główny materiał, nazwę oraz cenę.

```sql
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
GO
```

| Nazwa atrybutu   | Typ           | Opis/Uwagi                                                                             |
| :--------------- | :------------ | :------------------------------------------------------------------------------------- |
| KomponentID      | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator komponentu.           |
| Nazwa            | NVARCHAR(120) | NOT NULL , UNIQUE ( UQ_Komponenty_Nazwa ). Nazwa części lub materiału.                 |
| TypMaterialu     | NVARCHAR(30)  | NOT NULL , CHECK ( IN (N'Metal', N'Tworzywo', N'Element łączący') ). Rodzaj materiału. |
| KosztJednostkowy | DECIMAL(10,2) | NOT NULL , CHECK ( >= 0 ). Cena zakupu jednej sztuki/jednostki komponentu.             |

### Statusy zamówień

Przechowuje mapowanie indeksów na nazwy możliwych statusów zamówień.

```sql
CREATE TABLE StatusyZam
(
    StatusID     INT IDENTITY (1,1)
        CONSTRAINT PK_StatusyZam PRIMARY KEY,
    NazwaStatusu NVARCHAR(30) NOT NULL
        CONSTRAINT UQ_StatusyZam_Nazwa UNIQUE
);
GO
```

| Nazwa atrybutu | Typ          | Opis/Uwagi                                                                    |
| :------------- | :----------- | :---------------------------------------------------------------------------- |
| StatusID       | INT          | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator statusu.     |
| NazwaStatusu   | NVARCHAR(30) | NOT NULL , UNIQUE ( UQ_StatusyZam_Nazwa ). Nazwa etapu realizacji zamówienia. |

### Moce przerobowe

Przechowuje informacje na temat dostępnych roboczogodzin w poszczególnych dniach.

```sql
CREATE TABLE MocePrzerobowe
(
    Data    DATE
        CONSTRAINT PK_MocePrzerobowe PRIMARY KEY,
    Godziny INT           NOT NULL
        CONSTRAINT CK_Moce_Godziny CHECK (Godziny >= 0),
    Uwagi   NVARCHAR(100) NULL
);
GO
```

| Nazwa atrybutu | Typ           | Opis/Uwagi                                                                                                        |
| :------------- | :------------ | :---------------------------------------------------------------------------------------------------------------- |
| Data           | DATE          | PK ( NOT NULL , unikalny). Konkretny dzień kalendarzowy.                                                          |
| Godziny        | INT           | NOT NULL , CHECK ( >= 0 ). Liczba dostępnych roboczogodzin w danym dniu ( 0 dla weekendów, świąt lub przestojów). |
| Uwagi          | NVARCHAR(100) | NULL . Opcjonalny powód zmiany mocy przerobowych (np. „Święto”, „Awaria”, „L4 pracownika”).                       |

### Produkty

Przechowuje informacje o produktach oferowanych przez firmę, w tym minimalny stan magazynowy jaki firma planuje utrzymywać dla danego produktu.

```sql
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
GO
```

| Nazwa atrybutu    | Typ           | Opis/Uwagi                                                                                |
| :---------------- | :------------ | :---------------------------------------------------------------------------------------- |
| ProduktID         | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator produktu.                |
| KategoriaID       | INT           | FK - KategorieProduktow(KategoriaID) , NOT NULL . Grupa, do której należy produkt.        |
| Nazwa             | NVARCHAR(120) | NOT NULL , UNIQUE ( UQ_Produkty_Nazwa ). Nazwa produktu.                                  |
| CenaSprzedazy     | DECIMAL(10,2) | NOT NULL , CHECK ( > 0 ). Aktualna cena sprzedaży.                                        |
| CzasProdukcjiGodz | DECIMAL(5,2)  | NOT NULL , CHECK ( > 0 ). Liczba roboczogodzin potrzebna do wyprodukowania jednej sztuki. |
| KosztRobocizny    | DECIMAL(10,2) | NOT NULL , CHECK ( >= 0 ). Koszt pracy potrzebny do wyprodukowania jednej sztuki.         |
| StanMagazynowy    | INT           | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Fizyczna liczba sztuk dostępna w magazynie.        |
| DocelowaIlosc     | INT           | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Docelowy stan minimalny, do którego dąży magazyn.  |

### Skład produktu

Przechowuje informacje o komponentach potrzebnych do zbudowania produktu.

```sql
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
GO
```

| Nazwa atrybutu | Typ | Opis/Uwagi                                                                                             |
| :------------- | :-- | :----------------------------------------------------------------------------------------------------- |
| ProduktID      | INT | PK (złożony), FK - Produkty(ProduktID) ( ON DELETE CASCADE ), NOT NULL . Identyfikator produktu.       |
| KomponentID    | INT | PK (złożony), FK - Komponenty(KomponentID) , NOT NULL . Identyfikator użytego komponentu.              |
| IloscPotrzebna | INT | NOT NULL , CHECK ( > 0 ). Liczba sztuk/jednostek danego komponentu potrzebna na jedną sztukę produktu. |

Więzy integralności na poziomie tabeli:

- PK_SkladProduktu (ProduktID, KomponentID) – złożony klucz główny zapobiega zduplikowaniu tego samego komponentu w recepturze jednego produktu.

### Zamówienia

Przechowuje informacje o historycznych i bieżących zamówieniach, wskazuje na tabelę z dokładną treścią zamówienia.

```sql
CREATE TABLE Zamowienia
(
    ZamowienieID            INT IDENTITY (1,1)
        CONSTRAINT PK_Zamowienia PRIMARY KEY,
    KlientID                INT            NOT NULL
        CONSTRAINT FK_Zamowienia_Klienci REFERENCES Klienci (KlientID),
    DataZamowienia          DATETIME2      NOT NULL
        CONSTRAINT DF_Zamowienia_Data DEFAULT SYSDATETIME(),
    WymaganaDataRealizacji  DATE           NULL,
    SzacowanaDataRealizacji DATE           NOT NULL,
    StatusID                INT            NOT NULL
        CONSTRAINT DF_Zamowienia_Status DEFAULT 1
        CONSTRAINT FK_Zamowienia_Statusy REFERENCES StatusyZam (StatusID),
    RabatProcent            DECIMAL(5, 2)  NOT NULL
        CONSTRAINT DF_Zamowienia_Rabat DEFAULT 0
        CONSTRAINT CK_Zamowienia_Rabat CHECK (RabatProcent BETWEEN 0 AND 100),
    Region                  NVARCHAR(60)   NOT NULL,
    KwotaKaryLubZaliczki    DECIMAL(12, 2) NOT NULL
        CONSTRAINT DF_Zamowienia_KaraZaliczka DEFAULT 0
        CONSTRAINT CK_Zamowienia_KaraZaliczka CHECK (KwotaKaryLubZaliczki >= 0),
    CONSTRAINT CK_Zamowienia_Daty CHECK (
        WymaganaDataRealizacji IS NULL OR WymaganaDataRealizacji >= CAST(DataZamowienia AS DATE)
        )
);
GO
```

| Nazwa atrybutu          | Typ           | Opis/Uwagi                                                                                          |
| :---------------------- | :------------ | :-------------------------------------------------------------------------------------------------- |
| ZamowienieID            | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator zamówienia.                        |
| KlientID                | INT           | FK - Klienci(KlientID) , NOT NULL . Klient składający zamówienie.                                   |
| DataZamowienia          | DATETIME2     | NOT NULL , DEFAULT SYSDATETIME() . Data i godzina utworzenia zamówienia.                            |
| WymaganaDataRealizacji  | DATE          | NULL . Termin oczekiwany przez klienta; NULL oznacza zamówienie w trybie „jak najszybciej” (ASAP).  |
| SzacowanaDataRealizacji | DATE          | NOT NULL . Szacowany termin realizacji wynikający ze stanu magazynu i dostępnych mocy przerobowych. |
| StatusID                | INT           | FK - StatusyZam(StatusID) , NOT NULL , DEFAULT 1 . Aktualny status zamówienia.                      |
| RabatProcent            | DECIMAL(5,2)  | NOT NULL , DEFAULT 0 , CHECK ( BETWEEN 0 AND 100 ). Procentowy rabat przyznany do zamówienia.       |
| Region                  | NVARCHAR(60)  | NOT NULL . Region docelowy zamówienia.                                                              |
| KwotaKaryLubZaliczki    | DECIMAL(12,2) | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Kwota zatrzymanej zaliczki lub kary przy anulowaniu.         |

Więzy integralności na poziomie tabeli:

- CK_Zamowienia_Daty – jeśli klient wskazał wymaganą datę realizacji, nie może być ona wcześniejsza niż dzień złożenia zamówienia.

### Pozycje zamówienia

Przechowuje informacje o produktach obejmowanych przez zamówienie.

```sql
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
GO
```

| Nazwa atrybutu  | Typ           | Opis/Uwagi                                                                                                                            |
| :-------------- | :------------ | :------------------------------------------------------------------------------------------------------------------------------------ |
| ZamowienieID    | INT           | PK (złożony), FK - Zamowienia(ZamowienieID) ( ON DELETE CASCADE ), NOT NULL . Identyfikator zamówienia.                               |
| ProduktID       | INT           | PK (złożony), FK - Produkty(ProduktID) , NOT NULL . Identyfikator zamawianego produktu.                                               |
| Ilosc           | INT           | NOT NULL , CHECK ( > 0 ). Liczba zamówionych sztuk.                                                                                   |
| CenaJednostkowa | DECIMAL(10,2) | NOT NULL , CHECK ( > 0 ). Cena jednostkowa zamrożona w momencie złożenia zamówienia (chroni dane historyczne przed zmianami cennika). |

Więzy integralności na poziomie tabeli:

- PK_PozycjeZamowienia (ZamowienieID, ProduktID) – złożony klucz główny gwarantuje, że dany produkt występuje na zamówieniu tylko raz jako osobna pozycja.

### Płatności

Przechowuje informacje o płatnościach klientów. Pozwala na weryfikację czy towar może zostać wydany.

```sql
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
GO
```

| Nazwa atrybutu  | Typ           | Opis/Uwagi                                                                                                  |
| :-------------- | :------------ | :---------------------------------------------------------------------------------------------------------- |
| PlatnoscID      | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator płatności.                                 |
| ZamowienieID    | INT           | FK - Zamowienia(ZamowienieID) , NOT NULL . Zamówienie, którego dotyczy operacja.                            |
| Kwota           | DECIMAL(12,2) | NOT NULL , CHECK ( > 0 ). Wartość wpłaty lub zwrotu.                                                        |
| MetodaPlatnosci | NVARCHAR(20)  | NOT NULL , CHECK ( IN (N'Przelew', N'Karta', N'BLIK') ). Wybrana metoda płatności.                          |
| StatusPlatnosci | NVARCHAR(20)  | NOT NULL , DEFAULT N'Zaksiegowana' , CHECK ( IN (N'Zaksiegowana', N'Zwrocona') ). Stan operacji płatniczej. |
| DataPlatnosci   | DATETIME2     | NOT NULL , DEFAULT SYSDATETIME() . Data i godzina zaksięgowania płatności.                                  |

### Plan produkcji

Przechowuje informacje na temat tego jakie meble mają zostać wyprodukowane w dany dzień.

```sql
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
    IloscOdrzucona     INT  NOT NULL
        CONSTRAINT DF_Plan_Odrzucona DEFAULT 0
        CONSTRAINT CK_Plan_Odrzucona CHECK (IloscOdrzucona >= 0),
    CzyZrealizowane    BIT  NOT NULL
        CONSTRAINT DF_Plan_Zrealizowane DEFAULT 0
);
GO
```

| Nazwa atrybutu     | Typ  | Opis/Uwagi                                                                                                                                       |
| :----------------- | :--- | :----------------------------------------------------------------------------------------------------------------------------------------------- |
| PlanID             | INT  | PK IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator pozycji planu produkcji.                                                         |
| ProduktID          | INT  | FK - Produkty(ProduktID) , NOT NULL . Produkt zaplanowany do wytworzenia.                                                                        |
| DataProdukcji      | DATE | FK - MocePrzerobowe(Data) , NOT NULL . Dzień, na który zaplanowano produkcję (musi istnieć w kalendarzu mocy przerobowych).                      |
| ZamowienieID       | INT  | FK - Zamowienia(ZamowienieID) , NULL . Powiązane zamówienie; wartość NULL oznacza produkcję na uzupełnienie stanu minimalnego ( DocelowaIlosc ). |
| IloscZaplanowana   | INT  | NOT NULL , CHECK ( > 0 ). Liczba sztuk zaplanowana do wyprodukowania w danym dniu.                                                               |
| IloscWyprodukowana | INT  | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Rzeczywista liczba sztuk wyprodukowana po zakończeniu zmiany.                                             |
| IloscOdrzucona     | INT  | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Liczba sztuk odrzuconych w trakcie kontroli jakości.                                                      |
| CzyZrealizowane    | BIT  | NOT NULL , DEFAULT 0 . Flaga określająca zakończenie pozycji planu ( 0 – w planie, 1 – zrealizowane).                                            |

### Historia statusów zamówień

Przechowuje historię zmian statusów każdego zamówienia wraz z datą zmiany i komentarzem.

```sql
CREATE TABLE HistoriaStatusowZamowien
(
    HistoriaID   INT IDENTITY (1,1)
        CONSTRAINT PK_HistoriaStatusowZamowien PRIMARY KEY,
    ZamowienieID INT           NOT NULL
        CONSTRAINT FK_HistoriaStatusow_Zamowienia REFERENCES Zamowienia (ZamowienieID) ON DELETE CASCADE,
    StatusID     INT           NOT NULL
        CONSTRAINT FK_HistoriaStatusow_Statusy REFERENCES StatusyZam (StatusID),
    DataZmiany   DATETIME2     NOT NULL
        CONSTRAINT DF_HistoriaStatusow_Data DEFAULT SYSDATETIME(),
    Komentarz    NVARCHAR(200) NULL
);
GO
```

| Nazwa atrybutu | Typ           | Opis/Uwagi                                                                                              |
| :------------- | :------------ | :------------------------------------------------------------------------------------------------------ |
| HistoriaID     | INT           | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Identyfikator wpisu historii.                                 |
| ZamowienieID   | INT           | FK - Zamowienia(ZamowienieID) ( ON DELETE CASCADE ), NOT NULL . Zamówienie, którego dotyczy zmiana.     |
| StatusID       | INT           | FK - StatusyZam(StatusID) , NOT NULL . Status, na który przeszło zamówienie.                            |
| DataZmiany     | DATETIME2     | NOT NULL , DEFAULT SYSDATETIME() . Data i godzina zmiany statusu.                                       |
| Komentarz      | NVARCHAR(200) | NULL . Opcjonalny opis przyczyny lub kontekstu zmiany statusu.                                          |

# 4. Widoki

### vw_KosztyProduktow

Autor: AB, Sprawdzający: SP, SR

Koszt materiałów, koszt całkowity i marża każdego produktu oraz informacja, czy cena jest wyższa od kosztu.

```sql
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
```

### vw_StanMagazynu

Autor: AB, Sprawdzający: SP, SR

Bieżący stan magazynu, produkcja zaplanowana na magazyn i pod zamówienia oraz bilans względem stanu docelowego.

```sql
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
```

### vw_PodsumowanieZamowien

Autor: AB, Sprawdzający: SP, SR

Wartość każdego zamówienia przed i po rabacie, wpłaty, zwroty i kwota pozostała do zapłaty.

```sql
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
```

### vw_SprzedazKategoriiOkresy

Autor: AB, Sprawdzający: SP, SR

Sprzedaż kategorii produktów (ilość i przychód po rabacie) w dniach, tygodniach i miesiącach, bez anulowanych zamówień.

```sql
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
```

### vw_PlanProdukcjiHarmonogram

Autor: AB, Sprawdzający: SP, SR

Pozycje planu produkcji z dostępnymi godzinami dnia i liczbą roboczogodzin zajętych przez każdą pozycję.

```sql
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
```

### vw_OfertaDlaKlienta

Autor: AB, Sprawdzający: SP, SR

Oferta widoczna dla klienta: produkty, ceny i dostępność w magazynie.

```sql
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
```

# 5. Funkcje

### PoliczKosztProduktu

Autor: SP, Sprawdzający: AB, SR

Zwraca koszt wyprodukowania jednej sztuki produktu (na podstawie widoku vw_KosztyProduktow).

```sql
create or alter function dbo.PoliczKosztProduktu(@ProduktID int)
    returns decimal(12, 2)
as
begin
    return (select KosztCalkowity
            from dbo.vw_KosztyProduktow
            where ProduktID = @ProduktID);
end;
go
```

### PoliczWartoscZamowienia

Autor: SP, Sprawdzający: AB, SR

Zwraca wartość zamówienia po uwzględnieniu rabatu (na podstawie widoku vw_PodsumowanieZamowien).

```sql
create or alter function dbo.PoliczWartoscZamowienia(@ZamowienieID int)
    returns decimal(12, 2)
as
begin
    return (select WartoscPoRabacie
            from dbo.vw_PodsumowanieZamowien
            where ZamowienieID = @ZamowienieID);
end;
go
```

### PoliczSumeWplat

Autor: SP, Sprawdzający: AB, SR

Zwraca sumę wpłat za zamówienie pomniejszoną o zwroty (na podstawie widoku vw_PodsumowanieZamowien).

```sql
create or alter function dbo.PoliczSumeWplat(@ZamowienieID int)
    returns decimal(12, 2)
as
begin
    return (select KwotaZaksiegowana - KwotaZwrocona
            from dbo.vw_PodsumowanieZamowien
            where ZamowienieID = @ZamowienieID);
end;
go
```

### PoliczWolneGodziny

Autor: SP, Sprawdzający: AB, SR

Zwraca liczbę wolnych roboczogodzin w danym dniu (moce przerobowe minus zaplanowana produkcja), NULL, jeśli dnia nie ma w kalendarzu mocy przerobowych.

```sql
create or alter function dbo.PoliczWolneGodziny(@Data date)
    returns decimal(10, 2)
as
begin
    declare @Dostepne int, @Zajete decimal(10, 2);

    select @Dostepne = Godziny
    from dbo.MocePrzerobowe
    where Data = @Data;

    select @Zajete = sum(ZaplanowaneGodziny)
    from dbo.vw_PlanProdukcjiHarmonogram
    where DataProdukcji = @Data;

    return @Dostepne - isnull(@Zajete, 0);
end;
go
```

### PoliczRabat

Autor: SP, Sprawdzający: AB, SR

Wylicza rabat dla nowego zamówienia: za jego wartość (do 5%) i za zamówienia klienta doręczone w ostatnim roku (do 5%).

```sql
create or alter function dbo.PoliczRabat(@KlientID int, @WartoscZamowienia decimal(12, 2))
    returns decimal(5, 2)
as
begin
    declare @Historia decimal(14, 2), @Rabat decimal(5, 2) = 0;

    select @Historia = isnull(sum(WartoscPoRabacie), 0)
    from dbo.vw_PodsumowanieZamowien
    where KlientID = @KlientID
      and StatusZamowienia = N'Doręczone'
      and DataZamowienia >= dateadd(year, -1, sysdatetime());

    if @WartoscZamowienia >= 20000
        set @Rabat += 5;
    else if @WartoscZamowienia >= 10000
        set @Rabat += 3;

    if @Historia >= 50000
        set @Rabat += 5;
    else if @Historia >= 20000
        set @Rabat += 2;

    return @Rabat;
end;
go
```

### PokazHistorieZamowien

Autor: SP, Sprawdzający: AB, SR

Zwraca historię zamówień klienta w podanym przedziale dat: status, wartość, rabat i kwotę zapłaconą.

```sql
create or alter function dbo.PokazHistorieZamowien(@KlientID int, @Od date, @Do date)
    returns table
as
return
select ZamowienieID,
       DataZamowienia,
       StatusZamowienia,
       WartoscPrzedRabatem,
       RabatProcent,
       WartoscPoRabacie,
       KwotaZaksiegowana - KwotaZwrocona as Zaplacono,
       SzacowanaDataRealizacji
from dbo.vw_PodsumowanieZamowien
where KlientID = @KlientID
  and cast(DataZamowienia as date) between @Od and @Do;
go
```

### PokazPlanProdukcji

Autor: SP, Sprawdzający: AB, SR

Zwraca plan produkcji w podanym przedziale dat, zsumowany dla każdego produktu, wraz z potrzebnymi roboczogodzinami.

```sql
create or alter function dbo.PokazPlanProdukcji(@Od date, @Do date)
    returns table
as
return
select ProduktID,
       NazwaProduktu,
       sum(IloscZaplanowana)   as IloscZaplanowana,
       sum(IloscWyprodukowana) as IloscWyprodukowana,
       sum(ZaplanowaneGodziny) as GodzinyPracy
from dbo.vw_PlanProdukcjiHarmonogram
where DataProdukcji between @Od and @Do
group by ProduktID, NazwaProduktu;
go
```

# 6. Triggery

### trg_Produkty_SprawdzCene

Autor: AB, Sprawdzający: SR

Przy dodaniu produktu lub zmianie jego ceny albo kosztu robocizny pilnuje, żeby cena sprzedaży była wyższa od kosztu produkcji.

```sql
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
```

### trg_SkladKomponenty_SprawdzCeneProduktu

Autor: AB, Sprawdzający: SR

Nie pozwala zmienić składu produktu tak, żeby koszt produkcji osiągnął lub przekroczył cenę sprzedaży.

```sql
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
```

### trg_Komponenty_SprawdzCeneProduktow

Autor: SP, Sprawdzający: SR

Nie pozwala podnieść kosztu komponentu tak, żeby koszt produkcji któregoś produktu osiągnął lub przekroczył jego cenę.

```sql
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
```

### trg_PozycjeZamowienia_ZamrozCene

Autor: SP, Sprawdzający: SR

Cena jednostkowa pozycji jest ustalana przy składaniu zamówienia i później nie można jej zmienić.

```sql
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
```

### trg_Zamowienia_HistoriaStatusu

Autor: AB, Sprawdzający: SR

Zapisuje w historii utworzenie zamówienia i każdą zmianę jego statusu wraz z datą.

```sql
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
```

### trg_Zamowienia_PrzejscieStatusu

Autor: SP, Sprawdzający: SR

Pozwala tylko na przejścia Złożone -> Opłacone -> W realizacji -> Wysłane -> Doręczone oraz na anulowanie zamówienia, dopóki nie zostało wysłane.

```sql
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
```

### trg_Platnosci_KontrolaKwoty

Autor: AB, Sprawdzający: SR

Nie pozwala, żeby suma zaksięgowanych płatności przekroczyła wartość zamówienia po rabacie.

```sql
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
```

### trg_PlanProdukcji_AktualizujMagazyn

Autor: AB, Sprawdzający: SR

Po zgłoszeniu produkcji na magazyn (pozycja planu bez zamówienia) zwiększa stan magazynowy o nowo wyprodukowane sztuki; sztuki produkowane pod zamówienie trafiają od razu do zamówienia, więc stanu nie zmieniają.

```sql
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
```

# 7. Procedury

### PrzyznajRabat

Autor: SP, Sprawdzający: SR

Pozwala kierownikowi sprzedaży ręcznie ustawić rabat dla zamówienia, dopóki ma ono status Złożone (przed płatnością). Sugerowane użycie z PoliczRabat jako argument.

```sql
create or alter procedure dbo.PrzyznajRabat
    @ZamowienieID int,
    @RabatProcent decimal(5, 2)
as
begin
    set nocount on;

    if not exists (select 1
                   from dbo.Zamowienia
                   where ZamowienieID = @ZamowienieID
                     and StatusID = 1)
        throw 50030, N'Rabat można zmienić tylko w zamówieniu o statusie Złożone.', 1;

    update dbo.Zamowienia
    set RabatProcent = @RabatProcent
    where ZamowienieID = @ZamowienieID;
end;
go
```

### DodajPlatnosc

Autor: SP, Sprawdzający: SR

Rejestruje płatność za zamówienie jedną z dostępnych metod (przelew, karta, BLIK).

```sql
create or alter procedure dbo.DodajPlatnosc
    @ZamowienieID int,
    @Kwota decimal(12, 2),
    @Metoda nvarchar(20)
as
begin
    set nocount on;

    insert into dbo.Platnosci (ZamowienieID, Kwota, MetodaPlatnosci)
    values (@ZamowienieID, @Kwota, @Metoda);
end;
go
```

### ZmienStatus

Autor: SP, Sprawdzający: SR

Zmienia status zamówienia; poprawność przejścia między statusami sprawdza trigger trg_Zamowienia_PrzejscieStatusu, anulowanie odbywa się wyłącznie przez procedurę AnulujZamowienie.

```sql
create or alter procedure dbo.ZmienStatus
    @ZamowienieID int,
    @StatusID int
as
begin
    set nocount on;

    if not exists (select 1 from dbo.Zamowienia where ZamowienieID = @ZamowienieID)
        throw 50035, N'Nie ma takiego zamówienia.', 1;

    if @StatusID = 6
        throw 50037, N'Do anulowania zamówienia służy procedura AnulujZamowienie.', 1;

    update dbo.Zamowienia
    set StatusID = @StatusID
    where ZamowienieID = @ZamowienieID;
end;
go
```

### ZaplanujProdukcje

Autor: SP, Sprawdzający: SR

Rozkłada produkcję podanej liczby sztuk na kolejne dni kalendarza tak, żeby nie przekroczyć dziennych mocy przerobowych; zwraca datę ostatniego dnia produkcji.

```sql
create or alter procedure dbo.ZaplanujProdukcje
    @ProduktID int,
    @Ilosc int,
    @ZamowienieID int = null,
    @OdDaty date,
    @DataKonca date output
as
begin
    set nocount on;

    declare @Czas decimal(5, 2), @Data date, @Wolne decimal(10, 2), @Sztuk int;

    select @Czas = CzasProdukcjiGodz
    from dbo.Produkty
    where ProduktID = @ProduktID;

    while @Ilosc > 0
    begin
        select top 1 @Data = Data,
                     @Wolne = dbo.PoliczWolneGodziny(Data)
        from dbo.MocePrzerobowe
        where Data >= @OdDaty
          and dbo.PoliczWolneGodziny(Data) >= @Czas
        order by Data;

        if @@rowcount = 0
            throw 50010, N'Brak wolnych mocy przerobowych w kalendarzu.', 1;

        set @Sztuk = floor(@Wolne / @Czas);
        if @Sztuk > @Ilosc
            set @Sztuk = @Ilosc;

        insert into dbo.PlanProdukcji (ProduktID, DataProdukcji, ZamowienieID, IloscZaplanowana)
        values (@ProduktID, @Data, @ZamowienieID, @Sztuk);

        set @Ilosc -= @Sztuk;
        set @DataKonca = @Data;
        set @OdDaty = dateadd(day, 1, @Data);
    end;
end;
go
```

### UzupelnijMagazyn

Autor: SR, Sprawdzający: SP

Dla produktów, których stan magazynowy (razem z produkcją zaplanowaną na magazyn) spadł poniżej ilości docelowej, dodaje brakujące sztuki do planu produkcji.

```sql
create or alter procedure dbo.UzupelnijMagazyn
as
begin
    set nocount on;

    declare @ProduktID int = 0, @Brak int, @Koniec date;
    declare @Jutro date = dateadd(day, 1, cast(sysdatetime() as date));

    while 1 = 1
    begin
        select top 1
            @ProduktID = p.ProduktID,
            @Brak = p.DocelowaIlosc - p.StanMagazynowy - isnull(pl.Zaplanowane, 0)
        from dbo.Produkty p
        left join (
            select ProduktID, sum(IloscZaplanowana - IloscWyprodukowana) as Zaplanowane
            from dbo.PlanProdukcji
            where ZamowienieID is null
              and CzyZrealizowane = 0
            group by ProduktID
        ) pl on pl.ProduktID = p.ProduktID
        where p.ProduktID > @ProduktID
          and p.StanMagazynowy + isnull(pl.Zaplanowane, 0) < p.DocelowaIlosc
        order by p.ProduktID;

        if @@rowcount = 0
            break;

        exec dbo.ZaplanujProdukcje @ProduktID, @Brak, null, @Jutro, @Koniec output;
    end;
end;
go
```

### PozycjeZamowieniaTyp i ZlozZamowienie

Autor: SP, Sprawdzający: SR

Składa zamówienie: zapisuje pozycje po aktualnych cenach, rezerwuje towar z magazynu, brakujące sztuki planuje do produkcji, wylicza szacowany termin i rabat; jeśli termin klienta jest niemożliwy, wycofuje zamówienie i podaje najbliższy możliwy termin.

```sql
create type dbo.PozycjeZamowieniaTyp as table
(
    ProduktID int not null primary key,
    Ilosc     int not null check (Ilosc > 0)
);
go

create or alter procedure dbo.ZlozZamowienie
    @KlientID int,
    @Region nvarchar(60),
    @Pozycje dbo.PozycjeZamowieniaTyp readonly,
    @WymaganaData date = null,
    @AkceptujPozniejszyTermin bit = 0,
    @ZamowienieID int output
as
begin
    set nocount on;
    set xact_abort on;

    if not exists (select 1 from @Pozycje)
        throw 50020, N'Zamówienie musi zawierać co najmniej jedną pozycję.', 1;

    if exists (select 1
               from @Pozycje p
               where not exists (select 1 from dbo.Produkty pr where pr.ProduktID = p.ProduktID))
        throw 50021, N'Zamówienie zawiera nieistniejący produkt.', 1;

    declare @Jutro date = dateadd(day, 1, cast(sysdatetime() as date));
    declare @Termin date = @Jutro;
    declare @ProduktID int, @Ilosc int, @ZMagazynu int, @Brak int, @KoniecProdukcji date, @Wartosc decimal(12, 2);

    begin transaction;

    insert into dbo.Zamowienia (KlientID, WymaganaDataRealizacji, SzacowanaDataRealizacji, Region)
    values (@KlientID, @WymaganaData, @Termin, @Region);

    set @ZamowienieID = scope_identity();

    insert into dbo.PozycjeZamowienia (ZamowienieID, ProduktID, Ilosc, CenaJednostkowa)
    select @ZamowienieID, p.ProduktID, p.Ilosc, pr.CenaSprzedazy
    from @Pozycje p
    inner join dbo.Produkty pr on pr.ProduktID = p.ProduktID;

    declare kursor cursor local static for
        select ProduktID, Ilosc from @Pozycje;

    open kursor;
    fetch next from kursor into @ProduktID, @Ilosc;

    while @@fetch_status = 0
    begin
        select @ZMagazynu = case when StanMagazynowy < @Ilosc then StanMagazynowy else @Ilosc end
        from dbo.Produkty with (updlock, holdlock)
        where ProduktID = @ProduktID;

        update dbo.Produkty
        set StanMagazynowy -= @ZMagazynu
        where ProduktID = @ProduktID;

        set @Brak = @Ilosc - @ZMagazynu;

        if @Brak > 0
        begin
            exec dbo.ZaplanujProdukcje @ProduktID, @Brak, @ZamowienieID, @Jutro, @KoniecProdukcji output;
            if dateadd(day, 1, @KoniecProdukcji) > @Termin
                set @Termin = dateadd(day, 1, @KoniecProdukcji);
        end;

        fetch next from kursor into @ProduktID, @Ilosc;
    end;

    close kursor;
    deallocate kursor;

    if @WymaganaData is not null and @Termin > @WymaganaData and @AkceptujPozniejszyTermin = 0
    begin
        rollback;
        declare @Komunikat nvarchar(200) = concat(
            N'Nie da się zrealizować zamówienia w wymaganym terminie. Najbliższy możliwy termin: ',
            convert(nvarchar(10), @Termin, 23));
        throw 50022, @Komunikat, 1;
    end;

    select @Wartosc = sum(Ilosc * CenaJednostkowa)
    from dbo.PozycjeZamowienia
    where ZamowienieID = @ZamowienieID;

    update dbo.Zamowienia
    set SzacowanaDataRealizacji = @Termin,
        RabatProcent = dbo.PoliczRabat(@KlientID, @Wartosc)
    where ZamowienieID = @ZamowienieID;

    commit;

    begin try
        exec dbo.UzupelnijMagazyn;
    end try
    begin catch
    end catch;
end;
go
```

### AnulujZamowienie

Autor: SP, Sprawdzający: SR

Anuluje zamówienie przed wysyłką: zwraca zarezerwowane sztuki do magazynu, przekazuje niezrealizowaną produkcję na magazyn, zapisuje karę umowną i, jeśli zamówienie było opłacone, rejestruje zwrot pomniejszony o karę.

```sql
create or alter procedure dbo.AnulujZamowienie
    @ZamowienieID int,
    @Kara decimal(12, 2) = 0
as
begin
    set nocount on;
    set xact_abort on;

    if not exists (select 1
                   from dbo.Zamowienia
                   where ZamowienieID = @ZamowienieID
                     and StatusID in (1, 2, 3))
        throw 50035, N'Zamówienie nie istnieje, zostało już wysłane albo anulowane.', 1;

    declare @Zaplacono decimal(12, 2) = dbo.PoliczSumeWplat(@ZamowienieID);

    begin transaction;

    update p
    set p.StanMagazynowy += pz.Ilosc - isnull(pl.Pozostalo, 0)
    from dbo.Produkty p
    join dbo.PozycjeZamowienia pz on pz.ProduktID = p.ProduktID
                                 and pz.ZamowienieID = @ZamowienieID
    outer apply (select sum(IloscZaplanowana - IloscWyprodukowana) as Pozostalo
                 from dbo.PlanProdukcji
                 where ZamowienieID = @ZamowienieID
                   and ProduktID = p.ProduktID
                   and CzyZrealizowane = 0) pl;

    update dbo.PlanProdukcji
    set ZamowienieID = null
    where ZamowienieID = @ZamowienieID
      and CzyZrealizowane = 0;

    update dbo.Zamowienia
    set StatusID = 6,
        KwotaKaryLubZaliczki = @Kara
    where ZamowienieID = @ZamowienieID;

    if @Zaplacono > @Kara
        insert into dbo.Platnosci (ZamowienieID, Kwota, MetodaPlatnosci, StatusPlatnosci)
        select top 1 @ZamowienieID, @Zaplacono - @Kara, MetodaPlatnosci, N'Zwrocona'
        from dbo.Platnosci
        where ZamowienieID = @ZamowienieID
          and StatusPlatnosci = N'Zaksiegowana'
        order by DataPlatnosci desc;

    commit;
end;
go
```

### ZglosProdukcje

Autor: SP, Sprawdzający: SR

Zgłasza wykonanie pozycji planu produkcji (sztuki dobre i odrzucone), a brakujące sztuki planuje ponownie i w razie potrzeby przesuwa szacowany termin zamówienia; stan magazynu aktualizuje trigger trg_PlanProdukcji_AktualizujMagazyn.

```sql
create or alter procedure dbo.ZglosProdukcje
    @PlanID int,
    @IloscDobra int,
    @IloscOdrzucona int = 0
as
begin
    set nocount on;
    set xact_abort on;

    declare @ProduktID int, @ZamowienieID int, @Data date, @Brak int, @Start date, @NowyKoniec date;

    select @ProduktID = ProduktID,
           @ZamowienieID = ZamowienieID,
           @Data = DataProdukcji,
           @Brak = IloscZaplanowana - IloscWyprodukowana - @IloscDobra
    from dbo.PlanProdukcji
    where PlanID = @PlanID
      and CzyZrealizowane = 0;

    if @@rowcount = 0
        throw 50040, N'Nie znaleziono niezrealizowanej pozycji planu.', 1;

    if @IloscDobra < 0 or @IloscOdrzucona < 0 or @Brak < 0
        throw 50041, N'Nieprawidłowa liczba sztuk.', 1;

    begin transaction;

    update dbo.PlanProdukcji
    set IloscWyprodukowana += @IloscDobra,
        IloscOdrzucona += @IloscOdrzucona,
        CzyZrealizowane = 1
    where PlanID = @PlanID;

    if @Brak > 0
    begin
        set @Start = dateadd(day, 1, greatest(@Data, cast(sysdatetime() as date)));

        exec dbo.ZaplanujProdukcje @ProduktID, @Brak, @ZamowienieID, @Start, @NowyKoniec output;

        update dbo.Zamowienia
        set SzacowanaDataRealizacji = dateadd(day, 1, @NowyKoniec)
        where ZamowienieID = @ZamowienieID
          and SzacowanaDataRealizacji <= @NowyKoniec;
    end;

    commit;
end;
go
```

# 8. Generowanie danych testowych

Szkielet wygenerowany za pomocą Google Gemini Plus, poprawiony ręcznie z pomocą Claude. Skrypt uruchamiać po procedurach (korzysta z dbo.ZaplanujProdukcje), a przed triggerami.

```sql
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
```
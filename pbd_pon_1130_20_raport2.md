---

# Podstawy baz danych


dzień i godz zajęć: pn 11:15 

nr zespołu: 20

**Autorzy:** 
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

Diagram alternatywny

![[diagram2.png]]

# 3. Opis tabel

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

**Więzy integralności na poziomie tabeli:**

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
```

| Nazwa atrybutu | Typ          | Opis/Uwagi                                                                    |
| :------------- | :----------- | :---------------------------------------------------------------------------- |
| StatusID       | INT          | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator statusu.     |
| NazwaStatusu   | NVARCHAR(30) | NOT NULL , UNIQUE ( UQ_StatusyZam_Nazwa ). Nazwa etapu realizacji zamówienia. |

### Moce przerobowe

Przechowuje informacje na temat dostępnych roboczonogodzin w poszczególnych dniach

```sql
CREATE TABLE MocePrzerobowe
(
    Data    DATE
        CONSTRAINT PK_MocePrzerobowe PRIMARY KEY,
    Godziny INT           NOT NULL
        CONSTRAINT CK_Moce_Godziny CHECK (Godziny >= 0),
    Uwagi   NVARCHAR(100) NULL
);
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
```

| Nazwa atrybutu | Typ | Opis/Uwagi                                                                                             |
| :------------- | :-- | :----------------------------------------------------------------------------------------------------- |
| ProduktID      | INT | PK (złożony), FK - Produkty(ProduktID) ( ON DELETE CASCADE ), NOT NULL . Identyfikator produktu.       |
| KomponentID    | INT | PK (złożony), FK - Komponenty(KomponentID) , NOT NULL . Identyfikator użytego komponentu.              |
| IloscPotrzebna | INT | NOT NULL , CHECK ( > 0 ). Liczba sztuk/jednostek danego komponentu potrzebna na jedną sztukę produktu. |

**Więzy integralności na poziomie tabeli:**

- PK_SkladProduktu (ProduktID, KomponentID) – złożony klucz główny zapobiega zduplikowaniu tego samego komponentu w recepturze jednego produktu.

### Zamówienia

Przechowuje informacje o historycznych i bieżących zamówieniach, wskazuje na tabelę z dokładną treścią zamówienia.

```sql
CREATE TABLE Zamowienia
(
    ZamowienieID            INT IDENTITY (1,1)
        CONSTRAINT PK_Zamowienia PRIMARY KEY,
    KlientID                INT           NOT NULL
        CONSTRAINT FK_Zamowienia_Klienci REFERENCES Klienci (KlientID),
    DataZamowienia          DATETIME2     NOT NULL
        CONSTRAINT DF_Zamowienia_Data DEFAULT SYSDATETIME(),
    WymaganaDataRealizacji  DATE          NULL,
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
```

| Nazwa atrybutu          | Typ          | Opis/Uwagi                                                                                          |
| :---------------------- | :----------- | :-------------------------------------------------------------------------------------------------- |
| ZamowienieID            | INT          | PK, IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator zamówienia.                        |
| KlientID                | INT          | FK - Klienci(KlientID) , NOT NULL . Klient składający zamówienie.                                   |
| DataZamowienia          | DATETIME2    | NOT NULL , DEFAULT SYSDATETIME() . Data i godzina utworzenia zamówienia.                            |
| WymaganaDataRealizacji  | DATE         | NULL . Termin oczekiwany przez klienta; NULL oznacza zamówienie w trybie „jak najszybciej” (ASAP).  |
| SzacowanaDataRealizacji | DATE         | NOT NULL . Szacowany termin realizacji wynikający ze stanu magazynu i dostępnych mocy przerobowych. |
| StatusID                | INT          | FK - StatusyZam(StatusID) , NOT NULL , DEFAULT 1 . Aktualny status zamówienia.                      |
| RabatProcent            | DECIMAL(5,2) | NOT NULL , DEFAULT 0 , CHECK ( BETWEEN 0 AND 100 ). Procentowy rabat przyznany do zamówienia.       |
| Region                  | NVARCHAR(60) | NOT NULL . Region docelowy zamówienia.                                                              |

**Więzy integralności na poziomie tabeli:**

- CK_Zamowienia_Daty – jeśli klient wskazał wymaganą datę realizacji, nie może być ona wcześniejsza niż dzień złożenia zamówienia.

### Pozycje zamówienia

Przechowuje informacje o produktach obejmmowanych przez zamówienie.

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
```

| Nazwa atrybutu  | Typ           | Opis/Uwagi                                                                                                                            |
| :-------------- | :------------ | :------------------------------------------------------------------------------------------------------------------------------------ |
| ZamowienieID    | INT           | PK (złożony), FK - Zamowienia(ZamowienieID) ( ON DELETE CASCADE ), NOT NULL . Identyfikator zamówienia.                               |
| ProduktID       | INT           | PK (złożony), FK - Produkty(ProduktID) , NOT NULL . Identyfikator zamawianego produktu.                                               |
| Ilosc           | INT           | NOT NULL , CHECK ( > 0 ). Liczba zamówionych sztuk.                                                                                   |
| CenaJednostkowa | DECIMAL(10,2) | NOT NULL , CHECK ( > 0 ). Cena jednostkowa zamrożona w momencie złożenia zamówienia (chroni dane historyczne przed zmianami cennika). |

**Więzy integralności na poziomie tabeli:**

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
    CzyZrealizowane    BIT  NOT NULL
        CONSTRAINT DF_Plan_Zrealizowane DEFAULT 0
);
```

| Nazwa atrybutu     | Typ  | Opis/Uwagi                                                                                                                                       |
| :----------------- | :--- | :----------------------------------------------------------------------------------------------------------------------------------------------- |
| PlanID             | INT  | PK IDENTITY(1,1) ( NOT NULL , unikalny). Unikalny identyfikator pozycji planu produkcji.                                                         |
| ProduktID          | INT  | FK - Produkty(ProduktID) , NOT NULL . Produkt zaplanowany do wytworzenia.                                                                        |
| DataProdukcji      | DATE | FK - MocePrzerobowe(Data) , NOT NULL . Dzień, na który zaplanowano produkcję (musi istnieć w kalendarzu mocy przerobowych).                      |
| ZamowienieID       | INT  | FK - Zamowienia(ZamowienieID) , NULL . Powiązane zamówienie; wartość NULL oznacza produkcję na uzupełnienie stanu minimalnego ( DocelowaIlosc ). |
| IloscZaplanowana   | INT  | NOT NULL , CHECK ( > 0 ). Liczba sztuk zaplanowana do wyprodukowania w danym dniu.                                                               |
| IloscWyprodukowana | INT  | NOT NULL , DEFAULT 0 , CHECK ( >= 0 ). Rzeczywista liczba sztuk wyprodukowana po zakończeniu zmiany.                                             |
| CzyZrealizowane    | BIT  | NOT NULL , DEFAULT 0 . Flaga określająca zakończenie pozycji planu ( 0 – w planie, 1 – zrealizowane).                                            |

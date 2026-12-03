---

# Podstawy baz danych


dzień i godz zajęć: pn 11:15 

nr zespołu: 20

**Autorzy:** 
- Sebastian Rogóż
- Szymon Piechnik
- Alan Bieszczad 

[link do repozytorium git](https://github.com/ZelmerMeteor/PBD26-PN1130-20.git)

---

# 1. Wymagania i funkcje systemu

### Dziedzina:

- klienci: osoby prywatne, firmy
- pracownicy:
  - kierownicy produkcji
  - magazynierzy
  - monterzy
  - kierownicy
  - sprzedaży
- produkty:
  - materiał
  - ilość
  - koszt produkcji
  - czas produkcji
  - stan na magazynie
- zamówienia:
  - Klient
  - status
  - produkt
  - ilość
  - koszt zamówienia
  - data zamówienia
  - region do którego zamówiono
  - firma kurierska

### Role:

- kierownicy produkcji: planowanie produkcji, zgłaszanie problemów produkcji, szacowanie czasu produkcji i możliwości przerobowych produkcji

- magazynierzy: zarządzanie stanem magazynu, rejestrowanie przyjętych komponentów i gotowych produktów i zgłaszanie ich wydania.

- monterzy: pobieranie przydzielonych komponentów, wytwarzanie mebli, zgłaszanie przełożonemu kierownikowi problemów (wadliwych/uszkodzonych komponentów), kontrola jakości, ewentualne odrzucanie wadliwych produktów

- kierownicy sprzedaży: kontakt z klientami, odbieranie zamówień, konsultacja możliwości przerobowych firmy, szacowanie czasu realizacji zamówienia, przekazywanie zamówień kierownikom produkcji, dostosowywanie rabatów dla zamówień, zlecanie dostawy firmom kurierskim

### Funkcje:

#### Sprzedaż/obsługa zamówień:

- system przechowuje historię zamówień klienta
- automatyczne przyznawanie rabatu na podstawie łącznej wartości wcześniejszych zamówień
- zmiana statusu zamówienia,
- automatyczna rezerwacja produktów z magazynu po złożeniu zamówienia,
- szacowanie terminu realizacji zamówień na podstawie stanu magazynu i mocy przerobowych,
- jeśli nie da się wyprodukować towaru w terminie podanym przez klienta to zamówienie jest odrzucane
- ręczne przyznanie rabatu do zamówienia przez kierownika sprzedaży,
- zwrot zarezerwowanych produktów do magazynu w przypadku anulowania zamówienia

#### Produkcja

- przydzielanie zadań monterom
- zgłoszenie zakończenia produkcji (stan magazynu rośnie),
- odrzucanie wadliwych produktów i zgłaszanie uszkodzonych komponentów
- planowanie produkcji z uwzględnieniem mocy przerobowych (ile da się wyprodukować w jednostce czasu),
- jeśli produktu brakuje w magazynie to system automatycznie dodaje go do planu produkcji

#### Magazyn:

- śledzenie bieżących stanów wyprodukowanych produktów i komponentów,
- automatyczna aktualizacja stanu po realizacji zamówienia,
- podgląd produktów zaplanowanych do produkcji,
- przyjęcie dostawy komponentów i ich wydanie do produkcji,

#### Wysyłka:

- przypisanie zamówienia do firmy kurierskiej
- zapisanie adresu dostawy i regionu, do którego idzie zamówienie
- rejestrowanie numeru przesyłki i daty nadania
- wysyłka możliwa dopiero gdy zamówienie jest opłacone i wszystkie produkty są w magazynie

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
- Klient zgłasza się do firmy z problemem - zgubiona przesyłka. Kierownik sprzedaży wyszukuje jego zamówienie i sprawdza status zamówienia - jeśli została wysłana, to kontaktuje się z firmą kurierską.
- Klient chce zrobić duże zamówienie dla swojej firmy - w zależności od kosztu zamówienia oraz jego historii zamówień, naliczany jest mu rabat. System rezerwuje produkty, które klient uwzględnił w zamówieniu i ewentualnie zleca produkcję aktualnie niedostępnych.
- Podczas pracy monter zauważa że otrzymana część biurka ma defekt produkcyjny i nie nadaje się do instalacji, melduje ten brak kierownikowi, który dodaje to zdarzenie w systemie i zamawia dodatkowy egzemplarz części z magazynu, brakująca część jest dodawana do planu produkcji podzespołów
- W trakcie kontroli jakości okazuje się, że monter źle wykonał zadanie i wykonany mebel nie nadaje się do sprzedaży. Kierownik zgłasza konieczność wyprodukowania jeszcze jednego egzemplarza, jeżeli nie ma marginesu czasu, opóźnienie jest rejestrowane i komunikowane klientowi.
- Klient z powodu złej sytuacji finansowej wycofuje się z zamówienia. Wyprodukowane meble zostają w magazynie i są przeznaczane na rzecz innych zamówień. Od klienta pobierana jest umówiona kara za anulowanie/zatrzymywana jest zaliczka. Status zamówienia jest aktualizowany na anulowany.


### Kwestie do doprecyzowania:
- Źródło komponentów mebli, czy są kupowane z zewnątrz, czy produkowane przez firmę
- Jak rozwiązać kwestię rezygnacji z zamówienia. Zaliczki czy kary za odstąpienie.
- Do kogo/czego są przypisywane błędy produkcji. Konkretny pracownik, zmiana.
- Jak obliczana jest dostawa.
- Na jakiej zasadzie przyjmowane są zamówienia.
- Zamówienia są przyjmowane i realizowane liniowo, jeżeli czas realizacji zamówienia A najpierw uniemożliwi wykonanie zlecenia B, zostaje ono odrzucone. 
- W przypadku gdy klient A ustanowi datę odbioru na odległy punkt w przyszłości, zamówienie klienta B o krótszym terminie przesuwa realizację zamówienia klienta A jeżeli przez nie, nie byłaby możliwa realizacja zamówienia B w terminie.
- Czy uwzględniamy w ogóle zdarzenie wadliwego produktu

### Schemat bazy danych
- kod DDL
```sql
CREATE TABLE Klienci (
    KlientID INT IDENTITY(1,1) CONSTRAINT PK_Klienci PRIMARY KEY,
    TypKlienta NVARCHAR(20) NOT NULL
        CONSTRAINT CK_Klienci_Typ CHECK (TypKlienta IN (N'Osoba prywatna', N'Firma')),
    Nazwa NVARCHAR(150) NOT NULL,
    NIP VARCHAR(15) NULL,
    Email NVARCHAR(120) NOT NULL CONSTRAINT UQ_Klienci_Email UNIQUE,
    Telefon VARCHAR(20) NOT NULL,
    Adres NVARCHAR(150) NOT NULL,
    Miasto NVARCHAR(80) NOT NULL,
    CONSTRAINT CK_Klienci_NIP CHECK (
        (TypKlienta = N'Osoba prywatna' AND NIP IS NULL)
        OR
        (TypKlienta = N'Firma' AND NIP IS NOT NULL)
    )
);

CREATE TABLE KategorieProduktow (
    KategoriaID INT IDENTITY(1,1) CONSTRAINT PK_KategorieProduktow PRIMARY KEY,
    NazwaKategorii NVARCHAR(80) NOT NULL CONSTRAINT UQ_Kategorie_Nazwa UNIQUE
);

CREATE TABLE Produkty (
    ProduktID INT IDENTITY(1,1) CONSTRAINT PK_Produkty PRIMARY KEY,
    KategoriaID INT NOT NULL
        CONSTRAINT FK_Produkty_Kategorie REFERENCES KategorieProduktow(KategoriaID),
    Nazwa NVARCHAR(120) NOT NULL CONSTRAINT UQ_Produkty_Nazwa UNIQUE,
    CenaSprzedazy DECIMAL(10,2) NOT NULL CONSTRAINT CK_Produkty_Cena CHECK (CenaSprzedazy > 0),
    CzasProdukcjiGodz DECIMAL(5,2) NOT NULL CONSTRAINT CK_Produkty_Czas CHECK (CzasProdukcjiGodz > 0),
    KosztRobocizny DECIMAL(10,2) NOT NULL CONSTRAINT CK_Produkty_Robocizna CHECK (KosztRobocizny >= 0),
    StanMagazynowy INT NOT NULL CONSTRAINT DF_Produkty_Stan DEFAULT 0
        CONSTRAINT CK_Produkty_Stan CHECK (StanMagazynowy >= 0),
    IloscZarezerwowana INT NOT NULL CONSTRAINT DF_Produkty_Rez DEFAULT 0
        CONSTRAINT CK_Produkty_Rez CHECK (IloscZarezerwowana >= 0),
    CONSTRAINT CK_Produkty_RezerwacjaVsStan CHECK (IloscZarezerwowana <= StanMagazynowy)
);

CREATE TABLE Komponenty (
    KomponentID INT IDENTITY(1,1) CONSTRAINT PK_Komponenty PRIMARY KEY,
    Nazwa NVARCHAR(120) NOT NULL CONSTRAINT UQ_Komponenty_Nazwa UNIQUE,
    TypMaterialu NVARCHAR(30) NOT NULL
        CONSTRAINT CK_Komponenty_Typ CHECK (TypMaterialu IN (N'Metal', N'Tworzywo', N'Element łączący')),
    KosztJednostkowy DECIMAL(10,2) NOT NULL CONSTRAINT CK_Komponenty_Koszt CHECK (KosztJednostkowy >= 0),
    StanMagazynowy INT NOT NULL CONSTRAINT DF_Komponenty_Stan DEFAULT 0
        CONSTRAINT CK_Komponenty_Stan CHECK (StanMagazynowy >= 0)
);

CREATE TABLE SkladProduktu (
    ProduktID INT NOT NULL
        CONSTRAINT FK_Sklad_Produkty REFERENCES Produkty(ProduktID) ON DELETE CASCADE,
    KomponentID INT NOT NULL
        CONSTRAINT FK_Sklad_Komponenty REFERENCES Komponenty(KomponentID),
    IloscPotrzebna INT NOT NULL CONSTRAINT CK_Sklad_Ilosc CHECK (IloscPotrzebna > 0),
    CONSTRAINT PK_SkladProduktu PRIMARY KEY (ProduktID, KomponentID)
);

CREATE TABLE Zamowienia (
    ZamowienieID INT IDENTITY(1,1) CONSTRAINT PK_Zamowienia PRIMARY KEY,
    KlientID INT NOT NULL
        CONSTRAINT FK_Zamowienia_Klienci REFERENCES Klienci(KlientID),
    DataZamowienia DATETIME2 NOT NULL CONSTRAINT DF_Zamowienia_Data DEFAULT SYSDATETIME(),
    WymaganaDataRealizacji DATE NOT NULL,
    SzacowanaDataRealizacji DATE NOT NULL,
    Status NVARCHAR(20) NOT NULL CONSTRAINT DF_Zamowienia_Status DEFAULT N'Zlozone'
        CONSTRAINT CK_Zamowienia_Status CHECK (
            Status IN (N'Zlozone', N'Oplacone', N'W realizacji', N'Wyslane', N'Doreczone', N'Anulowane')
        ),
    RabatProcent DECIMAL(5,2) NOT NULL CONSTRAINT DF_Zamowienia_Rabat DEFAULT 0
        CONSTRAINT CK_Zamowienia_Rabat CHECK (RabatProcent BETWEEN 0 AND 100),
    KwotaKoncowa DECIMAL(12,2) NOT NULL CONSTRAINT CK_Zamowienia_Kwota CHECK (KwotaKoncowa >= 0),
    AdresDostawy NVARCHAR(150) NOT NULL,
    Region NVARCHAR(60) NOT NULL,
    FirmaKurierska NVARCHAR(60) NULL,
    NumerPrzesylki VARCHAR(60) NULL,
    CONSTRAINT CK_Zamowienia_Daty CHECK (WymaganaDataRealizacji >= CAST(DataZamowienia AS DATE))
);

CREATE TABLE PozycjeZamowienia (
    ZamowienieID INT NOT NULL
        CONSTRAINT FK_Pozycje_Zamowienia REFERENCES Zamowienia(ZamowienieID) ON DELETE CASCADE,
    ProduktID INT NOT NULL
        CONSTRAINT FK_Pozycje_Produkty REFERENCES Produkty(ProduktID),
    Ilosc INT NOT NULL CONSTRAINT CK_Pozycje_Ilosc CHECK (Ilosc > 0),
    CenaJednostkowa DECIMAL(10,2) NOT NULL CONSTRAINT CK_Pozycje_Cena CHECK (CenaJednostkowa > 0),
    CONSTRAINT PK_PozycjeZamowienia PRIMARY KEY (ZamowienieID, ProduktID)
);

CREATE TABLE Platnosci (
    PlatnoscID INT IDENTITY(1,1) CONSTRAINT PK_Platnosci PRIMARY KEY,
    ZamowienieID INT NOT NULL
        CONSTRAINT FK_Platnosci_Zamowienia REFERENCES Zamowienia(ZamowienieID),
    Kwota DECIMAL(12,2) NOT NULL CONSTRAINT CK_Platnosci_Kwota CHECK (Kwota > 0),
    MetodaPlatnosci NVARCHAR(20) NOT NULL
        CONSTRAINT CK_Platnosci_Metoda CHECK (MetodaPlatnosci IN (N'Przelew', N'Karta', N'BLIK')),
    StatusPlatnosci NVARCHAR(20) NOT NULL CONSTRAINT DF_Platnosci_Status DEFAULT N'Zaksiegowana'
        CONSTRAINT CK_Platnosci_Status CHECK (StatusPlatnosci IN (N'Zaksiegowana', N'Zwrocona')),
    DataPlatnosci DATETIME2 NOT NULL CONSTRAINT DF_Platnosci_Data DEFAULT SYSDATETIME()
);

CREATE TABLE ZleceniaProdukcyjne (
    ZlecenieID INT IDENTITY(1,1) CONSTRAINT PK_ZleceniaProdukcyjne PRIMARY KEY,
    ProduktID INT NOT NULL
        CONSTRAINT FK_Zlecenia_Produkty REFERENCES Produkty(ProduktID),
    ZamowienieID INT NULL
        CONSTRAINT FK_Zlecenia_Zamowienia REFERENCES Zamowienia(ZamowienieID),
    Ilosc INT NOT NULL CONSTRAINT CK_Zlecenia_Ilosc CHECK (Ilosc > 0),
    DataStartu DATE NOT NULL,
    DataZakonczenia DATE NOT NULL,
    Status NVARCHAR(20) NOT NULL CONSTRAINT DF_Zlecenia_Status DEFAULT N'Zaplanowane'
        CONSTRAINT CK_Zlecenia_Status CHECK (
            Status IN (N'Zaplanowane', N'W trakcie', N'Zakonczone', N'Anulowane')
        ),
    CONSTRAINT CK_Zlecenia_Daty CHECK (DataZakonczenia >= DataStartu)
); 
```

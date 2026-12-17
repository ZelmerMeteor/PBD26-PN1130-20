use ProjektPBD_dev;
go

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Pozwala kierownikowi sprzedaży ręcznie ustawić rabat dla zamówienia, dopóki ma ono status Złożone (przed płatnością).
-- Sugerowane użycie z PoliczRabat jako argument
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

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Rejestruje płatność za zamówienie jedną z dostępnych metod (przelew, karta, BLIK).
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

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Zmienia status zamówienia; poprawność przejścia między statusami sprawdza trigger trg_Zamowienia_PrzejscieStatusu,
-- anulowanie odbywa się wyłącznie przez procedurę AnulujZamowienie.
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

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Rozkłada produkcję podanej liczby sztuk na kolejne dni kalendarza tak, żeby nie przekroczyć dziennych mocy przerobowych;
-- zwraca datę ostatniego dnia produkcji.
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

-- Autor: Sebastian Rogoż, Sprawdzający: Szymon Piechnik
-- Dla produktów, których stan magazynowy (razem z produkcją zaplanowaną na magazyn) spadł poniżej ilości docelowej,
-- dodaje brakujące sztuki do planu produkcji.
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

create type dbo.PozycjeZamowieniaTyp as table
(
    ProduktID int not null primary key,
    Ilosc     int not null check (Ilosc > 0)
);
go

--todo
-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Składa zamówienie: zapisuje pozycje po aktualnych cenach, rezerwuje towar z magazynu, brakujące sztuki planuje do produkcji,
-- wylicza szacowany termin i rabat; jeśli termin klienta jest niemożliwy, wycofuje zamówienie i podaje najbliższy możliwy termin.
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

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Anuluje zamówienie przed wysyłką: zwraca zarezerwowane sztuki do magazynu, przekazuje niezrealizowaną produkcję na magazyn,
-- zapisuje karę umowną i, jeśli zamówienie było opłacone, rejestruje zwrot pomniejszony o karę.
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

-- Autor: Szymon Piechnik, Sprawdzający: Sebastian Rogóż
-- Zgłasza wykonanie pozycji planu produkcji (sztuki dobre i odrzucone), a brakujące sztuki planuje ponownie
-- i w razie potrzeby przesuwa szacowany termin zamówienia; stan magazynu aktualizuje trigger trg_PlanProdukcji_AktualizujMagazyn.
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
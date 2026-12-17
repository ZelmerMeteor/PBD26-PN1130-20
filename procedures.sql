USE ProjektPBD_dev;
GO

-- autor SP, sprawdzajacy
-- ta procedura pozwala kierownikowi sprzedazy recznie ustawic rabat dla zmowienia, dopoki zamowienie ma status Zlozone (przd platnoscia)
create or alter procedure dbo.PrzyznajRabat @ZamowienieID int, @RabatProcent decimal(5, 2)
as
begin
    set nocount on;
    if not exists (select 1
    from dbo.Zamowienia
    where ZamowienieID = @ZamowienieID and StatusID = 1)
    throw 50030, N'Rabat można zmienić tylko w zamówieniu o statusie Złożone.', 1;
    update dbo.Zamowienia
    set RabatProcent = @RabatProcent
    where ZamowienieID = @ZamowienieID;
end;
go


-- autor Sp, sprawdzajacy
--ta procedura rejestruje platnosc za zamowienie jedna z dostepnych metod (przelew, karta, BLIK)
create or alter procedure dbo.DodajPlatnosc @ZamowienieID int, @Kwota decimal(12, 2), @Metoda nvarchar(20)
as
begin
    set nocount on;
    insert into dbo.Platnosci (ZamowienieID, Kwota, MetodaPlatnosci)
    values (@ZamowienieID, @Kwota, @Metoda);
end;
go

-- autor SP, sprwadzajacy
--ta procedura zmienia status zamowienia, poprawnosc przejscia miedzy statusami sprawdza trigger
create or alter procedure dbo.ZmienStatus @ZamowienieID int, @StatusID int
as
begin
    set nocount on;
    if not exists (select 1 from dbo.Zamowienia where ZamowienieID = @ZamowienieID)
    throw 50035, N'Nie ma takiego zamówienia.', 1;
    update dbo.Zamowienia
    set StatusID = @StatusID
    where ZamowienieID = @ZamowienieID;
end;
go



--autor SP, sprwadzajacy
--ta procedura rozklada produkcje podej liczby sztuk na kolejne dni kalendarza, tak zeby nie przekroczyc dziennych mocy przerobowych, zwraca date ostatniego dnia produkcji
create or alter procedure dbo.ZaplanujProdukcje @ProduktID int, @Ilosc int, @ZamowienieID int = null, @OdDaty date, @DataKonca date output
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
            where Data >= @OdDaty and dbo.PoliczWolneGodziny(Data) >= @Czas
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

--autor SP, sprwadzajacy
--ta procedura dla produktow, ktorych stan magazynowy (razem z pordukcja zaplanowana na magazyn) spadl ponizej ilosci docelowej, dodaje brakujace sztuki do planu produkcji
create or alter procedure dbo.UzupelnijMagazyn
as
begin
    set nocount on;
    declare @ProduktID int, @Brak int, @Koniec date;
    declare @Jutro date = dateadd(day, 1, cast(sysdatetime() as date));
    declare kursor cursor local static for
    select p.ProduktID,
    p.DocelowaIlosc - p.StanMagazynowy - isnull(pl.Zaplanowane, 0)
    from dbo.Produkty p
    outer apply (select sum(IloscZaplanowana - IloscWyprodukowana) as Zaplanowane
    from dbo.PlanProdukcji
    where ProduktID = p.ProduktID and ZamowienieID is null and CzyZrealizowane = 0) pl
    where p.StanMagazynowy + isnull(pl.Zaplanowane, 0) < p.DocelowaIlosc;
    open kursor;
    fetch next from kursor into @ProduktID, @Brak;
    while @@fetch_status = 0
    begin
        exec dbo.ZaplanujProdukcje @ProduktID, @Brak, null, @Jutro, @Koniec output;
        fetch next from kursor into @ProduktID, @Brak;
    end;
    close kursor;
    deallocate kursor;
end;
go



-- autor SP, sprwadzajacy
-- ta procedura sklada zamowienie: zapisuje pozycje po aktualnych cenach, rezerwuje towar z magazynu, brakujace sztuki planuje do produkcji, wylicza szacowany termin i rabat, jesli termin klienta jest niemozliwy, wycofuje zamowienie i podaje najblizszy mozliwy termin
create or alter procedure dbo.ZlozZamowienie @KlientID int, @Region nvarchar(60), @Pozycje dbo.PozycjeZamowieniaTyp readonly,
@WymaganaData date = null, @AkceptujPozniejszyTermin bit = 0, @ZamowienieID int output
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



--autor SP, spradzajacy
--ta procedura anuluje zamowienie, jesli bylo oplacone, rejestruje zwrot pieniedzy pomniejszony o kare umowna
create or alter procedure dbo.AnulujZamowienie @ZamowienieID int, @Kara decimal(12, 2) = 0
as
begin
    set nocount on;
    set xact_abort on;
    if not exists (select 1 from dbo.Zamowienia where ZamowienieID = @ZamowienieID)
    throw 50035, N'Nie ma takiego zamówienia.', 1;
    declare @Zaplacono decimal(12, 2) = dbo.PoliczSumeWplat(@ZamowienieID);
    begin transaction;
    update dbo.Zamowienia
    set StatusID = 6
    where ZamowienieID = @ZamowienieID;
    if @Zaplacono > @Kara
    insert into dbo.Platnosci (ZamowienieID, Kwota, MetodaPlatnosci, StatusPlatnosci)
    select top 1 @ZamowienieID, @Zaplacono - @Kara, MetodaPlatnosci, N'Zwrocona'
    from dbo.Platnosci
    where ZamowienieID = @ZamowienieID and StatusPlatnosci = N'Zaksiegowana'
    order by DataPlatnosci desc;
    commit;
end;
go


--autor SP, sprwadzajacy
--ta procedura zglasza wykonanie produkcji (sztuki dobre i odrzucone), uzupelnia magazyn i planuje braki
create or alter procedure dbo.ZglosProdukcje @PlanID int, @IloscDobra int, @IloscOdrzucona int = 0
as
begin
    set nocount on;
    set xact_abort on;
    declare @ProduktID int, @ZamowienieID int, @Data date, @Brak int, @Start date, @NowyKoniec date;
    select @ProduktID = ProduktID, @ZamowienieID = ZamowienieID, @Data = DataProdukcji, @Brak = IloscZaplanowana - IloscWyprodukowana - @IloscDobra
    from dbo.PlanProdukcji
    where PlanID = @PlanID and CzyZrealizowane = 0;
    if @@rowcount = 0
    throw 50040, N'Nie znaleziono niezrealizowanej pozycji planu.', 1;
    if @IloscDobra < 0 or @IloscOdrzucona < 0 or @Brak < 0
    throw 50041, N'Nieprawidłowa liczba sztuk.', 1;
    begin transaction;
    update dbo.PlanProdukcji
    set IloscWyprodukowana += @IloscDobra, IloscOdrzucona += @IloscOdrzucona, CzyZrealizowane = 1
    where PlanID = @PlanID;
    if @ZamowienieID is null
    update dbo.Produkty
    set StanMagazynowy += @IloscDobra
    where ProduktID = @ProduktID;
    if @Brak > 0
    begin
        set @Start = dateadd(day, 1, greatest(@Data, cast(sysdatetime() as date)));
        exec dbo.ZaplanujProdukcje @ProduktID, @Brak, @ZamowienieID, @Start, @NowyKoniec output;
        update dbo.Zamowienia
        set SzacowanaDataRealizacji = dateadd(day, 1, @NowyKoniec)
        where ZamowienieID = @ZamowienieID and SzacowanaDataRealizacji <= @NowyKoniec;
    end;
    commit;
end;
go


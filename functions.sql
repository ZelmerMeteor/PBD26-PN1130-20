USE ProjektPBD_dev;
GO

-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca koszt wyprodukowania jednej sztuki produktu (na podstawie widoku vw_KosztyProduktow).
create or alter function dbo.PoliczKosztProduktu(@ProduktID int)
    returns decimal(12, 2)
as
begin
    return (select KosztCalkowity
            from dbo.vw_KosztyProduktow
            where ProduktID = @ProduktID);
end;
go

-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca wartość zamówienia po uwzględnieniu rabatu (na podstawie widoku vw_PodsumowanieZamowien).
create or alter function dbo.PoliczWartoscZamowienia(@ZamowienieID int)
    returns decimal(12, 2)
as
begin
    return (select WartoscPoRabacie
            from dbo.vw_PodsumowanieZamowien
            where ZamowienieID = @ZamowienieID);
end;
go

-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca sumę wpłat za zamówienie pomniejszoną o zwroty (na podstawie widoku vw_PodsumowanieZamowien).
create or alter function dbo.PoliczSumeWplat(@ZamowienieID int)
    returns decimal(12, 2)
as
begin
    return (select KwotaZaksiegowana - KwotaZwrocona
            from dbo.vw_PodsumowanieZamowien
            where ZamowienieID = @ZamowienieID);
end;
go
-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca liczbę wolnych roboczogodzin w danym dniu (moce przerobowe minus zaplanowana produkcja),
-- NULL, jeśli dnia nie ma w kalendarzu mocy przerobowych.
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

-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Wylicza rabat dla nowego zamówienia: za jego wartość (do 5%) i za zamówienia klienta doręczone w ostatnim roku (do 5%).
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
-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca historię zamówień klienta w podanym przedziale dat: status, wartość, rabat i kwotę zapłaconą.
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

-- Autor: Szymon Piechnik, Sprawdzający: Alan Bieszczad, Sebastian Rogóż
-- Zwraca plan produkcji w podanym przedziale dat, zsumowany dla każdego produktu, wraz z potrzebnymi roboczogodzinami.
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
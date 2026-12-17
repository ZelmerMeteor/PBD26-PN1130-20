-- autor: SP, sprawdzajacy:
--ta funkcja zwraca ksozt wyprodukowania jednej sztuki produktu (robocizna + suma kosztow komponentow ze skladu
Create or alter function dbo.PoliczKosztProduktu(@ProduktID int)
    returns decimal(12, 2)
as
begin
    declare @Robocizna decimal(10,2), @Materialy decimal(12,2)
    select @Robocizna = KosztRobocizny
    From Produkty
    where ProduktID = @ProduktID;
    select @Materialy = sum(s.IloscPotrzebna * k.KosztJednostkowy)
    from SkladProduktu s
    inner join Komponenty k on k.KomponentID = s.KomponentID
    where s.ProduktID = @ProduktID
    return  @Robocizna + isnull(@Materialy, 0);

end;
GO

--autor: SP, sprawdzajacy:
--ta funkcja zwraca wartosc zamoweinia ( suma pozycji : ilsoc * cena ) po uwzgledneiniu rabatu
create or alter function dbo.PoliczWartoscZamowienia(@ZamowienieID int)
    returns decimal(12,2)
as
begin
    declare @Rabat Decimal(5,2), @Suma decimal(12,2);
    select @Rabat = RabatProcent
    from Zamowienia
    where ZamowienieID = @ZamowienieID
    select @Suma = sum(Ilosc * CenaJednostkowa)
    from PozycjeZamowienia
    where ZamowienieID = @ZamowienieID
    return isnull(@Suma, 0) * (1 - @Rabat / 100);
end;
go


--autro: SP sprawdzajacy:
--ta funkcja zwraca sume wplat za zamowienie pomniejszona o zwroty
create or alter function dbo.PoliczSumeWplat(@ZamowienieID int)
    returns decimal(12, 2)
as
begin
    return (select isnull(sum(case
                          when StatusPlatnosci = N'Zaksiegowana' then Kwota else -Kwota
                          end), 0)
            from Platnosci
            where ZamowienieID = @ZamowienieID)
end;
go

--autor SP, sprwadzajacy
--ta funkcja zwraca liczbe wolnych roboczogodzin w danym dniu (moce przerobowe - zaplanowana produkcja), null jesli dnia nie ma w kalendarzu mocy pzerobowych
create or alter function dbo.PoliczWolneGodziny(@Data date)
    returns decimal(10,2)
as
begin
    declare @Dostepne int, @Zajete decimal(10,2);
    select @Dostepne = Godziny
    from MocePrzerobowe
    where Data = @Data
    select @Zajete = sum(pp.IloscZaplanowana * p.CzasProdukcjiGodz)
    from PlanProdukcji pp
    inner join produkty p on p.ProduktID = pp.ProduktID
    where pp.DataProdukcji = @Data
    return @Dostepne - isnull(@Zajete, 0);

end;
go

--autor Sp, sprawdzajacy:
-- ta funkcja wylicza rabat dla nowego zamowienia: za jego wartosc (do 5%) i za zamowienia klienta doreczone w ostatnim roku (do 5%)
create or alter function dbo.PoliczRabat (@KlientID int, @WartoscZamowienia decimal(12,2))
    returns decimal(5,2)
as
begin
    declare @Historia decimal(14,2), @Rabat decimal(5,2) = 0;
    select @Historia = sum(pz.Ilosc * pz.CenaJednostkowa * (1- z.RabatProcent/100) )
    from zamowienia z
    inner join PozycjeZamowienia pz on pz.ZamowienieID = z.ZamowienieID
    where z.KlientID = @KlientID and z.StatusID = 5 and z.DataZamowienia >= dateadd(year, -1, sysdatetime());
    set @Historia = isnull(@Historia, 0);
    IF @WartoscZamowienia >= 20000
    set @Rabat += 5;
    else IF @WartoscZamowienia >= 10000
    set @Rabat += 3;
    if @Historia >= 50000
    set @Rabat += 5;
    else if @Historia >= 20000
    set @Rabat += 2;
    return @Rabat


end;
go


--Autor SP, sprawdzajacy:
--ta funkcja zwraca historie zamowien klienta w podanym przedziale dat : status, wartosc, rabat i kwote zaplacona
create or alter function dbo.PokazHistorieZamowien(@KlientID int, @Od date, @Do date)
    returns table
as
return
select z.ZamowienieID, z.DataZamowienia, s.NazwaStatusu, w.WartoscBrutto, z.RabatProcent,
cast(w.WartoscBrutto * (1 - z.RabatProcent/100) as decimal(12,2)) as WartoscPoRabacie,
dbo.PoliczSumeWplat(z.ZamowienieID) as Zaplacono, z.SzacowanaDataRealizacji
from Zamowienia z
inner join StatusyZam s on s.StatusID = z.StatusID
cross apply (select isnull(sum(Ilosc * CenaJednostkowa), 0) as WartoscBrutto from PozycjeZamowienia
where ZamowienieID = z.ZamowienieID) w
where z.KlientID = @KlientID and cast(z.DataZamowienia as date) between @Od and @Do;
go

--autor SP, sprawdzajacy
--ta funkcja zwraca plan produkcji w podanym przdziale dat, zsumowany dla kazdego produktu, wraz z potrzebnymi roboczogodzinami
create or alter function dbo.PokazPlanProdukcji(@Od Date, @Do date)
    returns table
as
return
select p.Nazwa as Produkt, k.NazwaKategorii as Kategoria, sum(pp.IloscZaplanowana) as IloscZaplanowana,
sum(pp.IloscWyprodukowana) as IloscWyprodukowana, sum(pp.IloscZaplanowana * p.CzasProdukcjiGodz) as GodzinyPracy
from PlanProdukcji pp
inner join Produkty p on p.ProduktID = pp.ProduktID
inner join KategorieProduktow k on k.KategoriaID = p.KategoriaID
WHERE pp.DataProdukcji between @Od and @Do
group by p.Nazwa, k.NazwaKategorii;
go

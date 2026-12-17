-- autor: SP, sprawdzajacy:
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





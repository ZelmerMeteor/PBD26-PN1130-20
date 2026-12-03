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

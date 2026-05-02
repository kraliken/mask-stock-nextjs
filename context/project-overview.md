# Project Overview — Maszk-rendelési B2B Webalkalmazás

## Összefoglaló

Egy európai újrafelhasználható FFP2/KN95 maszk-forgalmazó cég számára készülő B2B webalkalmazás, amelyen keresztül 10 szerződött európai kórház dedikált munkatársai bejelentkezés után maszkrendeléseket adhatnak le. A rendszer kórházanként rugalmas havi kvótát kezel (összesen 10 000 maszk/hó), minden rendeléshez automatikusan számlát generál a Billingo API-n keresztül, és az EU-s ÁFA-szabályokat automatikusan alkalmazza: a magyar kórházak 27%-os ÁFÁ-val, más EU-s kórházak érvényes közösségi adószám megadása esetén ÁFA nélkül fizetnek banki átutalással.

---

## Célok

1. Lehetővé tenni a 10 szerződött kórház számára, hogy egyszerűen, bejelentkezés után le tudják adni havi maszkrendeléseiket anélkül, hogy email-ben vagy telefonon kellene egyeztetniük.
2. Automatikusan kezelni a havi 10 000 maszkos készletet kórházanként beállítható kvótával, hogy egyetlen kórház se rendelhetessen a kvótáján túl.
3. Minden egyes rendeléshez automatikusan, emberi beavatkozás nélkül Billingo-számlát generálni, a megfelelő ÁFA-kulccsal.
4. A forgalmazó adminisztrátorai számára átlátható képet adni az összes kórház rendeléseiről, kvótafelhasználásáról és számlaállapotáról.
5. A kórházak adminisztrátorai számára biztosítani, hogy saját felhasználóikat önállóan kezelhessék.

---

## Core User Flow (elejétől a végéig)

### Kórházi munkatárs rendelést ad le

1. A felhasználó megnyitja az alkalmazást és a bejelentkezési oldalon email + jelszó kombinációval bejelentkezik.
2. Bejelentkezés után a dashboard-ra kerül, ahol látja a kórháza aktuális havi kvótáját: mennyi maszk rendelhető még ebben a hónapban.
3. A rendelési formon megadja a kívánt mennyiséget és az esetleges egyéb szükséges mezőket (pl. megjegyzés, szállítási cím pontosítás), majd elküldi a rendelést.
4. A rendszer PostgreSQL-tranzakcióban, atomi művelettel ellenőrzi, hogy a kért mennyiség belefér-e a fennmaradó kvótába.
   - Ha nem fér bele: hibaüzenetet kap, a rendelés nem kerül rögzítésre.
   - Ha belefér: a rendelés rögzítve, a kvóta azonnal csökkentve.
5. A rendelés rögzítése után a rendszer azonnal meghívja a Billingo API-t és számlát generál — a kórház országa és adószám-érvényesítési státusza alapján 27%-os ÁFÁ-val (HU) vagy ÁFA nélkül (EU, érvényes adószámmal).
6. Ha a Billingo API hívás sikeres: a számla azonosítója rögzítve, státusz: `success`. Ha sikertelen: státusz: `failed`, a hiba részletei eltárolva — a distributor admin az admin panelen látja a hibát és egy gombnyomással manuálisan újragenerálhatja a számlát. Ha az újragenerálás is hibára fut, a részletes hibaüzenet megjelenik az adminnek.
7. A Billingo a számlát emailben elküldi a kórháznak (a Billingo saját funkcionalitása, az alkalmazás ezt nem kezeli külön).
8. A felhasználó a rendelési előzmények oldalon látja az összes korábbi rendelését, azok számla-státuszát, és minden sikeres számlához egy Billingo-linket, amelyre kattintva új ablakban megnyílik a Billingo számlaletöltési oldala.

### Forgalmazó admin kvótát módosít

1. Az admin bejelentkezik és az `/admin` felületre navigál.
2. A kvóta-kezelő oldalon látja az összes kórház aktuális havi kvótáját, felhasználását és a fennmaradó mennyiséget.
3. Kiválaszt egy kórházat, módosítja annak `extra_granted` értékét (növeli vagy csökkenti a kvótát).
4. A módosítás azonnal érvényes; az érintett kórházi felhasználók a következő oldalbetöltésnél az új kvótát látják.

### Kórház admin felhasználót ad hozzá

1. A hospital admin bejelentkezik és a `/dashboard/users` oldalra navigál.
2. Megadja az új felhasználó email-címét, nevét és szerepkörét (`hospital_staff` vagy `hospital_admin`).
3. A rendszer létrehozza a Supabase Auth-ban a felhasználói fiókot, hozzárendeli a kórházhoz, és elküldi a meghívót.

---

## Feature szekciók

### Autentikáció és hozzáférés-kezelés
- Email + jelszó alapú bejelentkezés (Supabase Auth)
- Három szerepkör: `distributor_admin`, `hospital_admin`, `hospital_staff`
- Supabase Row Level Security: kórházi felhasználók csak a saját szervezetük adatait látják
- Szerver oldali API route-ok `service_role` kulccsal a distributor admin műveleteknél

### Rendelés leadása
- Egy képernyős rendelési form
- Valós idejű kvóta-megjelenítés (mennyi maradt a hónapban)
- Atomi kvóta-ellenőrzés és -levonás PostgreSQL RPC + `SELECT FOR UPDATE` segítségével
- Kórházon belüli párhuzamos rendelések biztonságos kezelése

### Készlet- és kvótakezelés
- Kórházanként rugalmas havi kvóta (`base_quota` + admin által módosítható `extra_granted`)
- Havi automatikus reset: minden hónap 1-jén éjfélkor pg_cron-job újratölti a kvótákat, a maradék elvész
- Az összes kórház kvóta-összege nem haladhatja meg a 10 000-et; az admin felelős az elosztásért

### Számlázás (Billingo integráció)
- Minden rendeléskor automatikus Billingo API-hívás
- Aszinkron: a rendelés azonnal rögzül, a számla generálása nem blokkolja a folyamatot
- Sikertelen hívás esetén `failed` státusz + a Billingo által visszaadott hibaüzenet eltárolva az adatbázisban
- A distributor admin az admin panelen látja a `failed` státuszú számlákat, a részletes hibaleírással együtt, és egy gombnyomással manuálisan újragenerálhatja a számlát
- Ha az újragenerálás is sikertelen, az új hibaüzenet azonnal megjelenik az admin felületen
- Nincs automatikus retry — kizárólag manuális, admin által kezdeményezett újrapróbálás
- Számla-státusz (`pending` / `success` / `failed`) az admin panelen és a kórházi rendelési előzményekben is látható

### ÁFA-logika
- Magyar kórház (`country = 'HU'`): 27% ÁFA
- Más EU-s kórház admin által jóváhagyott közösségi adószámmal: 0% ÁFA
- Más EU-s kórház jóváhagyatlan adószámmal: rendelés blokkolt, amíg az admin nem érvényesíti

### Admin panel (forgalmazó)
- Összes kórház rendelési előzményei (szűrhető dátum, kórház, mennyiség szerint)
- Kvóta-áttekintés és módosítás kórházanként
- Számla-státusz lista: melyik rendeléshez nincs még sikeres számla
- Felhasználókezelés: új kórházak, felhasználók létrehozása

### Kórházi admin panel
- Saját kórházon belüli felhasználók létrehozása, szerkesztése, törlése
- Rendelés leadása (ugyanaz, mint a hospital_staff számára)

---

## In-scope — amit megépítünk

- Publikus landing oldal (bejelentkezés nélkül elérhető, bejelentkezési gombbal)
- Bejelentkezési rendszer Supabase Auth-tal, három szerepkörrel
- Rendelési form kvóta-ellenőrzéssel és atomi levonással
- Rugalmas kvótakezelés kórházanként, admin általi átcsoportosítással
- Havi automatikus kvóta-reset pg_cron-nal
- Billingo API integráció aszinkron számlázással, manuális admin-vezérelt újragenerálással
- ÁFA-logika: HU 27% / EU 0% (admin-jóváhagyott adószám alapján)
- Admin panel: rendelési előzmények, kvóta-státusz, számla-státusz, hibás számlák részletes hibaüzenettel és újragenerálás gombbal, felhasználókezelés
- Kórházi admin: saját felhasználók kezelése
- Rendelési előzmények kórházi nézet Billingo-számla linkekkel (sikeres számla esetén új ablakban nyílik)

## Out-of-scope — amit nem építünk meg

- Banki átutalás követése: a rendszer nem rögzíti, hogy egy számla be lett-e fizetve
- Visszavétel / visszaküldés folyamata: a maszkok fizikai visszaküldése nem jelenik meg a rendszerben
- Email értesítések: a Billingo saját maga küldi a számlákat; az alkalmazás nem küld külön visszaigazoló emailt
- VIES valós idejű EU adószám-ellenőrzés: az adószámot egyszer, kézzel validálja az admin, nincs automatikus API-hívás
- Online fizetési kapu: nincs Stripe / OTP / egyéb payment gateway integráció
- Maszk típusok közötti választás: egyetlen termék van, az FFP2/KN95 újrafelhasználható maszk
- Szállítási nyomkövetés: a fizikai kiszállítás logisztikája nem része a rendszernek

---

## Sikerességi kritériumok — mikor számít késznek

1. **Rendelés leadása működik**: egy hospital_staff felhasználó be tud lépni, le tud adni rendelést, és a kvóta azonnal csökken a helyes értékkel.
2. **Kvóta-túllépés nem lehetséges**: ha egy kórház eléri a kvótáját, a rendszer visszautasítja a további rendelést — párhuzamos kérések esetén is.
3. **Billingo-számla generálódik**: minden sikeres rendeléshez tartozik egy `success` státuszú Billingo-számla; ha az első kísérlet sikertelen, a distributor admin látja a részletes hibaüzenetet és gombnyomással újragenerálhatja.
3b. **Kórházi számlalista működik**: a kórházi felhasználó látja a korábbi rendeléseit és minden `success` státuszú számlához egy kattintható Billingo-linket, ami új ablakban nyitja meg a letöltési oldalt.
4. **ÁFA-logika helyes**: HU kórház rendelésén 27% ÁFA szerepel; EU kórház jóváhagyott adószámmal 0%-os számlát kap; jóváhagyatlan adószámú kórház nem tud rendelni.
5. **Adat-izoláció érvényesül**: A kórházi felhasználók csak a saját kórházuk rendeléseit és kvótáját látják; más kórház adatai nem hozzáférhetők.
6. **Havi reset automatikus**: a pg_cron-job minden hónap 1-jén lefut, az új kvóta-rekordok létrejönnek, a maradék nem kerül átvitelre.
7. **Admin panel áttekinthető**: a forgalmazó admin egy nézetben látja az összes kórház kvótafelhasználását és a pending/failed számlákat.
8. **Kórházi admin önállóan kezel felhasználókat**: a hospital_admin a saját szervezetén belül létre tud hozni és törölni felhasználókat, a forgalmazó admin bevonása nélkül.

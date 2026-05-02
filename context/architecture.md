# Architecture — Maszk-rendelési B2B Webalkalmazás

## Stack

| Réteg | Technológia | Szerepe |
|---|---|---|
| Full-stack framework | Next.js 16+ (App Router), TypeScript | SSR Server Components adatlekérésre, Server Actions mutációkra, Client Components csak interaktív UI elemekre |
| UI | Tailwind CSS + shadcn/ui | Component composition és styling |
| Adatbázis | Supabase (PostgreSQL) | Minden perzisztens adat tárolása: rendelések, kvóták, szervezetek, profilok |
| Autentikáció | Supabase Auth | Session kezelés, JWT kiállítása, felhasználói fiókok |
| Hozzáférés-vezérlés | Supabase RLS (Row Level Security) | Adatbázis-szintű sorazonosítás, kórházi izoláció |
| Számlázás | Billingo REST API | Számlák generálása, letöltési link visszaadása |
| Ütemezett feladatok | Supabase pg_cron | Havi kvóta-reset automatizálása |
| Deployment | Vercel | Hosting, environment változók kezelése |

---

## System Boundaries

Minden mappa egyetlen felelősségi területet fed le. Logika nem kerülhet rossz helyre.

Az alkalmazás alapelve: **szerver oldalon fut minden, ami tud.** Server Component az alapértelmezés; `'use client'` csak akkor kerül egy fájlba, ha az interaktivitás (onClick, useState, form input) megköveteli.

| Mappa / útvonal | Felelősség | Ami NEM kerülhet ide |
|---|---|---|
| `app/(public)/` | Publikus landing oldal — Server Component, nincs auth követelmény | Supabase adat lekérés |
| `app/(auth)/` | Bejelentkezési oldal és session callbacks | Üzleti logika |
| `app/dashboard/` | Kórházi felhasználók nézetei — Server Components SSR adatlekéréssel, auth-védett | Distributor admin funkciók |
| `app/admin/` | Distributor admin nézetei — `proxy.ts` ellenőrzi a `distributor_admin` szerepkört, Server Components | Kórházi felhasználói logika |
| `app/actions/` | Server Actions — minden mutáció (rendelés leadása, kvóta módosítás, számla újragenerálás, felhasználókezelés) | UI logika, kliens oldali state |
| `lib/supabase/` | Supabase kliens példányok (browser vs. server vs. admin) | Üzleti logika, UI |
| `lib/billingo/` | Billingo API hívások és válasz-feldolgozás | Adatbázis műveletek |
| `lib/quota/` | Kvóta-számítási segédfüggvények | Közvetlen API hívások |
| `components/ui/` | shadcn/ui alapkomponensek (Button, Input, Table, stb.) — csak UI, nincs logika | Üzleti logika, Supabase hívások |
| `components/` | Összetett oldalszintű komponensek — Client Components ahol szükséges | Közvetlen adatbázis-hozzáférés |

---

## Storage Model

### Adatbázis (Supabase PostgreSQL) — mi kerül ide

Minden perzisztens, lekérdezhető, relációs adat:

| Tábla | Mit tárol |
|---|---|
| `organizations` | Kórházak és a forgalmazó cég adatai, ország, EU adószám, validálási státusz |
| `profiles` | Felhasználói profilok, szervezethez rendelés, szerepkör (`distributor_admin` / `hospital_admin` / `hospital_staff`) |
| `quotas` | Havi kvóták kórházanként: `base_quota`, `extra_granted`, `used_amount`, `period` (hónap első napja) |
| `orders` | Rendelések: mennyiség, ÁFA-kulcs, Billingo számla ID és URL, számla-státusz, hibaüzenet |

### File Storage — mi kerül ide

Ebben a projektben **nincs file storage**. A számlák a Billingo rendszerében élnek; az alkalmazás csak a letöltési URL-t tárolja az `orders` táblában.

### Cache — mi kerül ide

Ebben a projektben **nincs dedikált cache réteg**. A Next.js alapértelmezett fetch cache-e elegendő a statikus és szerver komponensek esetén. A kvóta-adatokat nem szabad cache-elni — mindig friss adatbázis-olvasás szükséges a helyes kvóta-megjelenítéshez.

---

## Auth és Access Model

### Hitelesítés

A Supabase Auth JWT-alapú sessiont kezel. A session cookie HttpOnly, szerver oldalon olvasható. A Next.js `proxy.ts` minden védett route-on ellenőrzi a session meglétét; hiányzó session esetén `/auth/login`-ra irányít át.

### Három Supabase kliens — melyiket hol szabad használni

| Kliens | Kulcs | Hol fut | Hozzáfér |
|---|---|---|---|
| Browser kliens | `anon` key | Client Components (`'use client'`) | Csak RLS által engedélyezett sorok |
| Server kliens | `anon` key + session cookie | Server Components, Server Actions | Csak a bejelentkezett user RLS-szűrt adatai |
| Admin kliens | `service_role` key | Kizárólag Server Actions (`app/actions/`) | RLS megkerülése — teljes adatbázis-hozzáférés |

A `service_role` kulcs **soha nem kerülhet** kliensoldali kódba, `'use client'` direktívával jelölt fájlba, vagy `NEXT_PUBLIC_` prefixű environment változóba.

### Szerepkörök és adattulajdonlás

Az RLS policies a `profiles.role` és `profiles.organization_id` mezőkre épülnek:

| Szerepkör | Látja | Módosíthatja |
|---|---|---|
| `hospital_staff` | Saját `organization_id`-jához tartozó `orders` és `quotas` | Csak saját rendeléseit hozhatja létre |
| `hospital_admin` | Saját `organization_id`-jához tartozó `orders`, `quotas`, `profiles` | Saját kórházon belüli felhasználókat kezeli + rendelést ad le |
| `distributor_admin` | Minden tábla minden sora | Kvóták módosítása, felhasználók kezelése, számlák újragenerálása |

A `distributor_admin` műveletek kizárólag az admin klienst (`service_role`) használó Route Handlerekon keresztül futnak. A szerepkört a szerver ellenőrzi a session alapján, nem a kliens állítja be.

---

## Background Task Model

### pg_cron — havi kvóta-reset

Minden hónap 1-jén éjfélkor (UTC) fut. Létrehozza az aktuális hónap `quotas` rekordjait minden kórházhoz, a `base_quota` értékét az előző hónap `base_quota`-jából veszi. A lejárt hónapok kvóta-rekordjai nem törlődnek — historikus célra megmaradnak.

```sql
-- pg_cron job (Supabase Dashboard > Database > Cron Jobs)
SELECT cron.schedule(
  'monthly-quota-reset',
  '0 0 1 * *',
  $$ CALL reset_monthly_quotas(); $$
);
```

A `reset_monthly_quotas()` tárolt eljárás minden `organization` rekordhoz beszúr egy új `quotas` sort az aktuális hónapra, ha még nem létezik (idempotens: kétszeri futtatás nem hoz létre duplikátot).

### Billingo aszinkron számlázás

A számlázás nem blokkolja a rendelés visszajelzését a felhasználónak. A folyamat:

```
Server Action: placeOrder(formData)   ← 'use server', app/actions/orders.ts
  │
  ├─ 1. PostgreSQL RPC: place_order() — atomi kvóta-ellenőrzés + order sor létrehozása
  │       invoice_status = 'pending'
  │
  ├─ 2. Billingo API hívás (tisztán szerver oldali, API key env változóból)
  │       ├─ Siker → UPDATE orders SET invoice_status='success',
  │       │           billingo_invoice_id=..., billingo_invoice_url=...
  │       └─ Hiba  → UPDATE orders SET invoice_status='failed',
  │                   invoice_error='<Billingo hibaüzenet>'
  │
  └─ 3. revalidatePath('/dashboard/history') + visszatérési érték a kliensnek
         A rendelés sikeres függetlenül a számla státuszától
```

**Nincs automatikus retry.** Hibás számla esetén a distributor admin:
1. Az admin panelen látja a `failed` státuszú rendelést és az `invoice_error` szövegét
2. Rákattint az "Újragenerálás" gombra
3. `retryInvoice(orderId)` Server Action lefut — Billingo API újrahívás
4. `revalidatePath('/admin/orders')` frissíti a nézetett, az eredmény azonnal látszik

---

## Invariants

Ezek a szabályok a rendszer egészében soha nem sérthetők meg. Ha valamelyik feltétel nem teljesül, az implementáció hibás.

1. **Egy rendelés soha nem csökkentheti a kvótát atomitás nélkül.**
   A `used_amount` növelése és az `orders` sor létrehozása egyetlen PostgreSQL tranzakcióban, a `place_order()` RPC-n belül történik `SELECT FOR UPDATE`-tal. Közvetlen `INSERT INTO orders` az API route-ból (az RPC megkerülésével) tilos.

2. **A `service_role` kulcs kizárólag szerver oldalon futhat.**
   Nem kerülhet `NEXT_PUBLIC_` prefixű environment változóba, nem adható át kliensnek, és nem szerepelhet `use client` direktívával jelölt fájlban. Megsértése esetén bármely felhasználó megkerülheti az RLS-t.

3. **A `vat_rate` értéke a rendelés pillanatában rögzítődik, és soha nem számítódik újra utólag.**
   Az ÁFA-kulcs (`0.27` vagy `0`) az `orders` táblában tárolódik a rendelés létrehozásakor. A szervezet adószám-státuszának vagy országának utólagos módosítása nem befolyásolja a már leadott rendelések ÁFA-kulcsát.

4. **Kórházi felhasználó soha nem láthat más kórház adatát.**
   Az RLS policies minden kórházi adat-hozzáférésnél (`orders`, `quotas`, `profiles`) a `profiles.organization_id = auth.uid() organization`-feltételt alkalmazzák. Az admin kliens (`service_role`) kizárólag az `/api/` Route Handlereiben használható, ahol a szerver a session alapján ellenőrzi a `distributor_admin` szerepkört.

5. **A havi kvóta összege nem haladhatja meg a 10 000-et.**
   Az `updateQuota()` Server Action minden mentés előtt lekérdezi az összes többi kórház aktuális `base_quota + extra_granted` összegét, és csak akkor engedi a módosítást, ha az új érték beleszámítva sem lépi túl a 10 000-et. Ha igen, a Server Action hibát ad vissza és a módosítás nem kerül az adatbázisba. Az admin nem tudja megkerülni ezt az ellenőrzést — a UI "Mentés" gombja is csak a Server Action visszatérési értéke alapján jelzi a sikert vagy a hibát.

6. **`invoice_status = 'success'` csak akkor állítható be, ha `billingo_invoice_id` és `billingo_invoice_url` is ki van töltve.**
   Ez az adatbázisban CHECK constraint-tel is érvényesítve van, nem csak alkalmazás-szinten.

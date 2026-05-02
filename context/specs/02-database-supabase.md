# Spec — Unit 2: Adatbázis séma + Supabase integráció

## Cél

Unit 2 végén létezik egy élő Supabase projekt a négy táblával (`organizations`, `profiles`, `quotas`, `orders`), a szükséges RLS policy-kkal és helper függvényekkel, a `place_order()` atomi RPC-vel, a `reset_monthly_quotas()` havi reset procedure-rel, a pg_cron jobbal, a három TypeScript Supabase klienssel (`browser`, `server`, `admin`), és a Supabase CLI által generált `database.types.ts` típusfájllal — ez az az alap, amire minden adatbázis-műveletet végző unit (3–9) épít.

---

## Design

### Vizuális döntések

Ebben a unitban nincs renderelt UI. Nincs változás a böngészőben megjelenő alkalmazásban.

### Strukturális döntések

| Fájl / erőforrás | Státusz | Mit hoz létre / változtat |
|---|---|---|
| `supabase/migrations/0001_schema.sql` | Új fájl | 4 tábla, CHECK constraintek, UNIQUE constraint |
| `supabase/migrations/0002_rls.sql` | Új fájl | RLS engedélyezés, helper függvények, SELECT policy-k |
| `supabase/migrations/0003_functions.sql` | Új fájl | `place_order()` RPC, `reset_monthly_quotas()` procedure |
| `supabase/migrations/0004_cron.sql` | Új fájl | pg_cron job regisztrálása |
| `src/lib/supabase/browser.ts` | Új fájl | Browser kliens (anon key) |
| `src/lib/supabase/server.ts` | Új fájl | Server kliens (session cookie) |
| `src/lib/supabase/admin.ts` | Új fájl | Admin kliens (service_role) |
| `src/types/database.types.ts` | Új fájl | Supabase CLI által generált TypeScript típusok |
| `.env.local` | Csak dokumentálva | Szükséges kulcsok listája — értéket nem ír a spec |

**Logika ebben a unitban:** kizárólag adatbázis-szinten. A `src/` alatt csak kliens factory fájlok és a generált típusfájl kerülnek; üzleti logika nem.

---

## Implementáció

### 1. npm csomagok telepítése

```bash
npm install @supabase/supabase-js @supabase/ssr
npm install -D supabase
```

| Csomag | Szerepe |
|---|---|
| `@supabase/supabase-js` | Supabase core kliens |
| `@supabase/ssr` | Next.js App Router kompatibilis browser + server kliens factory |
| `supabase` (devDep) | Supabase CLI — típusgeneráláshoz és migrációk push-olásához |

---

### 2. Supabase projekt és környezeti változók

1. Supabase projekt létrehozása: [app.supabase.com](https://app.supabase.com) → New Project.
2. `.env.local` fájlban az alábbi kulcsok szükségesek (értékek a Supabase Dashboard > Project Settings > API-ból):

```
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=
```

**Invariáns:** `SUPABASE_SERVICE_ROLE_KEY` soha nem kaphat `NEXT_PUBLIC_` prefixet, és soha nem kerülhet kliensoldali kódba.

3. Supabase CLI inicializálás és linkkelés:

```bash
npx supabase init
npx supabase link --project-ref <project-id>
```

A `<project-id>` a Supabase Dashboard URL-jéből olvasható: `app.supabase.com/project/<project-id>`.

---

### 3. Migráció: táblastruktúra (`supabase/migrations/0001_schema.sql`)

```sql
-- organizations: kórházak és a forgalmazó cég adatai
CREATE TABLE organizations (
  id                   uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  name                 text        NOT NULL,
  country              text        NOT NULL,  -- ISO 3166-1 alpha-2 ('HU', 'DE', 'FR', …)
  eu_tax_number        text,                  -- NULL ha nincs EU adószám
  tax_number_validated boolean     NOT NULL DEFAULT false,
  type                 text        NOT NULL DEFAULT 'hospital'
                                   CHECK (type IN ('hospital', 'distributor')),
  created_at           timestamptz NOT NULL DEFAULT now()
);

-- profiles: felhasználói profilok, szervezethez rendelés, szerepkör
CREATE TABLE profiles (
  id              uuid        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  organization_id uuid        NOT NULL REFERENCES organizations(id),
  full_name       text        NOT NULL,
  role            text        NOT NULL
                              CHECK (role IN ('distributor_admin', 'hospital_admin', 'hospital_staff')),
  created_at      timestamptz NOT NULL DEFAULT now()
);

-- quotas: havi kvóták kórházanként
CREATE TABLE quotas (
  id              uuid    PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid    NOT NULL REFERENCES organizations(id),
  period          date    NOT NULL,  -- hónap első napja: 2026-01-01, 2026-02-01, …
  base_quota      integer NOT NULL DEFAULT 1000 CHECK (base_quota >= 0),
  extra_granted   integer NOT NULL DEFAULT 0    CHECK (extra_granted >= 0),
  used_amount     integer NOT NULL DEFAULT 0    CHECK (used_amount >= 0),
  created_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (organization_id, period)
);

-- orders: leadott rendelések
CREATE TABLE orders (
  id                   uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid        NOT NULL REFERENCES organizations(id),
  user_id              uuid        NOT NULL REFERENCES auth.users(id),
  quantity             integer     NOT NULL CHECK (quantity > 0),
  vat_rate             numeric(4,2) NOT NULL CHECK (vat_rate IN (0, 0.27)),
  invoice_status       text        NOT NULL DEFAULT 'pending'
                                   CHECK (invoice_status IN ('pending', 'success', 'failed')),
  billingo_invoice_id  text,
  billingo_invoice_url text,
  invoice_error        text,
  created_at           timestamptz NOT NULL DEFAULT now(),
  -- Invariant 6: success státusz csak kitöltött Billingo adatokkal
  CONSTRAINT invoice_success_requires_billingo_data CHECK (
    invoice_status <> 'success'
    OR (billingo_invoice_id IS NOT NULL AND billingo_invoice_url IS NOT NULL)
  )
);
```

---

### 4. Migráció: RLS policy-k (`supabase/migrations/0002_rls.sql`)

#### Helper függvények

A policy-k ezeken keresztül kérdezik le az aktuális felhasználó szervezetét és szerepkörét. `SECURITY DEFINER` biztosítja, hogy a profiles tábla RLS-e ne okozzon rekurzív kiértékelést.

```sql
CREATE OR REPLACE FUNCTION get_my_organization_id()
RETURNS uuid
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT organization_id FROM profiles WHERE id = auth.uid()
$$;

CREATE OR REPLACE FUNCTION get_my_role()
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT role FROM profiles WHERE id = auth.uid()
$$;
```

#### RLS engedélyezés

```sql
ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE quotas       ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders       ENABLE ROW LEVEL SECURITY;
```

#### SELECT policy-k

Minden táblán egyetlen SELECT policy: a felhasználó saját szervezetének sorait látja, a `distributor_admin` mindet.

```sql
CREATE POLICY "organizations_select" ON organizations
  FOR SELECT TO authenticated
  USING (
    id = get_my_organization_id()
    OR get_my_role() = 'distributor_admin'
  );

CREATE POLICY "profiles_select" ON profiles
  FOR SELECT TO authenticated
  USING (
    organization_id = get_my_organization_id()
    OR get_my_role() = 'distributor_admin'
  );

CREATE POLICY "quotas_select" ON quotas
  FOR SELECT TO authenticated
  USING (
    organization_id = get_my_organization_id()
    OR get_my_role() = 'distributor_admin'
  );

CREATE POLICY "orders_select" ON orders
  FOR SELECT TO authenticated
  USING (
    organization_id = get_my_organization_id()
    OR get_my_role() = 'distributor_admin'
  );
```

**Nincs INSERT / UPDATE / DELETE policy egyik táblán sem.** Magyarázat:

- `orders` INSERT: kizárólag a `place_order()` SECURITY DEFINER RPC-n keresztül történik, ami megkerüli az RLS-t — közvetlen INSERT az anon/server klienssel tiltott (nincs policy → denied).
- `orders` UPDATE (invoice státusz): a `placeOrder()` és `retryInvoice()` Server Actionsben admin klienssel (service_role) — megkerüli az RLS-t.
- `quotas` UPDATE: az `updateQuota()` Server Actionben admin klienssel — megkerüli az RLS-t.
- `profiles` INSERT / DELETE: Unit 9-ben a Supabase Admin API-n keresztül, admin klienssel — megkerüli az RLS-t.

---

### 5. Migráció: függvények (`supabase/migrations/0003_functions.sql`)

#### `place_order()` — atomi kvóta-ellenőrzés és rendelés létrehozás

A függvény `auth.uid()`-ból olvassa a hívó felhasználót és szervezetét, így a Server Action nem adhat át tetszőleges `org_id`-t. A `SELECT FOR UPDATE` megelőzi a párhuzamos rendelések okozta kvóta-túllépést.

Visszatérési érték: az újonnan létrehozott rendelés `id`-ja (`uuid`), amit a Server Action az ezt követő Billingo-híváshoz (Unit 6) szükséges.

Lehetséges kivételek (a Server Action ezeket értelmezi felhasználóbarát hibaüzenetté):
- `'unauthorized'` — nincs profil az `auth.uid()`-hoz
- `'no_quota_for_period'` — nincs kvóta-sor az aktuális hónapra
- `'quota_exceeded'` — a kért mennyiség meghaladja a maradék kvótát

```sql
CREATE OR REPLACE FUNCTION place_order(
  p_quantity  integer,
  p_vat_rate  numeric(4,2)
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_org_id  uuid;
  v_quota   quotas;
  v_order_id uuid;
BEGIN
  -- Resolve caller's organization
  SELECT organization_id INTO v_org_id
  FROM profiles
  WHERE id = v_user_id;

  IF v_org_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized';
  END IF;

  -- Lock quota row for current month to prevent concurrent over-drafts
  SELECT * INTO v_quota
  FROM quotas
  WHERE organization_id = v_org_id
    AND period = date_trunc('month', CURRENT_DATE)::date
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'no_quota_for_period';
  END IF;

  IF (v_quota.base_quota + v_quota.extra_granted - v_quota.used_amount) < p_quantity THEN
    RAISE EXCEPTION 'quota_exceeded';
  END IF;

  -- Atomic: update quota and create order in one transaction
  UPDATE quotas
  SET used_amount = used_amount + p_quantity
  WHERE id = v_quota.id;

  INSERT INTO orders (organization_id, user_id, quantity, vat_rate, invoice_status)
  VALUES (v_org_id, v_user_id, p_quantity, p_vat_rate, 'pending')
  RETURNING id INTO v_order_id;

  RETURN v_order_id;
END;
$$;
```

#### `reset_monthly_quotas()` — havi kvóta-reset

Minden hónap 1-jén éjfélkor fut. Minden hospital típusú szervezethez létrehoz egy új kvóta-sort az aktuális hónapra, a `base_quota`-t az előző hónapból másolja, az `extra_granted` és `used_amount` nullázódik. Idempotens: `ON CONFLICT DO NOTHING` megakadályozza a duplikátumokat.

```sql
CREATE OR REPLACE PROCEDURE reset_monthly_quotas()
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_current_period date := date_trunc('month', CURRENT_DATE)::date;
  v_org            RECORD;
  v_prev_base      integer;
BEGIN
  FOR v_org IN
    SELECT id FROM organizations WHERE type = 'hospital'
  LOOP
    SELECT base_quota INTO v_prev_base
    FROM quotas
    WHERE organization_id = v_org.id
    ORDER BY period DESC
    LIMIT 1;

    INSERT INTO quotas (organization_id, period, base_quota, extra_granted, used_amount)
    VALUES (
      v_org.id,
      v_current_period,
      COALESCE(v_prev_base, 1000),  -- 1000 fallback új kórháznál, ahol nincs előző sor
      0,
      0
    )
    ON CONFLICT (organization_id, period) DO NOTHING;
  END LOOP;
END;
$$;
```

---

### 6. Migráció: pg_cron job (`supabase/migrations/0004_cron.sql`)

A pg_cron Supabase cloud projektekben alapból engedélyezett. A job idempotens: ha már létezik azonos névvel, nem jön létre duplikátum.

```sql
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM cron.job WHERE jobname = 'monthly-quota-reset'
  ) THEN
    PERFORM cron.schedule(
      'monthly-quota-reset',
      '0 0 1 * *',
      $$ CALL reset_monthly_quotas(); $$
    );
  END IF;
END;
$$;
```

**Megjegyzés:** A `cron` schema a Supabase által kezelt extension sémájában él. Ha a migráció futtatásakor `schema "cron" does not exist` hibát ad, a pg_cron extension manuálisan engedélyezendő: Supabase Dashboard > Database > Extensions > pg_cron.

#### Migrációk alkalmazása

```bash
npx supabase db push
```

Vagy a négy SQL fájl tartalma egyenként bemásolható a Supabase Dashboard > SQL Editor felületére.

---

### 7. TypeScript típusgenerálás

A migrációk alkalmazása után:

```bash
npx supabase gen types typescript --project-id <project-id> --schema public \
  > src/types/database.types.ts
```

Ha a Supabase CLI már linkkelve van a projekthez:

```bash
npx supabase gen types --lang=typescript --schema=public > src/types/database.types.ts
```

A generált fájlt **nem szabad kézzel szerkeszteni** — a tartalom az adatbázis sémájából következik. Ha a séma módosul, a parancsot újra kell futtatni.

---

### 8. Supabase kliens fájlok

#### `src/lib/supabase/browser.ts`

Browser Componentekben használható, csak olvasásra (RLS védi). Soha nem hívható Server Componentből.

```ts
import { createBrowserClient as createSupabaseBrowserClient } from '@supabase/ssr'
import { type Database } from '@/types/database.types'

export function createBrowserClient() {
  return createSupabaseBrowserClient<Database>(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
  )
}
```

#### `src/lib/supabase/server.ts`

Server Components és Server Actionsben használható. A session cookie alapján szűri az adatokat (RLS érvényesül).

```ts
import { createServerClient as createSupabaseServerClient } from '@supabase/ssr'
import { cookies } from 'next/headers'
import { type Database } from '@/types/database.types'

export async function createServerClient() {
  const cookieStore = await cookies()
  return createSupabaseServerClient<Database>(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll()
        },
        setAll(cookiesToSet) {
          try {
            cookiesToSet.forEach(({ name, value, options }) =>
              cookieStore.set(name, value, options)
            )
          } catch {
            // Server Componentből hívva a set dobhat — ignorálható,
            // mert a middleware kezeli a session frissítést.
          }
        },
      },
    }
  )
}
```

#### `src/lib/supabase/admin.ts`

Kizárólag Server Actionsben (`app/actions/*.ts`) használható, és csak a `distributor_admin` szerepkör ellenőrzése után. Megkerüli az RLS-t — teljes adatbázis-hozzáférés.

```ts
import { createClient } from '@supabase/supabase-js'
import { type Database } from '@/types/database.types'

export function createAdminClient() {
  return createClient<Database>(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.SUPABASE_SERVICE_ROLE_KEY!,
    {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    }
  )
}
```

**Invariáns:** `SUPABASE_SERVICE_ROLE_KEY` soha nem kerülhet `NEXT_PUBLIC_` prefixű env változóba, és soha nem szerepelhet `'use client'` direktívával jelölt fájlban.

---

## Függőségek

| Csomag | Verzió | Telepítés |
|---|---|---|
| `@supabase/supabase-js` | legújabb stable | `npm install` |
| `@supabase/ssr` | legújabb stable | `npm install` |
| `supabase` | legújabb stable | `npm install -D` |

**Nem telepítendők ebben a unitban:** `zod` (Unit 4b), `next-themes` (Unit 3).

**Supabase extensions (Supabase Dashboardon engedélyezendők):**
- `pg_cron` — havi kvóta-reset cron job futtatásához (általában alapból aktív)

---

## Ellenőrzési lista

### Adatbázis-struktúra

- [ ] `organizations` tábla létezik: `id`, `name`, `country`, `eu_tax_number` (nullable), `tax_number_validated`, `type`, `created_at` oszlopokkal
- [ ] `organizations.type` CHECK constraint csak `'hospital'` és `'distributor'` értékeket enged
- [ ] `profiles` tábla létezik: `id` REFERENCES `auth.users(id)` ON DELETE CASCADE, `organization_id`, `full_name`, `role`, `created_at` oszlopokkal
- [ ] `profiles.role` CHECK constraint csak `'distributor_admin'`, `'hospital_admin'`, `'hospital_staff'` értékeket enged
- [ ] `quotas` tábla létezik: `id`, `organization_id`, `period`, `base_quota`, `extra_granted`, `used_amount`, `created_at` oszlopokkal
- [ ] `quotas` UNIQUE constraint áll fenn `(organization_id, period)` páron
- [ ] `orders` tábla létezik: `id`, `organization_id`, `user_id`, `quantity`, `vat_rate`, `invoice_status`, `billingo_invoice_id`, `billingo_invoice_url`, `invoice_error`, `created_at` oszlopokkal
- [ ] `orders.invoice_status` CHECK constraint csak `'pending'`, `'success'`, `'failed'` értékeket enged
- [ ] `orders.vat_rate` CHECK constraint csak `0` és `0.27` értékeket enged
- [ ] `orders` `invoice_success_requires_billingo_data` CHECK constraint létezik és érvényesül: `invoice_status = 'success'` beállítása sikertelen, ha `billingo_invoice_id` vagy `billingo_invoice_url` NULL

### RLS és jogosultságok

- [ ] Mind a négy táblán `ROW LEVEL SECURITY` engedélyezve van (`pg_tables.rowsecurity = true`)
- [ ] `get_my_organization_id()` függvény létezik, SECURITY DEFINER, STABLE
- [ ] `get_my_role()` függvény létezik, SECURITY DEFINER, STABLE
- [ ] Mind a négy táblán van `_select` nevű SELECT policy
- [ ] Hospital user-rel (server klienssel) csak a saját szervezete sorai olvashatók `organizations`, `profiles`, `quotas`, `orders` táblákból
- [ ] Hospital user-rel közvetlen `INSERT INTO orders` tiltott (nincs INSERT policy → Supabase `42501` hibával tér vissza)

### Függvények és pg_cron

- [ ] `place_order(p_quantity integer, p_vat_rate numeric)` függvény létezik és SECURITY DEFINER
- [ ] `place_order()` `quota_exceeded` kivételt dob, ha `used_amount + p_quantity > base_quota + extra_granted`
- [ ] `place_order()` `no_quota_for_period` kivételt dob, ha nincs kvóta-sor az aktuális hónapra
- [ ] `place_order()` `unauthorized` kivételt dob, ha a hívónak nincs profil sora
- [ ] `reset_monthly_quotas()` procedure létezik
- [ ] `reset_monthly_quotas()` kétszeri futtatás nem hoz létre duplikált kvóta-sort (idempotens — ellenőrizd a Supabase SQL Editorban: `CALL reset_monthly_quotas(); CALL reset_monthly_quotas();`)
- [ ] pg_cron job létezik: `SELECT * FROM cron.job WHERE jobname = 'monthly-quota-reset'` visszaad egy sort

### TypeScript kliensek és típusok

- [ ] `src/lib/supabase/browser.ts` létezik, exportálja a `createBrowserClient()` függvényt
- [ ] `src/lib/supabase/server.ts` létezik, exportálja az `async createServerClient()` függvényt
- [ ] `src/lib/supabase/admin.ts` létezik, exportálja a `createAdminClient()` függvényt
- [ ] `src/types/database.types.ts` létezik és Supabase CLI által generált (nem kézzel írott)
- [ ] `database.types.ts` tartalmaz `Database` típust `public.Tables` alatt `organizations`, `profiles`, `quotas`, `orders` táblákkal
- [ ] `npx tsc --noEmit` lefut TypeScript hiba nélkül (a `src/components/ui/` ismert shadcn kivételektől eltekintve)
- [ ] `npm run dev` elindul build hiba nélkül
- [ ] `SUPABASE_SERVICE_ROLE_KEY` nem szerepel `NEXT_PUBLIC_` prefixszel semmilyen fájlban (`grep -r "NEXT_PUBLIC_SUPABASE_SERVICE" .` nem talál találatot)

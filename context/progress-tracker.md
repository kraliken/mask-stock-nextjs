# Progress Tracker

Update this file after every meaningful implementation change.

## Current Phase

- Unit 2: Supabase integráció

## Current Goal

- Unit 3 implementáció.

## Completed

- **Unit 2 — Supabase integráció** ✓
  - `@supabase/supabase-js`, `@supabase/ssr`, `supabase` (dev) telepítve
  - `supabase/migrations/0001_schema.sql`: 4 tábla (organizations, profiles, quotas, orders) CHECK + UNIQUE constraintekkel
  - `supabase/migrations/0002_rls.sql`: RLS engedélyezés, `get_my_organization_id()` + `get_my_role()` SECURITY DEFINER helper függvények, 4 SELECT policy
  - `supabase/migrations/0003_functions.sql`: `place_order()` atomi RPC (SELECT FOR UPDATE, quota check, order insert), `reset_monthly_quotas()` idempotens procedure
  - `supabase/migrations/0004_cron.sql`: pg_cron job regisztrálása (`0 0 1 * *`)
  - `src/lib/supabase/browser.ts`: `createBrowserClient()` (anon key)
  - `src/lib/supabase/server.ts`: `createServerClient()` async (session cookie)
  - `src/lib/supabase/admin.ts`: `createAdminClient()` (service_role, autoRefreshToken: false)
  - `src/types/database.types.ts`: Supabase CLI által generált (`npx supabase gen types`)
  - `npx tsc --noEmit`: csak az ismert shadcn TS2375 hiba, semmi új

- **Unit 1 — Projekt scaffold + design system** ✓
  - `tsconfig.json`: `noUncheckedIndexedAccess: true` + `exactOptionalPropertyTypes: true` hozzáadva
  - `src/app/globals.css`: teljes csere projekt-specifikus design tokenekkel (light + dark + státusz tokenek oklch formátumban, Tailwind v4 kompatibilis)
  - `src/types/actions.ts`: `ActionResult<T>` típus létrehozva
  - shadcn/ui komponensek telepítve: `button`, `input`, `sidebar`, `table`, `form`, `dialog`, `badge`, `select`, `dropdown-menu`, `alert`, `skeleton`, `tooltip`, `separator`, `label`
  - `react-hook-form` + `@hookform/resolvers` függőségek telepítve
  - `src/components/ui/tsconfig.json`: VS Code-hoz szükséges, `exactOptionalPropertyTypes: false` a shadcn-generált kódhoz
  - Ismert, elfogadott TypeScript hiba: `dropdown-menu.tsx` TS2375 (shadcn-generált kód, nem módosítható)

## In Progress

- None.

## Next Up

- Unit 3: Következő unit

## Open Questions

- None.

## Architecture Decisions

- `src/components/ui/tsconfig.json` létrehozva `exactOptionalPropertyTypes: false`-zal a shadcn-generált komponensekhez. A projekt TypeScript strict módja (`exactOptionalPropertyTypes: true`) kizárólag az alkalmazáskódra vonatkozik (`src/app/`, `src/lib/`, `src/types/`, `src/hooks/`).
- A `dropdown-menu.tsx`-ben lévő TS2375 shadcn–TypeScript inkompatibilitás dokumentált, elfogadott kivétel — nem szükséges javítani.

## Session Notes

- Unit 1 implementálva. A `src/components/ui/tsconfig.json` nem TypeScript project reference (Next.js `noEmit: true` + cross-directory import due to `@/lib/utils` konflikál a composite project megközelítéssel) — VS Code hint fájlként funkcionál.

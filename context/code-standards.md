# Code Standards — Maszk-rendelési B2B Webalkalmazás

---

## Általános alapelvek

- Egy fájl = egy felelősség. Ha egy fájl egyszerre kezel adatlekérést, üzleti logikát és UI-t, szét kell bontani.
- Egy függvény = egy dolog. Ha a neve „and"-et tartalmaz, két függvény kell belőle.
- Maximális fájlhossz: 150 sor. Felett mindig van, amit ki kell emelni.
- Nincs „utility grab-bag" fájl (`utils.ts`, `helpers.ts`). A segédfüggvény abba a `lib/` mappába kerül, aminek a területéhez tartozik (`lib/quota/`, `lib/billingo/`).
- Nincs komment, ami azt magyarázza, mit csinál a kód — a kód maga legyen olvasható. Komment csak olyan invariánshoz vagy nem nyilvánvaló mellékhatáshoz kerül, amit a kódból nem lehet kiolvasni.

---

## TypeScript konvenciók

**Strict mode kötelező.** A `tsconfig.json`-ban:

```json
{
  "compilerOptions": {
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true
  }
}
```

**`any` tilos.** Ha külső forrásból érkezik ismeretlen adat (API válasz, form input), `unknown`-ként kell fogadni és típus-guardot írni.

```ts
// TILOS
function processOrder(data: any) { ... }

// HELYES
function processOrder(data: unknown) {
  if (!isOrderPayload(data)) throw new Error('Invalid payload')
  ...
}
```

**Típusok és interfészek:**
- Adatbázis-sorokat leíró típusok: `type`, a Supabase generált típusokból (`database.types.ts`) vezetve le.
- API/Action visszatérési értékek: `type`.
- Komponens props: `interface`, `Props` suffixszel.

```ts
// Adatbázis sor
type Order = Database['public']['Tables']['orders']['Row']

// Komponens props
interface OrderRowProps {
  order: Order
  onRetry?: (id: string) => void
}
```

**`undefined` vs `null`:** Az adatbázisból érkező nullable mezők `null`-ok (Supabase konvenció). Az opcionális függvényargumentumok `undefined`-ok. Nem keverendők.

**Enum helyett `const` object + union type:**

```ts
// TILOS
enum InvoiceStatus { Pending, Success, Failed }

// HELYES
const INVOICE_STATUS = { pending: 'pending', success: 'success', failed: 'failed' } as const
type InvoiceStatus = typeof INVOICE_STATUS[keyof typeof INVOICE_STATUS]
```

---

## Next.js App Router minták

### Mikor Server Component (alapértelmezés)

Minden oldal és layout Server Component, ha nem igényel interaktivitást. Server Componentben fut az adatlekérés.

```tsx
// app/dashboard/history/page.tsx
export default async function HistoryPage() {
  const supabase = createServerClient()
  const { data: orders } = await supabase.from('orders').select('*').order('created_at', { ascending: false })
  return <OrderTable orders={orders ?? []} />
}
```

### Mikor Client Component

`'use client'` csak akkor kerül egy fájlba, ha az alábbiak valamelyike igaz:
- `onClick`, `onChange`, `onSubmit` eseménykezelő van benne
- `useState` vagy `useEffect` van benne
- Böngésző API-t használ (localStorage, window, stb.)

Client Component **nem kérdez le adatbázist** és **nem hív Server Actiont közvetlenül form action attribútumon kívül**.

```tsx
'use client'
// TILOS Client Componentben:
import { createBrowserClient } from '@/lib/supabase/browser'
const supabase = createBrowserClient()
const { data } = await supabase.from('orders').select('*') // ← NEM ide tartozik
```

### Komponens kompozíció

Server Component tarthat Client Componentet; Client Component **nem** tarthat Server Componentet.

```tsx
// HELYES: Server Component az adatot lekéri, átadja Client Componentnek
export default async function QuotaSection() {
  const quota = await getQuota()
  return <QuotaBar current={quota.used} max={quota.total} /> // QuotaBar 'use client'
}
```

### Mikor Server Action

Minden mutáció (írás, törlés, módosítás) Server Action. Nincs `fetch('/api/...')` a kliensről mutációhoz.

```tsx
// form action attribútumon keresztül
<form action={placeOrder}>...</form>

// vagy Client Componentből meghívva
const result = await placeOrder(formData)
```

---

## Styling szabályok

### Tailwind

- Csak Tailwind utility classok. Nincs inline `style={{}}`, nincs külön `.css` fájl (kivétel: `globals.css` a CSS változókhoz).
- Osztályok sorrendje: layout → box model → tipográfia → szín → egyéb. (`flex`, `w-full`, `px-4`, `text-sm`, `text-muted-foreground`)
- Feltételes classok: `cn()` helper (a shadcn/ui-val együtt érkezik, `clsx` + `tailwind-merge` alapon).

```tsx
// HELYES
<div className={cn('flex items-center gap-2', isActive && 'bg-accent')}>
```

### Színek

Soha nem hardkodolt Tailwind szín (`text-blue-500`, `bg-gray-100`). Kizárólag a shadcn/ui CSS változó tokenek:

```tsx
// TILOS
<p className="text-gray-500">
<div className="bg-blue-600">

// HELYES
<p className="text-muted-foreground">
<div className="bg-primary">
```

Elérhető tokenek: `background`, `foreground`, `primary`, `primary-foreground`, `secondary`, `muted`, `muted-foreground`, `accent`, `destructive`, `border`, `input`, `ring`.

### Border radius

A shadcn/ui `--radius` CSS változót használja. Közvetlenül csak `rounded-md`, `rounded-lg`, `rounded-full` kerülhet a kódba — `rounded-[14px]` tiltott.

### shadcn/ui komponensek

A `components/ui/` mappa shadcn/ui fájljait **nem szabad módosítani**. Ha egyedi viselkedés kell, a komponenst wrappelni kell:

```tsx
// TILOS: components/ui/button.tsx módosítása
// HELYES: components/danger-button.tsx, ami Button-t wrapel
```

**TypeScript és shadcn:** A shadcn-generált fájlok `src/components/ui/tsconfig.json`-on keresztül kapnak lazább TypeScript beállítást (`exactOptionalPropertyTypes: false`), mert a shadcn CLI által generált kód nem mindig kompatibilis a legszigorúbb TypeScript flagekkel. Ez kizárólag a `components/ui/` mappára vonatkozik — az alkalmazáskód (actions, components, lib) teljes strict mode alatt marad.

**Alkalmazáskód shadcn komponensekkel:** Ha alkalmazáskódból shadcn komponenst használsz, a publikus API-ján keresztül hívd. Ne adj át `undefined`-ot olyan propnak, amelynek típusa nem tartalmaz `| undefined`-et — ezzel biztosítod, hogy az alkalmazáskód `exactOptionalPropertyTypes: true` mellett is hiba nélkül forduljon.

---

## Server Actions struktúrája

Minden Server Action (`app/actions/*.ts`) egységes szerkezetet követ: autentikáció → validáció → üzleti logika → visszatérési érték.

```ts
'use server'

import { z } from 'zod'
import { createServerClient } from '@/lib/supabase/server'
import { ActionResult } from '@/types/actions'

const PlaceOrderSchema = z.object({
  quantity: z.number().int().positive().max(10000),
})

export async function placeOrder(formData: FormData): Promise<ActionResult> {
  // 1. Auth ellenőrzés — mindig az első lépés
  const supabase = createServerClient()
  const { data: { user } } = await supabase.auth.getUser()
  if (!user) return { success: false, error: 'Unauthorized' }

  // 2. Input validáció
  const parsed = PlaceOrderSchema.safeParse({ quantity: Number(formData.get('quantity')) })
  if (!parsed.success) return { success: false, error: parsed.error.flatten().fieldErrors }

  // 3. Üzleti logika
  const { error } = await supabase.rpc('place_order', {
    org_id: user.user_metadata.organization_id,
    qty: parsed.data.quantity,
    user_id: user.id,
  })
  if (error) return { success: false, error: error.message }

  // 4. Cache invalidálás
  revalidatePath('/dashboard/history')

  return { success: true }
}
```

**Visszatérési típus — mindig `ActionResult`:**

```ts
// types/actions.ts
export type ActionResult<T = void> =
  | { success: true; data?: T }
  | { success: false; error: string | Record<string, string[]> }
```

**Szabályok:**
- Auth ellenőrzés soha nem hagyható ki, akkor sem, ha a `proxy.ts` route-szinten is véd.
- `throw` tilos Server Actionből — mindig `return { success: false, error: ... }`.
- `revalidatePath` vagy `revalidateTag` hívás minden sikeres mutáció végén kötelező.
- Server Action fájlok tetején `'use server'` direktíva, soha nem komponens fájlban inline.

---

## Supabase hívások mintái

### Melyik klienst hol szabad használni

| Kliens | Import | Hol szabad |
|---|---|---|
| Browser | `createBrowserClient()` from `@/lib/supabase/browser` | Csak `'use client'` fájlban, és csak olvasáshoz (RLS védi) |
| Server | `createServerClient()` from `@/lib/supabase/server` | Server Components, Server Actions — az aktív session alapján szűr |
| Admin | `createAdminClient()` from `@/lib/supabase/admin` | Kizárólag Server Actionsben, és csak `distributor_admin` szerepkör ellenőrzése után |

```ts
// TILOS: admin kliens Server Componentben
// app/dashboard/history/page.tsx
const supabase = createAdminClient() // ← NEM ide való

// HELYES: admin kliens Server Actionben, szerepkör-ellenőrzés után
export async function updateQuota(formData: FormData): Promise<ActionResult> {
  const supabase = createServerClient()
  const { data: { user } } = await supabase.auth.getUser()
  const profile = await getProfile(user?.id)
  if (profile?.role !== 'distributor_admin') return { success: false, error: 'Forbidden' }

  const adminSupabase = createAdminClient() // csak itt, csak ezután
  ...
}
```

### Hibakezelés

A Supabase minden hívás `{ data, error }` párral tér vissza. Az `error` mindig ellenőrizendő; `data!` (non-null assertion) tilos, ha az `error` nincs lekezelve.

```ts
// TILOS
const { data } = await supabase.from('orders').select('*')
return data! // ha error van, data null

// HELYES
const { data, error } = await supabase.from('orders').select('*')
if (error) return { success: false, error: error.message }
return { success: true, data }
```

### Típusbiztos lekérések

A lekérések Supabase generált típusokból vezetendők le, nem kézzel írott interfészekkel:

```ts
// types/database.types.ts — Supabase CLI generálja: supabase gen types typescript
import { Database } from '@/types/database.types'
type Order = Database['public']['Tables']['orders']['Row']
```

---

## Fájl- és mappaelnevezési szabályok

| Típus | Konvenció | Példa |
|---|---|---|
| Next.js oldalak, layoutok | `kebab-case`, Next.js fájlkonvenció | `app/dashboard/history/page.tsx` |
| Server Actions fájlok | `kebab-case` noun | `app/actions/orders.ts`, `app/actions/invoices.ts` |
| React komponensek | `PascalCase` | `OrderTable.tsx`, `QuotaBar.tsx` |
| shadcn/ui komponensek | `kebab-case` (shadcn konvenció) | `components/ui/data-table.tsx` |
| Lib segédfájlok | `kebab-case` | `lib/quota/calculate.ts` |
| Supabase kliensek | fix nevek | `lib/supabase/browser.ts`, `server.ts`, `admin.ts` |
| Típusfájlok | `kebab-case` | `types/actions.ts`, `types/database.types.ts` |
| Exportált függvények | `camelCase` | `placeOrder`, `updateQuota`, `retryInvoice` |
| Exportált típusok és interfészek | `PascalCase` | `ActionResult`, `OrderRowProps` |
| Konstansok | `SCREAMING_SNAKE_CASE` | `INVOICE_STATUS`, `MAX_MONTHLY_QUOTA` |

**Mappastruktúra elve:** a mappa neve leírja a felelősségi területet, nem a fájltípust. `hooks/` vagy `types/` gyűjtőmappák helyett a típus oda kerül, ahol használják.

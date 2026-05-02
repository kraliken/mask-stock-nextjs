# Build Plan — Maszk-rendelési B2B Webalkalmazás

## Unit lista build sorrendben

---

### Unit 1 — Projekt scaffold + design system

**Mit épít:**
Next.js 16+ projekt TypeScript strict móddal (`strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`), Tailwind konfiguráció, shadcn/ui inicializálás és összes szükséges komponens telepítése (`Button`, `Input`, `Sidebar` + al-komponensei, `Table`, `Form`, `Dialog`, `Badge`, `Select`, `DropdownMenu`, `Alert`, `Skeleton`, `Tooltip`, `Separator`), `globals.css` teljes design token készlettel (light + dark mód, státusz tokenek: `--success`, `--warning`, `--error`, `--info`), alapmappastruktúra (`app/`, `lib/`, `components/ui/`, `types/`), `types/actions.ts` (`ActionResult` típus).

**Függőség:** —

---

### Unit 2 — Adatbázis séma + Supabase integráció

**Mit épít:**
Supabase projekt, SQL migrációk a 4 táblához (`organizations`, `profiles`, `quotas`, `orders`) a CHECK constraintekkel együtt (`invoice_status = 'success'` csak kitöltött `billingo_invoice_id` és `billingo_invoice_url` esetén érvényes), RLS policy-k minden táblához (szervezet-szintű izoláció), `place_order()` RPC függvény (`SELECT FOR UPDATE`-tal, atomi kvóta-ellenőrzés + `orders` sor egyszerre), `reset_monthly_quotas()` tárolt eljárás (idempotens havi reset), pg_cron job (`0 0 1 * *`), `lib/supabase/browser.ts` + `server.ts` + `admin.ts` kliens fájlok, `types/database.types.ts` Supabase CLI generálással.

**Függőség:** Unit 1

---

### Unit 3 — Autentikáció + landing page + alkalmazás shell

**Mit épít:**
`proxy.ts` (session ellenőrzés, `distributor_admin` → `/admin/`, kórházi szerepkör → `/dashboard/`, hiányzó session → `/auth/login`), `app/(public)/page.tsx` (landing page bejelentkezési CTA-val), `app/(auth)/login/page.tsx` (email + jelszó form), `app/actions/auth.ts` (`signIn`, `signOut`), `app/dashboard/layout.tsx` + `app/admin/layout.tsx` (`SidebarProvider` + `SidebarInset` wrapper), `components/AppSidebar.tsx` (szerepkör-alapú navigáció: kórházi és admin menüpontok, footer kijelentkezéssel), `components/ThemeToggle.tsx` (`DropdownMenu`-alapú light/dark/system választó), seed adatok (tesztfelhasználók mindhárom szerepkörhöz, 2–3 tesztkórház).

**Függőség:** Unit 2

---

### Unit 4a — Rendelési oldal UI shell

**Mit épít:**
`lib/quota/calculate.ts` (kvótaszámítás típusdefiníciója és segédfüggvény placeholder értékkel), `components/QuotaBar.tsx` (vizuális kvóta sáv figyelmeztető státuszokkal, props-ból kapott adatokkal), `app/dashboard/order/page.tsx` (rendelési form placeholder kvóta adatokkal, nincs SSR adatlekérés, nincs Server Action bekötés — a form `action` attribútuma üres vagy letiltott).

**Függőség:** Unit 3

---

### Unit 4b — placeOrder Server Action + RPC bekötése

**Mit épít:**
`lib/quota/calculate.ts` kibővítése valódi számítási logikával (`base_quota + extra_granted - used_amount`), `app/dashboard/order/page.tsx` frissítése SSR kvóta fetch-csel, `app/actions/orders.ts` `placeOrder()` Server Action: Zod validáció, ÁFA-logika (HU → `vat_rate = 0.27`, EU jóváhagyott adószámmal → `0`, EU jóváhagyatlan adószámmal → visszautasítás hibával), `place_order()` RPC hívás (`invoice_status = 'pending'`, Billingo hívás nélkül), `revalidatePath('/dashboard/history')` — a 4a-ban megépített UI-hoz bekötve.

**Függőség:** Unit 4a

---

### Unit 5a — Rendelési előzmények UI shell

**Mit épít:**
`app/dashboard/history/page.tsx` (placeholder rendelési adatokkal, nincs valódi Supabase lekérés), `components/OrderHistoryTable.tsx` (dátum, mennyiség, ÁFA-kulcs, `invoice_status` badge `CheckCircle2`/`Clock`/`AlertCircle` ikonnal, Billingo link placeholder `success` státuszhoz).

**Függőség:** Unit 4a

---

### Unit 5b — Rendelési előzmények SSR adatlekérés bekötése

**Mit épít:**
`app/dashboard/history/page.tsx` frissítése: placeholder adatok cseréje valódi Supabase lekéréssel (a bejelentkezett felhasználó szervezetének rendelései, csökkenő `created_at` sorrendben, RLS-szűrt szerver klienssel).

**Függőség:** Unit 4b, Unit 5a

---

### Unit 6 — Billingo integráció

**Mit épít:**
`lib/billingo/client.ts` (Billingo REST API kliens, API key env változóból), `lib/billingo/invoice.ts` (`createInvoice()` függvény, ÁFA-kulcs és kórház-adatok alapján), `placeOrder()` kiterjesztése: Billingo hívás a rendelés rögzítése után (siker → `invoice_status = 'success'`, `billingo_invoice_id`, `billingo_invoice_url` mentés; hiba → `invoice_status = 'failed'`, `invoice_error` mentés), Billingo letöltési link aktiválása az előzmény táblában (`ExternalLink` ikon, új ablakban nyílik).

**Függőség:** Unit 5b

---

### Unit 7 — Admin panel: kórházak + kvóta kezelés

**Mit épít:**
`app/admin/hospitals/page.tsx` (összes kórház listája: ország, EU adószám státusz, aktuális kvóta felhasználás, felhasználókezelés belépési pontja), `app/admin/quotas/page.tsx` (`base_quota` + `extra_granted` szerkesztés kórházanként), `app/actions/quotas.ts` `updateQuota()` Server Action (10 000-es összkorlát ellenőrzés minden mentésnél: a többi kórház aktuális `base_quota + extra_granted` összege + az új érték ≤ 10 000).

**Függőség:** Unit 3

---

### Unit 8 — Admin panel: rendelési lista + számla újragenerálás

**Mit épít:**
`app/admin/orders/page.tsx` (összes kórház rendeléseinek listája szűrőkkel: dátum, kórház, mennyiség; `invoice_status` badge; `invoice_error` szöveg `failed` státuszú sorokban), `app/actions/invoices.ts` `retryInvoice(orderId)` Server Action (Billingo API újrahívás, eredmény frissítés, `revalidatePath('/admin/orders')`), újragenerálás gomb (`RefreshCw` ikon) `failed` státuszú sorokhoz.

**Függőség:** Unit 6, Unit 7

---

### Unit 9 — Kórházi admin: felhasználókezelés

**Mit épít:**
`app/dashboard/users/page.tsx` (a bejelentkezett `hospital_admin` szervezetéhez tartozó felhasználók listája, szerepkör badge-ekkel), `app/actions/users.ts` `createHospitalUser()` (Supabase Admin API meghívó + profil létrehozás `organization_id`-val és szerepkörrel) + `deleteHospitalUser()` (Supabase Auth törlés + profil törlés), felhasználó-hozzáadás form (`UserPlus` ikon gombbal nyíló dialog: email, név, szerepkör Select), törlés megerősítő dialog (`Trash2` ikon).

**Függőség:** Unit 3

---

## Összefoglalás

| # | Unit neve | Kulcs függőség |
|---|---|---|
| 1 | Projekt scaffold + design system | — |
| 2 | Adatbázis séma + Supabase integráció | 1 |
| 3 | Auth + landing + app shell | 2 |
| 4a | Rendelési oldal UI shell | 3 |
| 4b | placeOrder Server Action + RPC bekötése | 4a |
| 5a | Rendelési előzmények UI shell | 4a |
| 5b | Rendelési előzmények SSR adatlekérés bekötése | 4b, 5a |
| 6 | Billingo integráció | 5b |
| 7 | Admin: kórházak + kvóta kezelés | 3 |
| 8 | Admin: rendelések + számla újragenerálás | 6, 7 |
| 9 | Kórházi admin: felhasználókezelés | 3 |

Unit 7 és 9 Unit 3 után párhuzamosan is indítható — mindkettő független a kórházi rendelési folyamattól (4a–6). Unit 8 az egyetlen, amelyik két ágra vár (6 és 7). Az 5a Unit 4a után azonnal indítható, nem kell megvárni a 4b-t.

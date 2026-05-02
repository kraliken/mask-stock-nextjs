# UI Context — Maszk-rendelési B2B Webalkalmazás

Letisztult, professzionális, technikai. Light és dark mód. Kórházi dolgozók és adminisztrátorok számára tervezett — nem barátságos/játékos, hanem áttekinthető és funkcionális.

Stack: Tailwind CSS + shadcn/ui. A tokenek CSS változókként élnek a `globals.css`-ben, a shadcn/ui konvenciója szerint.

---

## Színpaletta

### Alap tokenek

| Token | Light | Dark | Felhasználás |
|---|---|---|---|
| `--background` | `#F8F9FB` | `#0C0C0E` | Oldalháttér |
| `--foreground` | `#111318` | `#F2F2F4` | Elsődleges szöveg |
| `--card` | `#FFFFFF` | `#141417` | Kártyák, panelek háttere |
| `--card-foreground` | `#111318` | `#F2F2F4` | Kártyán belüli szöveg |
| `--popover` | `#FFFFFF` | `#1A1A1E` | Dropdown, tooltip háttér |
| `--popover-foreground` | `#111318` | `#F2F2F4` | Dropdown szöveg |
| `--border` | `#E2E4E9` | `#26262C` | Elválasztók, keretek |
| `--input` | `#E2E4E9` | `#26262C` | Input mező keret |
| `--ring` | `#2563EB` | `#3B82F6` | Fókusz gyűrű |

### Primer és másodlagos

| Token | Light | Dark | Felhasználás |
|---|---|---|---|
| `--primary` | `#1D4ED8` | `#3B82F6` | CTA gombok, aktív navigáció, linkek |
| `--primary-foreground` | `#FFFFFF` | `#FFFFFF` | Szöveg primary háttéren |
| `--secondary` | `#F1F3F7` | `#1E1E24` | Másodlagos felületek, kiemelés nélküli háttér |
| `--secondary-foreground` | `#1E293B` | `#A1A1AA` | Szöveg secondary háttéren |
| `--muted` | `#F4F4F6` | `#1C1C21` | Disabled állapotok, inaktív területek |
| `--muted-foreground` | `#6B7280` | `#71717A` | Segédszöveg, placeholder, metaadat |
| `--accent` | `#EFF4FF` | `#1B2B4A` | Hover állapot, kiemelt sor háttér |
| `--accent-foreground` | `#1D4ED8` | `#93C5FD` | Szöveg accent háttéren |

### Destruktív

| Token | Light | Dark | Felhasználás |
|---|---|---|---|
| `--destructive` | `#DC2626` | `#EF4444` | Törlés, kritikus hiba |
| `--destructive-foreground` | `#FFFFFF` | `#FFFFFF` | Szöveg destructive háttéren |

### Státusz tokenek

Ezek nem shadcn/ui alaptokenek — a `globals.css`-hez kell hozzáadni, és Tailwind utility classként kell definiálni (`text-success`, `bg-success`, stb.).

| Token | Light | Dark | Felhasználás |
|---|---|---|---|
| `--success` | `#16A34A` | `#22C55E` | Sikeres rendelés, `invoice_status = success` |
| `--success-bg` | `#F0FDF4` | `#14291E` | Zöld badge/chip háttér |
| `--warning` | `#D97706` | `#F59E0B` | Függő számla, `invoice_status = pending` |
| `--warning-bg` | `#FFFBEB` | `#2A2009` | Sárga badge/chip háttér |
| `--error` | `#DC2626` | `#EF4444` | Hibás számla, `invoice_status = failed`, validációs hiba |
| `--error-bg` | `#FEF2F2` | `#2A1010` | Piros badge/chip háttér |
| `--info` | `#0369A1` | `#38BDF8` | Semleges információs üzenet |
| `--info-bg` | `#F0F9FF` | `#0C1F2E` | Kék badge/chip háttér |

---

## Tipográfia

### Betűcsalád

| Szerepe | Font | Fallback |
|---|---|---|
| Minden szöveg | `Geist` | `Inter`, `system-ui`, `sans-serif` |
| Kód, ID-k, számlaszámok | `Geist Mono` | `ui-monospace`, `monospace` |

Geist a Next.js 16 alapértelmezett fontja (`next/font/google`-n keresztül). Mono változat az azonosítókhoz és számokhoz (kvóta értékek, Billingo számlaszám, rendelési ID).

### Méretek és súlyok

| Szerepe | Méret | Súly | Tailwind class |
|---|---|---|---|
| Oldal cím (h1) | 24px | 600 | `text-2xl font-semibold` |
| Szekció cím (h2) | 18px | 600 | `text-lg font-semibold` |
| Kártya cím (h3) | 15px | 500 | `text-[15px] font-medium` |
| Törzs szöveg | 14px | 400 | `text-sm` |
| Segédszöveg, metaadat | 12px | 400 | `text-xs text-muted-foreground` |
| Gomb szöveg | 14px | 500 | `text-sm font-medium` |
| Táblázat fejléc | 12px | 500 | `text-xs font-medium text-muted-foreground uppercase tracking-wide` |
| Táblázat cella | 14px | 400 | `text-sm` |
| Számok, ID-k | 13px | 400 | `text-[13px] font-mono` |
| Badge / chip | 11px | 500 | `text-[11px] font-medium` |

### Szabályok

- Szöveg kontraszt: minimum 4.5:1 arány (WCAG AA) normál szövegnél.
- Heading hierarchia: max 2 szint egy oldalon. Admin táblanézeteknél általában csak h2 + táblázat fejléc.
- Számokat (kvóta, mennyiség, összeget) mindig `font-mono`-val jelenítsd meg — vizuálisan könnyebben párosítható.

---

## Border Radius skála

Technikai, enyhén lekerekített. Nem pill-szerű, nem szögletes.

| Token | Érték | Tailwind class | Felhasználás |
|---|---|---|---|
| `--radius-sm` | `4px` | `rounded` | Input mezők, kis badge-ek |
| `--radius-md` | `6px` | `rounded-md` | Gombok, dropdown elemek |
| `--radius-lg` | `8px` | `rounded-lg` | Kártyák, panelek, dialóg ablakok |
| `--radius-xl` | `12px` | `rounded-xl` | Modal, nagy kártyák (ritka) |
| `--radius-full` | `9999px` | `rounded-full` | Kizárólag státusz dot-okhoz (●) és avatar-okhoz |

A shadcn/ui `--radius` változója `6px`-re (`0.375rem`) állítandó — ez a `rounded-md` értéke, ami az alap komponens-méret.

---

## Accent szín variánsok

Az egyetlen kromatikus szín a kék (`--primary`). Minden más felület semleges szürke.

| Variáns | Light | Dark | Mikor |
|---|---|---|---|
| Primary action | `#1D4ED8` | `#3B82F6` | Elsődleges CTA gomb (`Rendelés leadása`, `Mentés`) |
| Primary hover | `#1E40AF` | `#2563EB` | Primary gomb hover |
| Primary subtle | `#EFF4FF` | `#1B2B4A` | Aktív navigációs elem háttér, kiemelt sor |
| Link | `#2563EB` | `#60A5FA` | Billingo számla link, táblázat action link |
| Link hover | `#1D4ED8` | `#93C5FD` | Link hover |

Más színes accent (pl. teal, indigo) nem kerül a rendszerbe. A státusz színek (zöld/sárga/piros) kizárólag státuszjelzésre valók, nem dekorációra.

---

## globals.css sablon

```css
@layer base {
  :root {
    --background: 248 249 251;       /* #F8F9FB */
    --foreground: 17 19 24;          /* #111318 */
    --card: 255 255 255;             /* #FFFFFF */
    --card-foreground: 17 19 24;
    --popover: 255 255 255;
    --popover-foreground: 17 19 24;
    --primary: 29 78 216;            /* #1D4ED8 */
    --primary-foreground: 255 255 255;
    --secondary: 241 243 247;        /* #F1F3F7 */
    --secondary-foreground: 30 41 59;
    --muted: 244 244 246;            /* #F4F4F6 */
    --muted-foreground: 107 114 128; /* #6B7280 */
    --accent: 239 244 255;           /* #EFF4FF */
    --accent-foreground: 29 78 216;
    --destructive: 220 38 38;        /* #DC2626 */
    --destructive-foreground: 255 255 255;
    --border: 226 228 233;           /* #E2E4E9 */
    --input: 226 228 233;
    --ring: 37 99 235;               /* #2563EB */
    --radius: 0.375rem;              /* 6px */

    --success: 22 163 74;            /* #16A34A */
    --success-bg: 240 253 244;       /* #F0FDF4 */
    --warning: 217 119 6;            /* #D97706 */
    --warning-bg: 255 251 235;       /* #FFFBEB */
    --error: 220 38 38;              /* #DC2626 */
    --error-bg: 254 242 242;         /* #FEF2F2 */
    --info: 3 105 161;               /* #0369A1 */
    --info-bg: 240 249 255;          /* #F0F9FF */
  }

  .dark {
    --background: 12 12 14;          /* #0C0C0E */
    --foreground: 242 242 244;       /* #F2F2F4 */
    --card: 20 20 23;                /* #141417 */
    --card-foreground: 242 242 244;
    --popover: 26 26 30;             /* #1A1A1E */
    --popover-foreground: 242 242 244;
    --primary: 59 130 246;           /* #3B82F6 */
    --primary-foreground: 255 255 255;
    --secondary: 30 30 36;           /* #1E1E24 */
    --secondary-foreground: 161 161 170;
    --muted: 28 28 33;               /* #1C1C21 */
    --muted-foreground: 113 113 122; /* #71717A */
    --accent: 27 43 74;              /* #1B2B4A */
    --accent-foreground: 147 197 253; /* #93C5FD */
    --destructive: 239 68 68;        /* #EF4444 */
    --destructive-foreground: 255 255 255;
    --border: 38 38 44;              /* #26262C */
    --input: 38 38 44;
    --ring: 59 130 246;              /* #3B82F6 */

    --success: 34 197 94;            /* #22C55E */
    --success-bg: 20 41 30;          /* #14291E */
    --warning: 245 158 11;           /* #F59E0B */
    --warning-bg: 42 32 9;           /* #2A2009 */
    --error: 239 68 68;              /* #EF4444 */
    --error-bg: 42 16 16;            /* #2A1010 */
    --info: 56 189 248;              /* #38BDF8 */
    --info-bg: 12 31 46;             /* #0C1F2E */
  }
}
```

---

## Layout Patterns

### Alap struktúra

Az alkalmazás minden auth-védett oldala `SidebarProvider` + `SidebarInset` elrendezést használ. A sidebar bal oldalon rögzített, a főtartalom a `SidebarInset`-ben renderelődik.

```
SidebarProvider
├── AppSidebar              ← szerepkör-alapú navigáció
└── SidebarInset
    ├── header              ← SidebarTrigger + témaváltó
    └── main                ← oldal tartalom
```

### Sidebar komponens hierarchia

```tsx
<SidebarProvider>
  <AppSidebar />
  <SidebarInset>
    <header className="flex h-14 items-center gap-2 border-b px-4">
      <SidebarTrigger />
      <div className="ml-auto">
        <ThemeToggle />   {/* DropdownMenu-alapú témaváltó */}
      </div>
    </header>
    <main className="p-6">{children}</main>
  </SidebarInset>
</SidebarProvider>
```

### AppSidebar belső struktúra

```tsx
<Sidebar collapsible="icon">
  <SidebarHeader>
    {/* cég logó / név */}
  </SidebarHeader>
  <SidebarContent>
    <SidebarGroup>
      <SidebarGroupLabel>Navigáció</SidebarGroupLabel>
      <SidebarMenu>
        {navItems.map(item => (
          <SidebarMenuItem key={item.href}>
            <SidebarMenuButton asChild isActive={pathname === item.href}>
              <Link href={item.href}>
                <item.icon />
                <span>{item.label}</span>
              </Link>
            </SidebarMenuButton>
          </SidebarMenuItem>
        ))}
      </SidebarMenu>
    </SidebarGroup>
  </SidebarContent>
  <SidebarFooter>
    {/* bejelentkezett felhasználó neve + kijelentkezés */}
  </SidebarFooter>
  <SidebarRail />
</Sidebar>
```

### Szerepkör szerinti navigációs menüpontok

| Útvonal | Label | Szerepkör |
|---|---|---|
| `/dashboard/order` | Rendelés leadása | `hospital_staff`, `hospital_admin` |
| `/dashboard/history` | Rendelési előzmények | `hospital_staff`, `hospital_admin` |
| `/dashboard/users` | Felhasználók | `hospital_admin` |
| `/admin/hospitals` | Kórházak | `distributor_admin` |
| `/admin/orders` | Rendelések | `distributor_admin` |
| `/admin/quotas` | Kvóták | `distributor_admin` |

A `navItems` tömböt szerver oldalon, a bejelentkezett felhasználó szerepköre alapján kell összeállítani — ne a kliensen szűrj.

### Sidebar variáns és viselkedés

| Beállítás | Érték | Indok |
|---|---|---|
| `collapsible` | `"icon"` | Összecsukva ikonok maradnak láthatók — asztali használathoz |
| `variant` | `"sidebar"` (alapértelmezett) | Rögzített oldalsáv, nem lebegő |
| Keyboard shortcut | `Ctrl+B` / `Cmd+B` | shadcn/ui alapértelmezés, megtartandó |

---

## Icon Library

Lucide React (`lucide-react`) — a shadcn/ui alapértelmezett ikonkönyvtára. Minden ikonhoz egységes méret: `size={16}` gombokban és navigációban, `size={14}` badge-ekben és segédszöveg mellett.

### Navigációs ikonok

| Menüpont | Ikon | Import |
|---|---|---|
| Rendelés leadása | `ShoppingCart` | `lucide-react` |
| Rendelési előzmények | `ClipboardList` | `lucide-react` |
| Felhasználók | `Users` | `lucide-react` |
| Kórházak | `Building2` | `lucide-react` |
| Rendelések (admin) | `PackageCheck` | `lucide-react` |
| Kvóták | `BarChart3` | `lucide-react` |

### Státusz ikonok

| Státusz | Ikon | Szín token |
|---|---|---|
| `invoice_status = success` | `CheckCircle2` | `text-success` |
| `invoice_status = pending` | `Clock` | `text-warning` |
| `invoice_status = failed` | `AlertCircle` | `text-error` |
| Kvóta korláthoz közel | `AlertTriangle` | `text-warning` |
| Kvóta kimerítve | `XCircle` | `text-error` |

### Akció ikonok

| Akció | Ikon |
|---|---|
| Számla letöltése (Billingo link) | `ExternalLink` |
| Számla újragenerálása | `RefreshCw` |
| Felhasználó hozzáadása | `UserPlus` |
| Felhasználó törlése | `UserMinus` |
| Kvóta szerkesztése | `SlidersHorizontal` |
| Mentés / megerősítés | `Save` |
| Törlés megerősítve | `Trash2` |
| Bejelentkezés | `LogIn` |
| Kijelentkezés | `LogOut` |
| Témaváltó (light) | `Sun` |
| Témaváltó (dark) | `Moon` |
| Témaváltó (system) | `Monitor` |
| Sidebar összecsukás | `PanelLeft` (shadcn `SidebarTrigger` alapértelmezés) |

---

## Component Library Konvenciók

A projektben használt shadcn/ui komponensek és felhasználási területük. Minden komponens a `components/ui/` mappából importálandó. Közvetlen módosítás tilos — wrappert írj, ha egyedi viselkedés szükséges.

| Komponens | Felhasználási terület | Megjegyzés |
|---|---|---|
| `Sidebar` és al-komponensei | Minden auth-védett oldal navigációja | Lásd Layout Patterns szekció |
| `Table`, `TableHeader`, `TableRow`, `TableCell` | Rendelési előzmények, admin rendelés- és kvótalista | Szerver Componentben renderelendő, adat SSR-rel |
| `Badge` | `invoice_status` megjelenítése, szerepkör-jelzők | Változó: `outline` (pending), `default` (success), `destructive` (failed) |
| `Dialog`, `DialogContent`, `DialogFooter` | Törlés megerősítése, számla újragenerálás megerősítése | Mindig legyen `DialogTitle` — akadálymentesség |
| `Form`, `FormField`, `FormItem`, `FormMessage` | Rendelési form, felhasználó hozzáadása/szerkesztése | `react-hook-form` + `zod` resolver kötelező |
| `Input` | Szöveges és számértékes beviteli mezők | `type="number"` kvóta és mennyiség mezőknél |
| `Button` | Minden kattintható akció | Variant: `default` (CTA), `outline` (másodlagos), `destructive` (törlés), `ghost` (ikon gomb) |
| `DropdownMenu` | Témaváltó, felhasználói menü (kijelentkezés) | Ne használd egyszerű navigációhoz — arra `Link` kell |
| `Select` | Szerepkör-választó (felhasználó hozzáadásnál), szűrők | `FormField`-en belül `react-hook-form`-mal |
| `Separator` | Szekciók vizuális elválasztása sidebarban, dialógban | `<Separator className="my-4" />` |
| `Skeleton` | Adattöltési állapot táblázatoknál, kvóta kijelzőnél | Szerver Component streaming loading state-hez |
| `Tooltip` | Ikon gombok felirata, csonkított szöveg teljes tartalma | Mindig legyen `TooltipProvider` a layout rootban |
| `Alert`, `AlertDescription` | Kvóta-túllépési figyelmeztetés, számla hiba üzenet | Variant: `destructive` hibához, alapértelmezett infóhoz |

### Badge variáns — invoice_status

```tsx
const statusVariant = {
  success: 'default',      // zöld háttér (--success token)
  pending: 'outline',      // sárga keret (--warning token)
  failed: 'destructive',   // piros háttér (--error token)
} as const

<Badge variant={statusVariant[order.invoice_status]}>
  {order.invoice_status}
</Badge>
```

### Button méret konvenció

| Kontextus | Méret | Class |
|---|---|---|
| Elsődleges CTA (Rendelés leadása) | default | `<Button>` |
| Táblázat sor akció | small | `<Button size="sm">` |
| Ikon gomb (navbar, tooltip-os) | icon | `<Button size="icon" variant="ghost">` |
| Dialóg megerősítő gomb | default | `<Button>` |

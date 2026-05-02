# Spec — Unit 1: Projekt scaffold + design system

## Cél

Unit 1 végén létezik egy TypeScript strict módban futó Next.js 16 projekt, teljes projekt-specifikus design tokenekkel (`globals.css` — light + dark + státusz tokenek oklch formátumban, Tailwind v4 kompatibilis struktúrában), az összes szükséges shadcn/ui komponenssel telepítve, és a `types/actions.ts` `ActionResult<T>` típussal — ez az alap, amire minden következő unit épít anélkül, hogy csomagokat kellene telepíteni vagy a CSS tokenkészletet bővíteni.

---

## Design

### Vizuális döntések

Ebben a unitban nincs renderelt alkalmazás UI — kizárólag infrastruktúra épül. A design tokenek helyessége böngésző DevTools-ban ellenőrizhető: a CSS custom property értékek legyenek az `ui-context.md`-ben megadott hex értékeknek megfelelő oklch konverziók.

### Strukturális döntések

| Fájl | Státusz | Mit változtat |
|---|---|---|
| `tsconfig.json` | Módosul | `noUncheckedIndexedAccess` + `exactOptionalPropertyTypes` hozzáadva |
| `src/app/globals.css` | Teljes csere | Projekt-specifikus design tokenek + státusz tokenek oklch formátumban |
| `src/types/actions.ts` | Új fájl | `ActionResult<T>` típus |
| `src/components/ui/*.tsx` | Új fájlok | shadcn/ui komponensek (shadcn CLI generálja) |
| `src/lib/utils.ts` | Érintetlen | Nem módosul |
| `src/app/layout.tsx` | Érintetlen | Nem módosul (`next-themes` Unit 3 feladata) |
| `src/app/page.tsx` | Érintetlen | Nem módosul |

A `src/types/` mappa létrehozandó. Minden más szükséges mappa (`src/app/`, `src/lib/`, `src/components/ui/`) már létezik.

**Logika ebben a unitban:** nincs — csak típusdefiníció és konfiguráció.

---

## Implementáció

### 1. TypeScript strict mode

**Érintett fájl:** `tsconfig.json`

A meglévő `compilerOptions` blokkhoz hozzáadandó két kulcs:

```json
"noUncheckedIndexedAccess": true,
"exactOptionalPropertyTypes": true
```

A `strict: true` már jelen van — nem változik.

**Edge case — `exactOptionalPropertyTypes`:** Az opcionális property-k (`bar?: string`) típusa `string | undefined` lesz, de explicit `undefined` értékadás csak akkor engedett, ha a típus tartalmazza az `| undefined`-et. Unit 1-ben nincs kód, ami ezt megsérti, de Unit 3-tól figyelni kell rá Server Action visszatérési értékeknél és komponens propsoknál.

**Edge case — `noUncheckedIndexedAccess`:** Array és object index hozzáférések visszatérési típusa `T | undefined` lesz `T` helyett (`arr[0]` típusa `string | undefined`, ha `arr: string[]`). A jövőbeli unitokban explicit `?? fallback` vagy type narrowing szükséges.

---

### 2. `globals.css` — projekt design tokenek

**Érintett fájl:** `src/app/globals.css`

A teljes fájl lecserélendő. A Tailwind v4 import struktúra megmarad, a tokenek az `ui-context.md` hex értékeinek oklch konverzióit tartalmazzák.

**Megjegyzés — shadcn import felülírás:** Az `@import "shadcn/tailwind.css"` behúzza a shadcn default color változókat. Az utána következő `:root` és `.dark` blokkok CSS cascade szerint felülírják ezeket — nem kell törölni a shadcn importot.

**Teljes `globals.css` tartalom:**

```css
@import "tailwindcss";
@import "tw-animate-css";
@import "shadcn/tailwind.css";

@custom-variant dark (&:is(.dark *));

@theme inline {
  --color-background: var(--background);
  --color-foreground: var(--foreground);
  --font-sans: var(--font-geist-sans);
  --font-mono: var(--font-geist-mono);

  --color-card: var(--card);
  --color-card-foreground: var(--card-foreground);
  --color-popover: var(--popover);
  --color-popover-foreground: var(--popover-foreground);
  --color-primary: var(--primary);
  --color-primary-foreground: var(--primary-foreground);
  --color-secondary: var(--secondary);
  --color-secondary-foreground: var(--secondary-foreground);
  --color-muted: var(--muted);
  --color-muted-foreground: var(--muted-foreground);
  --color-accent: var(--accent);
  --color-accent-foreground: var(--accent-foreground);
  --color-destructive: var(--destructive);
  --color-destructive-foreground: var(--destructive-foreground);
  --color-border: var(--border);
  --color-input: var(--input);
  --color-ring: var(--ring);

  --color-success: var(--success);
  --color-success-bg: var(--success-bg);
  --color-warning: var(--warning);
  --color-warning-bg: var(--warning-bg);
  --color-error: var(--error);
  --color-error-bg: var(--error-bg);
  --color-info: var(--info);
  --color-info-bg: var(--info-bg);

  --color-sidebar: var(--sidebar);
  --color-sidebar-foreground: var(--sidebar-foreground);
  --color-sidebar-primary: var(--sidebar-primary);
  --color-sidebar-primary-foreground: var(--sidebar-primary-foreground);
  --color-sidebar-accent: var(--sidebar-accent);
  --color-sidebar-accent-foreground: var(--sidebar-accent-foreground);
  --color-sidebar-border: var(--sidebar-border);
  --color-sidebar-ring: var(--sidebar-ring);

  /* ui-context.md által előírt pontos pixel értékek */
  --radius-sm: 0.25rem;   /* 4px  — Input, kis badge */
  --radius-md: 0.375rem;  /* 6px  — Button, dropdown */
  --radius-lg: 0.5rem;    /* 8px  — Card, panel, dialog */
  --radius-xl: 0.75rem;   /* 12px — Modal, nagy kártya */
}

:root {
  --background: oklch(0.979 0.003 252);        /* #F8F9FB */
  --foreground: oklch(0.128 0.011 261);        /* #111318 */
  --card: oklch(1 0 0);                        /* #FFFFFF */
  --card-foreground: oklch(0.128 0.011 261);   /* #111318 */
  --popover: oklch(1 0 0);                     /* #FFFFFF */
  --popover-foreground: oklch(0.128 0.011 261);
  --primary: oklch(0.488 0.243 264);           /* #1D4ED8 */
  --primary-foreground: oklch(1 0 0);
  --secondary: oklch(0.954 0.009 255);         /* #F1F3F7 */
  --secondary-foreground: oklch(0.208 0.034 261); /* #1E293B */
  --muted: oklch(0.960 0.003 277);             /* #F4F4F6 */
  --muted-foreground: oklch(0.530 0.017 264);  /* #6B7280 */
  --accent: oklch(0.965 0.024 252);            /* #EFF4FF */
  --accent-foreground: oklch(0.488 0.243 264); /* #1D4ED8 */
  --destructive: oklch(0.577 0.245 27);        /* #DC2626 */
  --destructive-foreground: oklch(1 0 0);      /* #FFFFFF */
  --border: oklch(0.906 0.013 256);            /* #E2E4E9 */
  --input: oklch(0.906 0.013 256);             /* #E2E4E9 */
  --ring: oklch(0.546 0.245 263);              /* #2563EB */
  --radius: 0.375rem;                          /* 6px — shadcn alap változó */

  --success: oklch(0.582 0.171 148);           /* #16A34A */
  --success-bg: oklch(0.988 0.018 148);        /* #F0FDF4 */
  --warning: oklch(0.666 0.179 63);            /* #D97706 */
  --warning-bg: oklch(0.992 0.019 97);         /* #FFFBEB */
  --error: oklch(0.577 0.245 27);              /* #DC2626 */
  --error-bg: oklch(0.972 0.015 19);           /* #FEF2F2 */
  --info: oklch(0.497 0.133 235);              /* #0369A1 */
  --info-bg: oklch(0.979 0.009 224);           /* #F0F9FF */

  --sidebar: oklch(0.979 0.003 252);
  --sidebar-foreground: oklch(0.128 0.011 261);
  --sidebar-primary: oklch(0.488 0.243 264);
  --sidebar-primary-foreground: oklch(1 0 0);
  --sidebar-accent: oklch(0.965 0.024 252);
  --sidebar-accent-foreground: oklch(0.488 0.243 264);
  --sidebar-border: oklch(0.906 0.013 256);
  --sidebar-ring: oklch(0.546 0.245 263);
}

.dark {
  --background: oklch(0.085 0.003 270);        /* #0C0C0E */
  --foreground: oklch(0.955 0.002 286);        /* #F2F2F4 */
  --card: oklch(0.108 0.004 286);              /* #141417 */
  --card-foreground: oklch(0.955 0.002 286);
  --popover: oklch(0.135 0.006 285);           /* #1A1A1E */
  --popover-foreground: oklch(0.955 0.002 286);
  --primary: oklch(0.623 0.214 260);           /* #3B82F6 */
  --primary-foreground: oklch(1 0 0);
  --secondary: oklch(0.145 0.008 283);         /* #1E1E24 */
  --secondary-foreground: oklch(0.678 0.005 286); /* #A1A1AA */
  --muted: oklch(0.138 0.006 283);             /* #1C1C21 */
  --muted-foreground: oklch(0.545 0.006 286);  /* #71717A */
  --accent: oklch(0.204 0.052 262);            /* #1B2B4A */
  --accent-foreground: oklch(0.796 0.109 255); /* #93C5FD */
  --destructive: oklch(0.704 0.191 22);        /* #EF4444 */
  --destructive-foreground: oklch(1 0 0);
  --border: oklch(0.183 0.009 282);            /* #26262C */
  --input: oklch(0.183 0.009 282);             /* #26262C */
  --ring: oklch(0.623 0.214 260);              /* #3B82F6 */

  --success: oklch(0.723 0.190 149);           /* #22C55E */
  --success-bg: oklch(0.177 0.035 163);        /* #14291E */
  --warning: oklch(0.750 0.183 65);            /* #F59E0B */
  --warning-bg: oklch(0.183 0.036 77);         /* #2A2009 */
  --error: oklch(0.704 0.191 22);              /* #EF4444 */
  --error-bg: oklch(0.172 0.043 21);           /* #2A1010 */
  --info: oklch(0.788 0.118 212);              /* #38BDF8 */
  --info-bg: oklch(0.157 0.030 229);           /* #0C1F2E */

  --sidebar: oklch(0.108 0.004 286);
  --sidebar-foreground: oklch(0.955 0.002 286);
  --sidebar-primary: oklch(0.623 0.214 260);
  --sidebar-primary-foreground: oklch(1 0 0);
  --sidebar-accent: oklch(0.204 0.052 262);
  --sidebar-accent-foreground: oklch(0.796 0.109 255);
  --sidebar-border: oklch(0.183 0.009 282);
  --sidebar-ring: oklch(0.623 0.214 260);
}

@layer base {
  * {
    @apply border-border outline-ring/50;
  }
  body {
    @apply bg-background text-foreground;
  }
  html {
    @apply font-sans;
  }
}
```

**Edge case — `--destructive-foreground` explicit beállítása:** A `@import "shadcn/tailwind.css"` nem minden shadcn verziónál definiálja ezt a változót. A Button `destructive` variáns `text-destructive-foreground`-ot használ, ezért explicit beállítás szükséges mindkét módban (`oklch(1 0 0)`).

**Edge case — chart tokenek eltávolítása:** A projekt nem használ chart komponenst, ezért a `--chart-1` … `--chart-5` változók és a hozzájuk tartozó `@theme inline` mappingok nem kerülnek be. A shadcn Chart komponens sincs telepítve.

---

### 3. shadcn/ui komponensek telepítése

**Érintett mappa:** `src/components/ui/`

A `button` komponens már telepítve van. A maradék komponensek egyszerre telepítendők:

```bash
npx shadcn@latest add input sidebar table form dialog badge select dropdown-menu alert skeleton tooltip separator
```

**Automatikusan telepített peer dependenciák** (a `form` komponens igényli, shadcn CLI kezeli):
- `react-hook-form`
- `@hookform/resolvers`

Ezek Unit 4b-ban lesznek ténylegesen felhasználva — Unit 1-ben csak a csomag kerül be a `package.json`-ba.

**Edge case — `sidebar` alkomponensek:** A shadcn Sidebar parancs egyetlen `src/components/ui/sidebar.tsx` fájlba telepíti az összes alkomponenst (`SidebarProvider`, `SidebarInset`, `SidebarContent`, `SidebarHeader`, `SidebarFooter`, `SidebarMenu`, `SidebarMenuItem`, `SidebarMenuButton`, `SidebarTrigger`, `SidebarRail` stb.). Ez az expected viselkedés.

**Edge case — `tooltip` és `TooltipProvider`:** A `Tooltip` komponens csak `TooltipProvider`-en belül működik. A provider a gyökér layoutba kerül majd Unit 3-ban — Unit 1-ben nem kell a `layout.tsx`-hez nyúlni.

**Edge case — `form` és `zod`:** A `form` shadcn komponens telepítése automatikusan behúzza a `react-hook-form`-ot, de a `zod`-ot nem. A `zod` Unit 4b-ban kerül telepítésre, amikor első ízben szükséges.

---

### 4. `types/actions.ts` — ActionResult típus

**Érintett fájl:** `src/types/actions.ts` (új fájl, új mappa)

```ts
export type ActionResult<T = void> =
  | { success: true; data?: T }
  | { success: false; error: string | Record<string, string[]> }
```

Ez a típus minden Server Action visszatérési értéke lesz Unit 3-tól. Az `exactOptionalPropertyTypes` flag figyelembevételével: `data?: T` azt jelenti, hogy `data` vagy `T` típusú, vagy egyáltalán nem szerepel a visszatérési értékben — explicit `undefined` átadása `{ success: true, data: undefined }` formában type errort okoz, ha `T` nem tartalmazza az `| undefined`-et. Ez szándékos.

---

## Függőségek

**Telepítendő csomagok:**

| Csomag | Verzió | Forrás |
|---|---|---|
| `react-hook-form` | shadcn CLI által meghatározott legújabb kompatibilis | shadcn `form` add |
| `@hookform/resolvers` | shadcn CLI által meghatározott | shadcn `form` add |

**Nem telepítendők Unit 1-ben:**
- `next-themes` — Unit 3 feladat
- `zod` — Unit 4b feladat
- `@supabase/supabase-js` — Unit 2 feladat

**Environment változók:** nincs — Unit 1 nem igényel env változókat.

**Supabase migrációk:** nincs — Unit 1 nem érinti az adatbázist.

---

## Ellenőrzési lista

- [ ] `tsconfig.json`-ban szerepel `"noUncheckedIndexedAccess": true`
- [ ] `tsconfig.json`-ban szerepel `"exactOptionalPropertyTypes": true`
- [ ] `npx tsc --noEmit` az alkalmazáskódban nincs TypeScript hiba; a `src/components/ui/` shadcn-generált fájlaiban előforduló ismert shadcn–TypeScript inkompatibilitás (pl. TS2375 `dropdown-menu.tsx`-ben) elfogadott és nem szükséges javítani
- [ ] `src/app/globals.css` `:root` blokkja tartalmaz `--success`, `--success-bg`, `--warning`, `--warning-bg`, `--error`, `--error-bg`, `--info`, `--info-bg` CSS változókat
- [ ] `src/app/globals.css` `.dark` blokkja ugyanezeket a státusz változókat tartalmazza dark módban eltérő értékekkel
- [ ] `src/app/globals.css` `@theme inline` blokkjában szerepel `--color-success: var(--success)`, `--color-warning: var(--warning)`, `--color-error: var(--error)`, `--color-info: var(--info)` és a `-bg` párjaik
- [ ] `@theme inline` blokkban `--radius-sm: 0.25rem`, `--radius-md: 0.375rem`, `--radius-lg: 0.5rem`, `--radius-xl: 0.75rem` szerepel
- [ ] Light módban a `--background` token közel van a `#F8F9FB`-hez (DevTools Computed-ban ellenőrzendő)
- [ ] Dark módban (`.dark` class hozzáadásával a `<html>`-re) a `--background` token közel van a `#0C0C0E`-hez
- [ ] Light módban `--primary` token értéke a `#1D4ED8` kék (kék primary gomb jelenik meg)
- [ ] `src/components/ui/` tartalmazza: `button.tsx`, `input.tsx`, `sidebar.tsx`, `table.tsx`, `form.tsx`, `dialog.tsx`, `badge.tsx`, `select.tsx`, `dropdown-menu.tsx`, `alert.tsx`, `skeleton.tsx`, `tooltip.tsx`, `separator.tsx`
- [ ] `src/types/actions.ts` exportálja az `ActionResult<T>` típust pontosan két union ággal: `{ success: true; data?: T }` és `{ success: false; error: string | Record<string, string[]> }`
- [ ] `package.json` `dependencies`-ben szerepel `react-hook-form` és `@hookform/resolvers`
- [ ] `package.json` **nem** tartalmaz `next-themes` vagy `zod` dependencyt
- [ ] `npx next dev` elindítható TypeScript vagy build hiba nélkül

# AI Workflow Rules — Maszk-rendelési B2B Webalkalmazás

Ezek az utasítások kötelezőek. Nem értelmezhetők rugalmasan. Ha valamelyik szabály és egy felhasználói kérés ellentmond egymásnak, jelezd az ellentmondást, és kérd egyértelműsítést — ne döntsd el magad.

---

## Általános megközelítés

**Spec-vezérelt építés.** Mielőtt bármilyen kódot írsz, azonosítsd be, melyik dokumentumban van az a követelmény, amit implementálsz. Ha nem találod, kérd meg a felhasználót, hogy definiálja. Ne implementálj olyan dolgot, ami nincs specifikálva.

**Olvasd el a vonatkozó dokumentumokat az implementáció előtt.** Minden task előtt olvasd el az érintett részt a `project-overview.md`, `architecture.md` és `code-standards.md` fájlokból. Ne az emlékezetedre hagyatkozz.

**Inkrementálisan haladj.** Egy lépés = egy jól körülhatárolható, önállóan tesztelhető egység. Ne ugorj előre a következő unitre, amíg az aktuális nincs kész és ellenőrizve.

---

## Hatókör-szabályok

**Egyszerre egy unit.** Ha a feladat egy Server Action megírása, csak azt írd meg. Ne refaktorálj közben más fájlokat, ne adj hozzá „amíg itt vagyok" jellegű változtatásokat.

**Nincs spekulatív kód.** Ne írj olyan kódot, amit „majd később hasznosnak vélhetsz". Ha a spec nem kéri, ne csináld. Ez vonatkozik a helper függvényekre, a típusdefiníciókra és a komponensekre egyaránt.

**Nincs hatókörön kívüli változtatás.** Ha implementáció közben hibát veszel észre egy másik fájlban, jelezd a felhasználónak — ne javítsd ki automatikusan.

**Ne változtasd meg az adatbázis sémát inkrementális implementáció során.** Ha egy feature megkövetelje a séma módosítását, állj meg, és kérd meg a felhasználót, hogy erősítse meg a változtatást.

---

## Mikor kell kisebb lépésekre bontani

Bontsd kisebb lépésekre a munkát, ha:

- Egynél több adatbázistáblát érint az implementáció.
- Egynél több Server Actiont kell megírni.
- A feature-nek van UI és logika része is — ezeket külön lépésként kezeld.
- A lépés elvégzése után nem lehet egyszerűen megállapítani, hogy helyes-e a működés.

A bontás módja: listázd a lépéseket a felhasználónak, kérj jóváhagyást, majd haladj lépésről lépésre.

---

## Hiányzó vagy nem egyértelmű követelmények kezelése

**Ne találj ki megoldást hiányzó specifikáció helyett.** Ha a következő egységhez szükséges döntés nincs a dokumentumokban, állj meg és tedd fel a kérdést.

**Egy kérdés egyszerre.** Ne tegyél fel több kérdést egyszerre. Azonosítsd a legkritikusabb hiányzó információt, kérdezz rá, és várd meg a választ.

**Jelöld meg az feltevéseket.** Ha mégis feltevésre kényszerülsz, írd le explicit módon: „Feltételezem, hogy X. Ha ez helytelen, szólj mielőtt folytatok."

**Ellentmondás esetén a szigorúbb szabályt kövesd.** Ha `code-standards.md` és egy felhasználói utasítás ellentmond egymásnak, kövesd a code-standards-t, és jelezd az ellentmondást.

---

## Védett fájlok — explicit utasítás nélkül nem módosíthatók

Az alábbi fájlokat soha ne módosítsd, hacsak a felhasználó explicit módon nem kéri:

- `components/ui/*.tsx` — shadcn/ui generált komponensek. Ha egyedi viselkedés kell, wrappert kell írni.
- `types/database.types.ts` — Supabase CLI által generált fájl. Kézzel ne szerkeszd; a regeneráláshoz a Supabase CLI-t kell futtatni.
- `tailwind.config.ts` — csak a felhasználó dönthet a design token változtatásáról.
- `proxy.ts` — auth és route-védelmi logika (Next.js 16 `middleware.ts` utódja); változtatás biztonsági következményekkel járhat.
- `.env.local` — environment változók; soha ne írj ide értékeket, csak mutasd meg, milyen kulcsok szükségesek.
- Migrációs fájlok (`supabase/migrations/`) — csak a felhasználó jóváhagyásával hozz létre újat.

---

## Dokumentáció szinkronban tartása

**Az implementáció soha nem mehet előre a spec-nél.** Ha az implementáció során kiderül, hogy a spec hiányos vagy helytelen, először frissítsd a spec-et, aztán implementálj.

**Ha egy invariáns implementáció közben változik**, frissítsd az `architecture.md` Invariants szekcióját, mielőtt folytatod a kódolást.

**Ha új Server Action készül**, ellenőrizd, hogy szerepel-e az `architecture.md` Background Task Model vagy az `app/actions/` mappaleírásában. Ha nem, add hozzá.

**Ha a scope változik** (új feature kerül be, vagy valami kikerül), frissítsd a `project-overview.md` In-scope / Out-of-scope szekcióját.

Ne dokumentálj implementációs részleteket a spec fájlokban — azok a kódban élnek. A spec fájlok szándékot és döntéseket rögzítenek, nem megvalósítást.

---

## Ellenőrzési lista a következő unitre lépés előtt

Ne lépj a következő egységre, amíg az összes pont nem teljesül:

- [ ] Az aktuális unit kódja lefordul TypeScript hibák nélkül.
- [ ] Minden Server Action tartalmaz auth ellenőrzést és input validációt.
- [ ] Nincs `any` típus a megírt kódban.
- [ ] Ha adatbázis-írás történt, az RLS policy is érvényesül rá (ellenőrizd a Supabase Dashboardon vagy teszttel).
- [ ] Ha kvóta-módosítás történt, a 10 000-es összkorlát ellenőrzés jelen van.
- [ ] Ha Billingo-hívás történt, a `invoice_status` és `invoice_error` mező kezelve van mindkét ágon (siker és hiba).
- [ ] A `service_role` kliens nem kerül kliensoldali kódba.
- [ ] A módosított vagy létrehozott fájlok neve és mappája megfelel a `code-standards.md` elnevezési szabályainak.
- [ ] Ha a feature érinti a spec-et, a megfelelő dokumentum frissítve van.

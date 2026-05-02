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

-- place_order() — atomi kvóta-ellenőrzés és rendelés létrehozás
-- auth.uid()-ból olvassa a hívó felhasználót — a Server Action nem adhat át tetszőleges org_id-t.
-- SELECT FOR UPDATE megelőzi a párhuzamos rendelések okozta kvóta-túllépést.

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

-- reset_monthly_quotas() — havi kvóta-reset
-- Minden hónap 1-jén éjfélkor fut.
-- Idempotens: ON CONFLICT DO NOTHING megakadályozza a duplikátumokat.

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

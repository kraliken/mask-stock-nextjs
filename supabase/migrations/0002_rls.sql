-- Helper függvények
-- SECURITY DEFINER biztosítja, hogy a profiles tábla RLS-e ne okozzon rekurzív kiértékelést.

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

-- RLS engedélyezés

ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE quotas       ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders       ENABLE ROW LEVEL SECURITY;

-- SELECT policy-k
-- Minden táblán egyetlen SELECT policy: a felhasználó saját szervezetének sorait látja,
-- a distributor_admin mindet.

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

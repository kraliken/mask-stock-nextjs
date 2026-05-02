-- pg_cron job regisztrálása
-- Idempotens: ha már létezik azonos névvel, nem jön létre duplikátum.
-- Ha a migráció futtatásakor `schema "cron" does not exist` hibát ad:
-- Supabase Dashboard > Database > Extensions > pg_cron engedélyezendő.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM cron.job WHERE jobname = 'monthly-quota-reset'
  ) THEN
    PERFORM cron.schedule(
      'monthly-quota-reset',
      '0 0 1 * *',
      'CALL reset_monthly_quotas();'
    );
  END IF;
END;
$$;

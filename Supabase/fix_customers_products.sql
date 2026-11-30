-- Fix for: customers_1.products does not exist
-- Run this once in Supabase Dashboard > SQL Editor.
-- `customers_1` is the generated relationship alias; the real table is `public.customers`.

ALTER TABLE public.customers
  ADD COLUMN IF NOT EXISTS products JSONB NOT NULL DEFAULT '[]'::jsonb;

-- Ask PostgREST/Supabase API to refresh its schema cache.
NOTIFY pgrst, 'reload schema';

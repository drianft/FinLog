-- =============================================================================
-- FinLog — Full Cloud PostgreSQL Schema for Supabase
-- Jalankan file ini di Supabase Dashboard -> SQL Editor -> New query -> Run
-- =============================================================================

-- 1. Wallets
CREATE TABLE IF NOT EXISTS public.wallets (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'cash',
  balance BIGINT NOT NULL DEFAULT 0,
  icon_name TEXT NOT NULL DEFAULT 'payments',
  color_hex BIGINT NOT NULL DEFAULT 4279203438,
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, name)
);

-- 2. Categories
CREATE TABLE IF NOT EXISTS public.categories (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'expense',
  icon_name TEXT NOT NULL DEFAULT 'more_horiz',
  color_hex BIGINT NOT NULL DEFAULT 4284773515,
  is_system BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE (user_id, name, type)
);

-- 3. Transactions
CREATE TABLE IF NOT EXISTS public.transactions (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL DEFAULT 'expense',
  amount BIGINT NOT NULL,
  category_id BIGINT REFERENCES public.categories(id) ON DELETE SET NULL,
  wallet_id BIGINT NOT NULL REFERENCES public.wallets(id) ON DELETE RESTRICT,
  destination_wallet_id BIGINT REFERENCES public.wallets(id) ON DELETE SET NULL,
  merchant TEXT,
  note TEXT NOT NULL DEFAULT '',
  transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  raw_input TEXT
);

CREATE INDEX IF NOT EXISTS idx_transactions_user_date
  ON public.transactions (user_id, transaction_date DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_user_wallet
  ON public.transactions (user_id, wallet_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user_category
  ON public.transactions (user_id, category_id);

-- 4. Merchant Rules (Auto-learn)
CREATE TABLE IF NOT EXISTS public.merchant_rules (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  pattern TEXT NOT NULL,
  category_id BIGINT NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  wallet_id BIGINT REFERENCES public.wallets(id) ON DELETE SET NULL,
  usage_count INTEGER NOT NULL DEFAULT 1,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, pattern)
);

-- 5. Budget Settings (1 row per user)
CREATE TABLE IF NOT EXISTS public.budget_settings (
  user_id UUID PRIMARY KEY DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  monthly_budget BIGINT NOT NULL DEFAULT 3000000,
  fixed_bills BIGINT NOT NULL DEFAULT 500000,
  savings_target BIGINT NOT NULL DEFAULT 0,
  reset_day INTEGER NOT NULL DEFAULT 1,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- Atomic Wallet Balance Trigger
-- =============================================================================

CREATE OR REPLACE FUNCTION public.handle_transaction_balance()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
BEGIN
  -- Revert old transaction effect on UPDATE or DELETE
  IF (TG_OP = 'DELETE' OR TG_OP = 'UPDATE') THEN
    IF OLD.type = 'expense' THEN
      UPDATE public.wallets
      SET balance = balance + OLD.amount
      WHERE id = OLD.wallet_id AND user_id = OLD.user_id;
    ELSIF OLD.type = 'income' THEN
      UPDATE public.wallets
      SET balance = balance - OLD.amount
      WHERE id = OLD.wallet_id AND user_id = OLD.user_id;
    ELSIF OLD.type = 'transfer' THEN
      UPDATE public.wallets
      SET balance = balance + OLD.amount
      WHERE id = OLD.wallet_id AND user_id = OLD.user_id;
      IF OLD.destination_wallet_id IS NOT NULL THEN
        UPDATE public.wallets
        SET balance = balance - OLD.amount
        WHERE id = OLD.destination_wallet_id AND user_id = OLD.user_id;
      END IF;
    END IF;
  END IF;

  -- Apply new transaction effect on INSERT or UPDATE
  IF (TG_OP = 'INSERT' OR TG_OP = 'UPDATE') THEN
    IF NEW.type = 'expense' THEN
      UPDATE public.wallets
      SET balance = balance - NEW.amount
      WHERE id = NEW.wallet_id AND user_id = NEW.user_id;
    ELSIF NEW.type = 'income' THEN
      UPDATE public.wallets
      SET balance = balance + NEW.amount
      WHERE id = NEW.wallet_id AND user_id = NEW.user_id;
    ELSIF NEW.type = 'transfer' THEN
      UPDATE public.wallets
      SET balance = balance - NEW.amount
      WHERE id = NEW.wallet_id AND user_id = NEW.user_id;
      IF NEW.destination_wallet_id IS NOT NULL THEN
        UPDATE public.wallets
        SET balance = balance + NEW.amount
        WHERE id = NEW.destination_wallet_id AND user_id = NEW.user_id;
      END IF;
    END IF;
  END IF;

  IF (TG_OP = 'DELETE') THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_transactions_balance ON public.transactions;
CREATE TRIGGER trg_transactions_balance
AFTER INSERT OR UPDATE OR DELETE ON public.transactions
FOR EACH ROW
EXECUTE FUNCTION public.handle_transaction_balance();

-- =============================================================================
-- Row Level Security (RLS)
-- =============================================================================

ALTER TABLE public.wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.merchant_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budget_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own wallets" ON public.wallets;
CREATE POLICY "Users manage own wallets"
  ON public.wallets FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own categories" ON public.categories;
CREATE POLICY "Users manage own categories"
  ON public.categories FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own transactions" ON public.transactions;
CREATE POLICY "Users manage own transactions"
  ON public.transactions FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own merchant_rules" ON public.merchant_rules;
CREATE POLICY "Users manage own merchant_rules"
  ON public.merchant_rules FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own budget_settings" ON public.budget_settings;
CREATE POLICY "Users manage own budget_settings"
  ON public.budget_settings FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

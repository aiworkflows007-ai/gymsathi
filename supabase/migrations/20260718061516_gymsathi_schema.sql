-- GymSathi: Full schema migration
-- Tables: gym_profiles, members, payments, attendance

-- ============================================================
-- 1. TYPES
-- ============================================================
DROP TYPE IF EXISTS public.member_status CASCADE;
CREATE TYPE public.member_status AS ENUM ('active', 'expiring', 'expired');

DROP TYPE IF EXISTS public.payment_mode CASCADE;
CREATE TYPE public.payment_mode AS ENUM ('cash', 'upi', 'card', 'bank_transfer');

DROP TYPE IF EXISTS public.plan_type CASCADE;
CREATE TYPE public.plan_type AS ENUM ('Monthly', 'Quarterly', 'Half-Yearly', 'Yearly');

-- ============================================================
-- 2. TABLES
-- ============================================================

-- Gym profiles (linked to auth users)
CREATE TABLE IF NOT EXISTS public.gym_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    gym_name TEXT NOT NULL DEFAULT 'My Gym',
    owner_name TEXT NOT NULL DEFAULT 'Owner',
    logo_initials TEXT NOT NULL DEFAULT 'GS',
    phone TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Members
CREATE TABLE IF NOT EXISTS public.members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    gym_id UUID NOT NULL REFERENCES public.gym_profiles(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    plan public.plan_type NOT NULL DEFAULT 'Monthly'::public.plan_type,
    plan_price INTEGER NOT NULL DEFAULT 800,
    join_date DATE NOT NULL DEFAULT CURRENT_DATE,
    expiry_date DATE NOT NULL,
    status public.member_status NOT NULL DEFAULT 'active'::public.member_status,
    balance_due INTEGER NOT NULL DEFAULT 0,
    photo_url TEXT,
    semantic_label TEXT,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Payments
CREATE TABLE IF NOT EXISTS public.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id UUID NOT NULL REFERENCES public.members(id) ON DELETE CASCADE,
    gym_id UUID NOT NULL REFERENCES public.gym_profiles(id) ON DELETE CASCADE,
    amount INTEGER NOT NULL,
    mode public.payment_mode NOT NULL DEFAULT 'cash'::public.payment_mode,
    note TEXT DEFAULT '',
    balance_due_after INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Attendance
CREATE TABLE IF NOT EXISTS public.attendance (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id UUID NOT NULL REFERENCES public.members(id) ON DELETE CASCADE,
    gym_id UUID NOT NULL REFERENCES public.gym_profiles(id) ON DELETE CASCADE,
    check_in_date DATE NOT NULL DEFAULT CURRENT_DATE,
    check_in_time TIME,
    present BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (member_id, check_in_date)
);

-- ============================================================
-- 3. INDEXES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_members_gym_id ON public.members(gym_id);
CREATE INDEX IF NOT EXISTS idx_members_status ON public.members(status);
CREATE INDEX IF NOT EXISTS idx_members_expiry_date ON public.members(expiry_date);
CREATE INDEX IF NOT EXISTS idx_payments_member_id ON public.payments(member_id);
CREATE INDEX IF NOT EXISTS idx_payments_gym_id ON public.payments(gym_id);
CREATE INDEX IF NOT EXISTS idx_payments_created_at ON public.payments(created_at);
CREATE INDEX IF NOT EXISTS idx_attendance_member_id ON public.attendance(member_id);
CREATE INDEX IF NOT EXISTS idx_attendance_gym_id ON public.attendance(gym_id);
CREATE INDEX IF NOT EXISTS idx_attendance_check_in_date ON public.attendance(check_in_date);

-- ============================================================
-- 4. FUNCTIONS
-- ============================================================

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

-- Auto-create gym_profile when auth user is created
CREATE OR REPLACE FUNCTION public.handle_new_gym_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    INSERT INTO public.gym_profiles (id, gym_name, owner_name, logo_initials, phone)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'gym_name', 'My Gym'),
        COALESCE(NEW.raw_user_meta_data->>'owner_name', 'Owner'),
        COALESCE(NEW.raw_user_meta_data->>'logo_initials', 'GS'),
        COALESCE(NEW.phone, '')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

-- Compute member status based on expiry_date
CREATE OR REPLACE FUNCTION public.compute_member_status(expiry DATE)
RETURNS public.member_status
LANGUAGE plpgsql
AS $$
DECLARE
    days_left INTEGER;
BEGIN
    days_left := expiry - CURRENT_DATE;
    IF days_left < 0 THEN
        RETURN 'expired'::public.member_status;
    ELSIF days_left <= 7 THEN
        RETURN 'expiring'::public.member_status;
    ELSE
        RETURN 'active'::public.member_status;
    END IF;
END;
$$;

-- ============================================================
-- 5. ENABLE RLS
-- ============================================================
ALTER TABLE public.gym_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- 6. RLS POLICIES
-- ============================================================

-- gym_profiles: owner manages own profile
DROP POLICY IF EXISTS "gym_owner_manage_profile" ON public.gym_profiles;
CREATE POLICY "gym_owner_manage_profile"
ON public.gym_profiles
FOR ALL
TO authenticated
USING (id = auth.uid())
WITH CHECK (id = auth.uid());

-- members: gym owner manages their members
DROP POLICY IF EXISTS "gym_owner_manage_members" ON public.members;
CREATE POLICY "gym_owner_manage_members"
ON public.members
FOR ALL
TO authenticated
USING (gym_id = auth.uid())
WITH CHECK (gym_id = auth.uid());

-- payments: gym owner manages their payments
DROP POLICY IF EXISTS "gym_owner_manage_payments" ON public.payments;
CREATE POLICY "gym_owner_manage_payments"
ON public.payments
FOR ALL
TO authenticated
USING (gym_id = auth.uid())
WITH CHECK (gym_id = auth.uid());

-- attendance: gym owner manages their attendance
DROP POLICY IF EXISTS "gym_owner_manage_attendance" ON public.attendance;
CREATE POLICY "gym_owner_manage_attendance"
ON public.attendance
FOR ALL
TO authenticated
USING (gym_id = auth.uid())
WITH CHECK (gym_id = auth.uid());

-- ============================================================
-- 7. TRIGGERS
-- ============================================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_gym_user();

DROP TRIGGER IF EXISTS update_gym_profiles_updated_at ON public.gym_profiles;
CREATE TRIGGER update_gym_profiles_updated_at
    BEFORE UPDATE ON public.gym_profiles
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_members_updated_at ON public.members;
CREATE TRIGGER update_members_updated_at
    BEFORE UPDATE ON public.members
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- ============================================================
-- 8. SEED DATA (demo gym owner + 10 members)
-- ============================================================
DO $$
DECLARE
    owner_uuid UUID := gen_random_uuid();
    m1 UUID := gen_random_uuid();
    m2 UUID := gen_random_uuid();
    m3 UUID := gen_random_uuid();
    m4 UUID := gen_random_uuid();
    m5 UUID := gen_random_uuid();
    m6 UUID := gen_random_uuid();
    m7 UUID := gen_random_uuid();
    m8 UUID := gen_random_uuid();
    m9 UUID := gen_random_uuid();
    m10 UUID := gen_random_uuid();
BEGIN
    -- Create demo auth user (gym owner)
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
        created_at, updated_at, raw_user_meta_data, raw_app_meta_data,
        is_sso_user, is_anonymous, confirmation_token, confirmation_sent_at,
        recovery_token, recovery_sent_at, email_change_token_new, email_change,
        email_change_sent_at, email_change_token_current, email_change_confirm_status,
        reauthentication_token, reauthentication_sent_at, phone, phone_change,
        phone_change_token, phone_change_sent_at
    ) VALUES (
        owner_uuid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
        'owner@gymsathi.com', crypt('gym123456', gen_salt('bf', 10)), now(), now(), now(),
        jsonb_build_object('gym_name', 'Rathore Fitness Gym', 'owner_name', 'Vikram Rathore', 'logo_initials', 'RF'),
        jsonb_build_object('provider', 'email', 'providers', ARRAY['email']::TEXT[]),
        false, false, '', null, '', null, '', '', null, '', 0, '', null, '+919876543210', '', '', null
    ) ON CONFLICT (id) DO NOTHING;

    -- gym_profile created by trigger; update with phone
    UPDATE public.gym_profiles SET phone = '9876543210' WHERE id = owner_uuid;

    -- Insert 10 members
    INSERT INTO public.members (id, gym_id, name, phone, plan, plan_price, join_date, expiry_date, status, balance_due, photo_url, semantic_label) VALUES
    (m1, owner_uuid, 'Suresh Kumar Yadav', '9876543220', 'Monthly'::public.plan_type, 800, '2026-06-18', '2026-07-22', 'expiring'::public.member_status, 0,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1bf8f2d50-1763295612500.png', 'Young Indian man with short black hair wearing white t-shirt'),
    (m2, owner_uuid, 'Priya Sharma', '9876543221', 'Quarterly'::public.plan_type, 2100, '2026-04-20', '2026-07-20', 'expiring'::public.member_status, 500,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1334e5402-1770349019845.png', 'Young Indian woman with long dark hair smiling'),
    (m3, owner_uuid, 'Rahul Singh', '9876543222', 'Monthly'::public.plan_type, 800, '2026-06-19', '2026-07-19', 'expiring'::public.member_status, 0,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1cc2a458a-1763294113020.png', 'Indian man in his 20s with casual attire looking at camera'),
    (m4, owner_uuid, 'Anjali Kumari', '9876543223', 'Yearly'::public.plan_type, 7000, '2026-01-15', '2027-01-15', 'active'::public.member_status, 0,
     'https://img.rocket.new/generatedImages/rocket_gen_img_14b3a32aa-1772054739413.png', 'Indian woman with glasses and professional attire smiling'),
    (m5, owner_uuid, 'Deepak Prasad', '9876543224', 'Monthly'::public.plan_type, 800, '2026-05-10', '2026-06-10', 'expired'::public.member_status, 800,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1feea5033-1763293177712.png', 'Indian man in his 30s with beard in casual clothing'),
    (m6, owner_uuid, 'Kavita Devi', '9876543225', 'Quarterly'::public.plan_type, 2100, '2026-04-01', '2026-08-01', 'active'::public.member_status, 700,
     'https://images.unsplash.com/photo-1697312929925-9746319ae875', 'Middle-aged Indian woman with traditional jewelry smiling'),
    (m7, owner_uuid, 'Rohit Kumar Mishra', '9876543226', 'Monthly'::public.plan_type, 800, '2026-06-01', '2026-07-01', 'expired'::public.member_status, 1600,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1e2479a7c-1763296788360.png', 'Young Indian man with athletic build in gym clothes'),
    (m8, owner_uuid, 'Sunita Verma', '9876543227', 'Yearly'::public.plan_type, 7000, '2026-02-01', '2027-02-01', 'active'::public.member_status, 0,
     'https://img.rocket.new/generatedImages/rocket_gen_img_18f5a35bf-1763299272560.png', 'Indian woman in her 40s with short hair smiling confidently'),
    (m9, owner_uuid, 'Arun Tiwari', '9876543228', 'Monthly'::public.plan_type, 800, '2026-06-25', '2026-07-25', 'active'::public.member_status, 400,
     'https://img.rocket.new/generatedImages/rocket_gen_img_1b744aa7f-1763292854297.png', 'Young Indian man with neat hair in sports attire'),
    (m10, owner_uuid, 'Neha Gupta', '9876543229', 'Quarterly'::public.plan_type, 2100, '2026-05-01', '2026-08-01', 'active'::public.member_status, 0,
     'https://img.rocket.new/generatedImages/rocket_gen_img_137549069-1772909561797.png', 'Young professional Indian woman with laptop in modern setting')
    ON CONFLICT (id) DO NOTHING;

    -- Seed payments for a few members
    INSERT INTO public.payments (id, member_id, gym_id, amount, mode, note, balance_due_after) VALUES
    (gen_random_uuid(), m1, owner_uuid, 800, 'cash'::public.payment_mode, 'Monthly renewal', 0),
    (gen_random_uuid(), m2, owner_uuid, 500, 'upi'::public.payment_mode, 'Partial payment', 300),
    (gen_random_uuid(), m2, owner_uuid, 800, 'cash'::public.payment_mode, 'Monthly renewal', 0),
    (gen_random_uuid(), m4, owner_uuid, 7000, 'upi'::public.payment_mode, 'Yearly renewal', 0),
    (gen_random_uuid(), m8, owner_uuid, 7000, 'cash'::public.payment_mode, 'Yearly renewal', 0),
    (gen_random_uuid(), m9, owner_uuid, 400, 'upi'::public.payment_mode, 'Partial payment', 400)
    ON CONFLICT (id) DO NOTHING;

    -- Seed today attendance for some members
    INSERT INTO public.attendance (id, member_id, gym_id, check_in_date, check_in_time, present) VALUES
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE, '06:45:00', true),
    (gen_random_uuid(), m8, owner_uuid, CURRENT_DATE, '06:52:00', true),
    (gen_random_uuid(), m9, owner_uuid, CURRENT_DATE, '07:03:00', true),
    (gen_random_uuid(), m10, owner_uuid, CURRENT_DATE, '07:18:00', true),
    (gen_random_uuid(), m1, owner_uuid, CURRENT_DATE, '07:32:00', true)
    ON CONFLICT (member_id, check_in_date) DO NOTHING;

    -- Seed past attendance for m4 (last 10 days)
    INSERT INTO public.attendance (id, member_id, gym_id, check_in_date, check_in_time, present) VALUES
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 1, '07:05:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 2, '06:58:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 3, null, false),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 4, '07:22:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 5, '07:10:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 6, null, false),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 7, '07:18:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 8, '07:03:00', true),
    (gen_random_uuid(), m4, owner_uuid, CURRENT_DATE - 9, '07:30:00', true)
    ON CONFLICT (member_id, check_in_date) DO NOTHING;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Seed data error: %', SQLERRM;
END $$;

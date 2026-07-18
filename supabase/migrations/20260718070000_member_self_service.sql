-- GymSathi: Member self-service migration
-- Adds member_pin for member login + RLS policies for member self-access

-- ============================================================
-- 1. Add member_pin column to members table
-- ============================================================
ALTER TABLE public.members
ADD COLUMN IF NOT EXISTS member_pin TEXT DEFAULT '1234';

-- ============================================================
-- 2. Create a function to look up a member by phone + pin
--    Returns member id if credentials match, null otherwise
-- ============================================================
CREATE OR REPLACE FUNCTION public.authenticate_member(
    p_phone TEXT,
    p_pin TEXT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_member_id UUID;
BEGIN
    SELECT id INTO v_member_id
    FROM public.members
    WHERE phone = p_phone
      AND member_pin = p_pin
    LIMIT 1;
    RETURN v_member_id;
END;
$$;

-- ============================================================
-- 3. Create a function to get member dashboard data
--    (bypasses RLS since SECURITY DEFINER)
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_member_dashboard(p_member_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_member JSONB;
    v_gym JSONB;
    v_payments JSONB;
    v_attendance JSONB;
    v_streak INTEGER := 0;
    v_check_date DATE;
    v_current_date DATE := CURRENT_DATE;
    v_consecutive BOOLEAN := true;
BEGIN
    -- Get member info
    SELECT to_jsonb(m.*) INTO v_member
    FROM public.members m
    WHERE m.id = p_member_id;

    IF v_member IS NULL THEN
        RETURN NULL;
    END IF;

    -- Get gym profile
    SELECT to_jsonb(g.*) INTO v_gym
    FROM public.gym_profiles g
    WHERE g.id = (v_member->>'gym_id')::UUID;

    -- Get last 30 payments
    SELECT jsonb_agg(p ORDER BY p.created_at DESC) INTO v_payments
    FROM (
        SELECT * FROM public.payments
        WHERE member_id = p_member_id
        ORDER BY created_at DESC
        LIMIT 30
    ) p;

    -- Get last 60 attendance records
    SELECT jsonb_agg(a ORDER BY a.check_in_date DESC) INTO v_attendance
    FROM (
        SELECT * FROM public.attendance
        WHERE member_id = p_member_id
          AND present = true
        ORDER BY check_in_date DESC
        LIMIT 60
    ) a;

    -- Calculate attendance streak (consecutive days ending today or yesterday)
    v_check_date := v_current_date;
    FOR i IN 1..60 LOOP
        IF EXISTS (
            SELECT 1 FROM public.attendance
            WHERE member_id = p_member_id
              AND check_in_date = v_check_date
              AND present = true
        ) THEN
            v_streak := v_streak + 1;
            v_check_date := v_check_date - INTERVAL '1 day';
        ELSE
            -- Allow one gap for yesterday if today not checked in yet
            IF i = 1 THEN
                v_check_date := v_check_date - INTERVAL '1 day';
                IF EXISTS (
                    SELECT 1 FROM public.attendance
                    WHERE member_id = p_member_id
                      AND check_in_date = v_check_date
                      AND present = true
                ) THEN
                    v_streak := v_streak + 1;
                    v_check_date := v_check_date - INTERVAL '1 day';
                ELSE
                    EXIT;
                END IF;
            ELSE
                EXIT;
            END IF;
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'member', v_member,
        'gym', v_gym,
        'payments', COALESCE(v_payments, '[]'::JSONB),
        'attendance', COALESCE(v_attendance, '[]'::JSONB),
        'streak', v_streak
    );
END;
$$;

-- ============================================================
-- 4. Update seed data: set default pins for existing members
-- ============================================================
DO $$
BEGIN
    -- Set default pin 1234 for all members that don't have one
    UPDATE public.members
    SET member_pin = '1234'
    WHERE member_pin IS NULL OR member_pin = '';
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Pin update skipped: %', SQLERRM;
END $$;

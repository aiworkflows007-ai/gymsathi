-- Rathore Fitness: workout plans + self check-in with owner verification
-- Run this in the Supabase SQL Editor (or `supabase db push`).

-- ============================================================
-- 1. Member profile: training preferences set at registration
-- ============================================================
ALTER TABLE public.members
    ADD COLUMN IF NOT EXISTS timing TEXT NOT NULL DEFAULT 'morning',        -- morning | evening
    ADD COLUMN IF NOT EXISTS goal TEXT NOT NULL DEFAULT 'general_fitness',  -- weight_loss | muscle_gain | strength | general_fitness
    ADD COLUMN IF NOT EXISTS fitness_level TEXT NOT NULL DEFAULT 'beginner',-- beginner | intermediate | advanced
    ADD COLUMN IF NOT EXISTS plan_mode TEXT NOT NULL DEFAULT 'auto';        -- auto | owner

-- ============================================================
-- 2. Attendance: self check-in + owner verification
--    source  : who marked it ('owner' = finalized immediately, 'self' = needs verification)
--    verified: owner has confirmed the record
--    response: member's answer to the daily prompt ('yes' | 'no')
-- ============================================================
ALTER TABLE public.attendance
    ADD COLUMN IF NOT EXISTS source TEXT NOT NULL DEFAULT 'owner',
    ADD COLUMN IF NOT EXISTS verified BOOLEAN NOT NULL DEFAULT true,
    ADD COLUMN IF NOT EXISTS response TEXT;

CREATE INDEX IF NOT EXISTS idx_attendance_verified ON public.attendance(gym_id, check_in_date, verified);

-- ============================================================
-- 3. Workout plans (owner-set daily plans; auto plans are computed in-app)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.workout_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    gym_id UUID NOT NULL REFERENCES public.gym_profiles(id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES public.members(id) ON DELETE CASCADE,
    plan_date DATE NOT NULL DEFAULT CURRENT_DATE,
    title TEXT NOT NULL,
    focus TEXT NOT NULL DEFAULT 'full_body',
    exercises JSONB NOT NULL DEFAULT '[]'::JSONB,
    image_url TEXT,
    note TEXT DEFAULT '',
    source TEXT NOT NULL DEFAULT 'owner',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (member_id, plan_date)
);

CREATE INDEX IF NOT EXISTS idx_workout_plans_member_date ON public.workout_plans(member_id, plan_date);

ALTER TABLE public.workout_plans ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "gym_owner_manage_workout_plans" ON public.workout_plans;
CREATE POLICY "gym_owner_manage_workout_plans"
ON public.workout_plans
FOR ALL
TO authenticated
USING (gym_id = auth.uid())
WITH CHECK (gym_id = auth.uid());

-- ============================================================
-- 4. Member-side RPCs (SECURITY DEFINER; PIN required for writes)
-- ============================================================

-- Member answers the daily prompt: yes = present (pending verification), no = absent
CREATE OR REPLACE FUNCTION public.member_check_in(
    p_member_id UUID,
    p_pin TEXT,
    p_response TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_gym_id UUID;
    v_row public.attendance%ROWTYPE;
BEGIN
    SELECT gym_id INTO v_gym_id
    FROM public.members
    WHERE id = p_member_id AND member_pin = p_pin;

    IF v_gym_id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'invalid_credentials');
    END IF;

    IF p_response NOT IN ('yes', 'no') THEN
        RETURN jsonb_build_object('ok', false, 'error', 'invalid_response');
    END IF;

    INSERT INTO public.attendance
        (member_id, gym_id, check_in_date, check_in_time, present, source, verified, response)
    VALUES
        (p_member_id, v_gym_id, CURRENT_DATE, CURRENT_TIME::TIME,
         p_response = 'yes', 'self', false, p_response)
    ON CONFLICT (member_id, check_in_date) DO UPDATE
        SET response = EXCLUDED.response,
            -- keep owner-finalized rows untouched; only self rows can be re-answered
            present  = CASE WHEN public.attendance.source = 'self' AND NOT public.attendance.verified
                            THEN EXCLUDED.present ELSE public.attendance.present END,
            check_in_time = CASE WHEN public.attendance.source = 'self' AND NOT public.attendance.verified
                            THEN EXCLUDED.check_in_time ELSE public.attendance.check_in_time END
    RETURNING * INTO v_row;

    RETURN jsonb_build_object('ok', true, 'attendance', to_jsonb(v_row));
END;
$$;

-- Member's "today" bundle: today's attendance row + owner-set workout plan (if any)
CREATE OR REPLACE FUNCTION public.get_member_today(
    p_member_id UUID,
    p_pin TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_member public.members%ROWTYPE;
    v_attendance JSONB;
    v_plan JSONB;
BEGIN
    SELECT * INTO v_member
    FROM public.members
    WHERE id = p_member_id AND member_pin = p_pin;

    IF v_member.id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'invalid_credentials');
    END IF;

    SELECT to_jsonb(a.*) INTO v_attendance
    FROM public.attendance a
    WHERE a.member_id = p_member_id AND a.check_in_date = CURRENT_DATE;

    SELECT to_jsonb(w.*) INTO v_plan
    FROM public.workout_plans w
    WHERE w.member_id = p_member_id AND w.plan_date = CURRENT_DATE;

    RETURN jsonb_build_object(
        'ok', true,
        'attendance', v_attendance,
        'workout_plan', v_plan,
        'timing', v_member.timing,
        'goal', v_member.goal,
        'fitness_level', v_member.fitness_level,
        'plan_mode', v_member.plan_mode
    );
END;
$$;

-- ============================================================
-- 5. Seed: give existing demo members timings/goals so the flow is testable
-- ============================================================
DO $$
BEGIN
    UPDATE public.members SET
        timing = CASE WHEN phone IN ('9876543220','9876543221','9876543222','9876543223','9876543224') THEN 'morning' ELSE 'evening' END,
        goal = CASE
            WHEN phone IN ('9876543220','9876543226') THEN 'muscle_gain'
            WHEN phone IN ('9876543221','9876543225','9876543229') THEN 'weight_loss'
            WHEN phone IN ('9876543228') THEN 'strength'
            ELSE 'general_fitness' END,
        fitness_level = CASE
            WHEN phone IN ('9876543223','9876543227') THEN 'intermediate'
            WHEN phone IN ('9876543226') THEN 'advanced'
            ELSE 'beginner' END
    WHERE timing IS NOT NULL;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Seed update skipped: %', SQLERRM;
END $$;

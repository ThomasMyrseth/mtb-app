-- Create questionnaire_sends table to track who has been sent which questionnaire
CREATE TABLE public.questionnaire_sends (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    questionnaire_id UUID REFERENCES public.questionnaires(id) ON DELETE CASCADE,
    waitlist_id UUID, -- Deliberately avoiding FK to waitlist in case IDs get purged or differ, matching responses table
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(questionnaire_id, waitlist_id) -- Ensures we don't spam the same waitlist user
);

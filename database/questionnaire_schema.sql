-- Create questionnaires table
CREATE TABLE public.questionnaires (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Create questions table
CREATE TABLE public.questions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    questionnaire_id UUID REFERENCES public.questionnaires(id) ON DELETE CASCADE,
    type TEXT NOT NULL CHECK (type IN ('text', 'multiple_choice', 'slider', 'image')),
    prompt TEXT NOT NULL,
    metadata JSONB DEFAULT '{}'::jsonb, -- stores options for multiple choice, image URLs, slider min/max
    order_index INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Create questionnaire_responses table to track who has answered what
CREATE TABLE public.questionnaire_responses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    questionnaire_id UUID REFERENCES public.questionnaires(id) ON DELETE CASCADE,
    waitlist_id UUID, -- We don't enforce foreign key here in case waitlist id is an integer or uuid, just store it
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(questionnaire_id, waitlist_id) -- Ensures a waitlist user can only answer a questionnaire once
);

-- Create answers table
CREATE TABLE public.answers (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    response_id UUID REFERENCES public.questionnaire_responses(id) ON DELETE CASCADE,
    question_id UUID REFERENCES public.questions(id) ON DELETE CASCADE,
    text_value TEXT,
    numeric_value NUMERIC,
    array_value JSONB, -- For multiple choice answers
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

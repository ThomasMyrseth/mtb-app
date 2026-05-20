import uuid
from datetime import datetime
from decimal import Decimal
from typing import Any, Optional
from pydantic import BaseModel, ConfigDict


class QuestionnaireSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    title: str
    description: Optional[str] = None
    active: bool = True
    created_at: Optional[datetime] = None


class QuestionSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    questionnaire_id: Optional[uuid.UUID] = None
    type: str
    prompt: str
    question_metadata: Optional[dict] = None
    order_index: int
    created_at: Optional[datetime] = None


class QuestionnaireWithQuestions(QuestionnaireSchema):
    questions: list[QuestionSchema] = []


class AnswerSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    response_id: Optional[uuid.UUID] = None
    question_id: Optional[uuid.UUID] = None
    text_value: Optional[str] = None
    numeric_value: Optional[Decimal] = None
    array_value: Optional[Any] = None
    created_at: Optional[datetime] = None


class QuestionnaireResponseSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    questionnaire_id: Optional[uuid.UUID] = None
    waitlist_id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None


class QuestionnaireSendSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    questionnaire_id: Optional[uuid.UUID] = None
    waitlist_id: Optional[uuid.UUID] = None
    created_at: Optional[datetime] = None


class WaitlistSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: Optional[uuid.UUID] = None
    email: str
    created_at: Optional[datetime] = None
    phone: Optional[str] = None
    has_received_welcome_email: bool = False

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


RecognitionCategory = Literal["award", "badge", "ranking", "selection", "certificate"]


class RecognitionCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(..., min_length=2, max_length=120)
    category: RecognitionCategory = "award"
    issuer: str | None = Field(default=None, max_length=120)
    sport_id: str | None = Field(default=None, max_length=64)
    level: str | None = Field(default=None, max_length=64)
    description: str | None = Field(default=None, max_length=1000)
    awarded_at: str | None = Field(default=None, max_length=40)

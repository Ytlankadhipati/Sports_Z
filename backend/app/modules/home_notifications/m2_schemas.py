from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class NotificationPrefsUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    push_enabled: bool = True
    email_enabled: bool = True
    messages_enabled: bool = True
    connections_enabled: bool = True
    events_enabled: bool = True
    opportunities_enabled: bool = True
    verification_enabled: bool = True
    allow_direct_messages: bool = True
    allow_connection_requests: bool = True
    allow_coach_invites: bool = True


class DeviceRegisterRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    device_id: str = Field(..., min_length=1, max_length=128)
    push_token: str = Field(..., min_length=1, max_length=512)
    platform: Literal["ios", "android", "web", "macos"] = "ios"
    app_version: str | None = Field(default=None, max_length=32)


class DeletionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    reason: str | None = Field(default=None, max_length=500)


class ReportCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    category: Literal["bug", "abuse", "account", "verification", "other"] = "bug"
    subject: str = Field(..., min_length=3, max_length=120)
    description: str = Field(..., min_length=5, max_length=2000)
    target_id: str | None = Field(default=None, max_length=128)

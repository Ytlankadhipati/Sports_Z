from typing import Literal

VerificationStatus = Literal[
    "pending",
    "in_review",
    "verified",
    "rejected",
    "needs_info",
    "revoked",
]

CANONICAL_VERIFICATION_STATUSES = frozenset({
    "pending",
    "in_review",
    "verified",
    "rejected",
    "needs_info",
    "revoked",
})


def normalize_verification_status(value: object) -> VerificationStatus:
    """Only accept canonical enum values from server verification source."""
    if isinstance(value, str) and value in CANONICAL_VERIFICATION_STATUSES:
        return value  # type: ignore[return-value]
    return "pending"

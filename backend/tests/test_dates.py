"""Les dates de l'API restent en UTC, quel que soit le fuseau de la session PostgreSQL."""
from datetime import UTC, datetime, timedelta, timezone

from app.schemas import UserOut


def test_local_offset_is_converted_to_the_same_instant_in_utc():
    martinique = datetime(2027, 1, 2, 3, 0, tzinfo=timezone(timedelta(hours=-4)))
    user = UserOut(id=1, full_name="A", email="a@test.local", role="user", is_active=True, created_at=martinique)
    assert user.created_at == martinique
    assert user.created_at.utcoffset() == timedelta(0)
    assert user.model_dump_json().count('"created_at":"2027-01-02T07:00:00Z"') == 1


def test_naive_value_from_sqlite_is_read_as_utc():
    user = UserOut(id=1, full_name="A", email="a@test.local", role="user", is_active=True,
                   created_at=datetime(2027, 1, 2, 7, 0))
    assert user.created_at == datetime(2027, 1, 2, 7, 0, tzinfo=UTC)

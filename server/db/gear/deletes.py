from typing import Optional
import uuid
from db.gear.database import Gear
from sqlalchemy.orm import Session


def delete_gear_by_id(db: Session, gear_id: uuid.UUID) -> Optional[Gear]:
    gear = db.query(Gear).filter(Gear.id == gear_id).first()
    if gear:
        db.delete(gear)
        db.commit()
    return gear

def delete_gear_by_user_id(db: Session, user_id: uuid.UUID) -> list[Gear]:
    gear_list = db.query(Gear).filter(Gear.owned_by == user_id).all()
    for gear in gear_list:
        db.delete(gear)
    db.commit()
    return gear_list
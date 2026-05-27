from typing import Optional
import uuid
from db.gear.database import Gear
from sqlalchemy.orm import Session


def get_gear_by_id(db: Session, gear_id: uuid.UUID) -> Optional[Gear]:
    return db.query(Gear).filter(Gear.id == gear_id).first()

def get_gear_by_user_id(db: Session, user_id: uuid.UUID) -> list[Gear]:
    return db.query(Gear).filter(Gear.owned_by == user_id).all()

def get_gear_by_attributes(db: Session, name: Optional[str] = None, type: Optional[str] = None, brand: Optional[str] = None) -> list[Gear]:
    query = db.query(Gear)
    if name:
        query = query.filter(Gear.name.ilike(f'%{name}%'))
    if type:
        query = query.filter(Gear.type.ilike(f'%{type}%'))
    if brand:
        query = query.filter(Gear.brand.ilike(f'%{brand}%'))
    return query.all()
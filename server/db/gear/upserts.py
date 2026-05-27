import uuid
from db.gear.database import Gear
from sqlalchemy.orm import Session
from db.gear.schema import GearSchema

def upsert_gear_by_id(db: Session, gear_id: uuid.UUID, gear_data: GearSchema) -> GearSchema:
    existing_gear = db.query(Gear).filter(Gear.id == gear_id).first()
    if existing_gear:
        existing_gear.name = gear_data.name
        existing_gear.description = gear_data.description
        existing_gear.type = gear_data.type
        existing_gear.brand = gear_data.brand
        existing_gear.url = gear_data.url
        db.commit()
        db.refresh(existing_gear)
        return existing_gear
    else:
        new_gear = Gear(
            id=gear_id,
            created_at=gear_data.created_at,
            owned_by=gear_data.owned_by,
            name=gear_data.name,
            description=gear_data.description,
            type=gear_data.type,
            brand=gear_data.brand,
            url=gear_data.url
        )
        db.add(new_gear)
        db.commit()
        db.refresh(new_gear)
        return new_gear
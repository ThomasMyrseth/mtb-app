from datetime import datetime
from typing import Optional
from pydantic import BaseModel, ConfigDict
from uuid import UUID, uuid4

class GearSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id :UUID = uuid4()
    created_at: datetime = datetime.now()
    owned_by: UUID = None
    name: Optional[str] = ""
    description: Optional[str] = ""
    type: Optional[str] = ""
    brand: Optional[str] = ""
    url: Optional[str] = ""

    def __verify__(self):
        if self.id is None:
            self.id = uuid4()
        if self.created_at is None:
            self.created_at = datetime.now()
        if self.type not in ["clothes", "shoes", "bikes", "bike parts", "protection", "tech", "accessories/other"]:
            raise ValueError("Invalid type. Must be one of: clothes, shoes, bikes, bike parts, protection, tech, accessories/other")
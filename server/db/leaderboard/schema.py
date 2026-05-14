from typing import Optional
from pydantic import BaseModel, ConfigDict


class LeaderboardEntrySchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    ride: Optional[dict] = None
    ride_data: list = []
    trails: Optional[list] = None
    user: Optional[dict] = None
    comments: list = []
    total_likes: int = 0

class LeaderboardViewForUserSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    trail: Optional[dict] = None
    rides: list[LeaderboardEntrySchema] = []
    my_ride: Optional[LeaderboardEntrySchema] = None
    my_position: Optional[int] = None
    best_time_ms: Optional[int] = None
    best_time_ride_id: Optional[str] = None
    my_time_ms: Optional[int] = None

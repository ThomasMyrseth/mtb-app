import uuid

from geoalchemy2.shape import from_shape
from shapely.geometry import LineString
from sqlalchemy.orm import Session

from db.downsample import downsample_coords
from .database import Segment, SegmentRide
from typing import Optional
from .schema import SegmentSchema, SegmentRideSchema, SegmentWithRides


def insert_segment(db: Session, segment_data: SegmentSchema, segmentRide: SegmentRideSchema) -> SegmentWithRides:
    new_segment = Segment(
        id=uuid.uuid4(),
        created_at=segment_data.created_at,
        name=segment_data.name,
        coordinates=segment_data.coordinates,
        created_by=segment_data.created_by,
        ride_count=segment_data.ride_count,
        ridden_by=segment_data.ridden_by,
        trail_id=segment_data.trail_id
    )
    if segment_data.coordinates:
        coords_2d = [[c[0], c[1]] for c in segment_data.coordinates]
        new_segment.geom      = from_shape(LineString(coords_2d), srid=4326)
        new_segment.geom_geog = from_shape(LineString(coords_2d), srid=4326)
        new_segment.geom_z14  = from_shape(LineString(downsample_coords(coords_2d, 0.0002)), srid=4326)
        new_segment.geom_z10  = from_shape(LineString(downsample_coords(coords_2d, 0.003)), srid=4326)
    db.add(new_segment)

    new_segment_ride = SegmentRide(
        id=segmentRide.id,
        segment_id=new_segment.id,
        created_at=segmentRide.created_at,
        user_id=segmentRide.user_id,
        ride_id=segmentRide.ride_id,
        start_time=segmentRide.start_time,
        end_time=segmentRide.end_time
    )
    db.add(new_segment_ride)

    db.commit()
    db.refresh(new_segment)
    new_segment_with_ride = SegmentWithRides(
        id=new_segment.id,
        created_at=new_segment.created_at,
        name=new_segment.name,
        coordinates=new_segment.coordinates,
        created_by=new_segment.created_by,
        ride_count=new_segment.ride_count,
        ridden_by=new_segment.ridden_by,
        trail_id=new_segment.trail_id,
        rides=[SegmentRideSchema.model_validate(new_segment_ride)]
    )
    return new_segment_with_ride


def insert_ride_at_segment(db: Session, ride_at_segment: SegmentRideSchema, segment : Optional[SegmentSchema] = None ) -> SegmentRideSchema:

    if (segment):
        new_segment = Segment(
            id=uuid.uuid4(),
            created_at=segment.created_at,
            name=segment.name,
            coordinates=segment.coordinates,
            created_by=segment.created_by,
            ride_count=segment.ride_count,
            ridden_by=segment.ridden_by,
            trail_id=segment.trail_id
        )
        if segment.coordinates:
            coords_2d = [[c[0], c[1]] for c in segment.coordinates]
            new_segment.geom      = from_shape(LineString(coords_2d), srid=4326)
            new_segment.geom_geog = from_shape(LineString(coords_2d), srid=4326)
            new_segment.geom_z14  = from_shape(LineString(downsample_coords(coords_2d, 0.0002)), srid=4326)
            new_segment.geom_z10  = from_shape(LineString(downsample_coords(coords_2d, 0.003)), srid=4326)
        db.add(new_segment)
        db.refresh(new_segment)
        ride_at_segment.segment_id = new_segment.id
    else:
        segment = db.get(Segment, ride_at_segment.segment_id)
        segment.ride_count += 1
        segment.ridden_by.append(ride_at_segment.user_id)
        db.add(segment)
        db.refresh(segment)
    
    new_ride_at_segment = SegmentRide(
        id=ride_at_segment.id,
        segment_id=ride_at_segment.segment_id,
        created_at=ride_at_segment.created_at,
        user_id=ride_at_segment.user_id,
        ride_id=ride_at_segment.ride_id,
        start_time=ride_at_segment.start_time,
        end_time=ride_at_segment.end_time
    )
    db.add(new_ride_at_segment)
    db.commit()
    db.refresh(new_ride_at_segment)

    return SegmentRideSchema.model_validate(new_ride_at_segment)


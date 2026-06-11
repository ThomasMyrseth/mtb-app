from datetime import timedelta
from typing import List, Tuple, Optional

from db.rides.schema import RideDataSchema
from db.segments.schema import SegmentSchema
from services.trailDetectionService import TrailDetectionService

PROXIMITY_THRESHOLD = 20  # meters
RUN_GAP_SECONDS = 30      # gap that splits separate passes through a segment


class SegmentDetectionService:

    @classmethod
    def detect_segments_for_ride(
        cls,
        ride_points: List[RideDataSchema],
        segments: List[SegmentSchema],
    ) -> List[Tuple[object, object, object]]:
        """
        Match ride GPS points against each segment and return best-time passes.

        Returns list of (segment_id, start_time, end_time) for segments that
        were ridden. Only points with a non-null timestamp are considered.
        """
        timestamped = [p for p in ride_points if p.timestamp and p.longitude is not None and p.latitude is not None]
        if not timestamped:
            return []

        results = []
        for segment in segments:
            best = cls._best_pass(timestamped, segment)
            if best:
                results.append((segment.id, best[0], best[1]))
        return results

    @classmethod
    def _best_pass(
        cls,
        ride_points: List[RideDataSchema],
        segment: SegmentSchema,
    ) -> Optional[Tuple]:
        seg_coords = segment.coordinates or []
        if len(seg_coords) < 2:
            return None

        trail_segments = TrailDetectionService._create_trail_segments(seg_coords)

        on_segment_points = []
        for p in ride_points:
            dist, _ = TrailDetectionService._find_closest_point_to_trail(
                [p.longitude, p.latitude], trail_segments
            )
            if dist <= PROXIMITY_THRESHOLD:
                on_segment_points.append(p)

        if not on_segment_points:
            return None

        runs = cls._split_into_runs(on_segment_points)

        best_duration = None
        best_times = None
        for run in runs:
            start = run[0].timestamp
            end = run[-1].timestamp
            duration = end - start
            if best_duration is None or duration < best_duration:
                best_duration = duration
                best_times = (start, end)

        return best_times

    @classmethod
    def _split_into_runs(cls, points: List[RideDataSchema]) -> List[List[RideDataSchema]]:
        """Split a list of on-segment points into contiguous runs separated by gaps."""
        if not points:
            return []

        runs = []
        current_run = [points[0]]
        gap = timedelta(seconds=RUN_GAP_SECONDS)

        for prev, curr in zip(points, points[1:]):
            if curr.timestamp - prev.timestamp > gap:
                runs.append(current_run)
                current_run = [curr]
            else:
                current_run.append(curr)

        runs.append(current_run)
        return runs

from collections import Counter
from typing import List, Optional

from sqlalchemy import select
from sqlalchemy.orm import Session

from .database import Trail, TrailImage, TrailReview


def add_or_update_review(session: Session, trail_id: str, user_id: str,
                          rating: Optional[int], difficulty: Optional[int],
                          flowiness: Optional[int], roughness: Optional[int],
                          speedyness: Optional[int], has_jumps: Optional[bool],
                          crowdiness: Optional[int], review: Optional[str]) -> bool:
    payload = {k: v for k, v in {
        'rating': rating, 'difficulty': difficulty, 'flowiness': flowiness,
        'roughness': roughness, 'speedyness': speedyness, 'has_jumps': has_jumps,
        'crowdiness': crowdiness, 'review': review,
    }.items() if v is not None}
    if not payload:
        return True

    existing = session.execute(
        select(TrailReview)
        .where(TrailReview.trail_id == trail_id)
        .where(TrailReview.user_id == user_id)
    ).scalar_one_or_none()

    if existing:
        for key, value in payload.items():
            setattr(existing, key, value)
    else:
        session.add(TrailReview(trail_id=trail_id, user_id=user_id, **payload))

    session.commit()
    update_trail_averages(session, trail_id)
    return True


def update_trail_averages(session: Session, trail_id: str) -> None:
    rows = session.execute(
        select(TrailReview).where(TrailReview.trail_id == trail_id)
    ).scalars().all()
    if not rows:
        return

    def calc_avg(vals):
        return round(sum(vals) / len(vals), 2) if vals else None

    ratings = [r.rating for r in rows if r.rating is not None]
    difficulties = [r.difficulty for r in rows if r.difficulty is not None]
    flowiness_vals = [r.flowiness for r in rows if r.flowiness is not None]
    roughness_vals = [r.roughness for r in rows if r.roughness is not None]
    speedyness_vals = [r.speedyness for r in rows if r.speedyness is not None]
    crowdiness_vals = [r.crowdiness for r in rows if r.crowdiness is not None]
    has_jumps_vals = [r.has_jumps for r in rows if r.has_jumps is not None]

    trail = session.execute(select(Trail).where(Trail.id == trail_id)).scalar_one_or_none()
    if not trail:
        return

    if ratings:
        trail.average_rating = calc_avg(ratings)
    if difficulties:
        trail.average_difficulty = Counter(difficulties).most_common(1)[0][0]
    if flowiness_vals:
        trail.average_flowiness = calc_avg(flowiness_vals)
    if roughness_vals:
        trail.average_roughness = calc_avg(roughness_vals)
    if speedyness_vals:
        trail.average_speedyness = calc_avg(speedyness_vals)
    if crowdiness_vals:
        trail.average_crowdiness = calc_avg(crowdiness_vals)
    if has_jumps_vals:
        trail.has_jumps = sum(1 for v in has_jumps_vals if v) > (len(has_jumps_vals) / 2)

    session.commit()


def add_images(session: Session, trail_id: str, user_id: str,
               image_urls: List[str]) -> None:
    for url in image_urls:
        session.add(TrailImage(trail_id=trail_id, user_id=user_id, image_url=url))
    session.commit()
    update_trail_image_urls(session, trail_id)


def update_trail_image_urls(session: Session, trail_id: str) -> None:
    urls = session.execute(
        select(TrailImage.image_url).where(TrailImage.trail_id == trail_id)
    ).scalars().all()
    trail = session.execute(select(Trail).where(Trail.id == trail_id)).scalar_one_or_none()
    if trail:
        trail.image_urls = list(urls)
        session.commit()

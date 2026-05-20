from sqlalchemy.orm import Session
from .schema import UserSchema

def insertNewUser(session: Session, user_id: str, email: str, firstname: str, lastname: str, nationality: str="Banana country", profile_image_url :str="", bio :str ="Riding every single day", location :str = "Antarctica"):

    user = UserSchema(
        id=user_id,
        email=email,
        firstname=firstname,
        lastname=lastname,
        nationality=nationality,
        profile_image_url=profile_image_url,
        bio=bio,
        location=location
    )
    session.add(user)
    session.commit()
    session.refresh(user)
    return user
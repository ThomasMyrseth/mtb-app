import os
import logging
from dotenv import load_dotenv

load_dotenv()

APPLE_SIGNIN_AUDIENCE = None

def get_apple_audience() -> str:
    global APPLE_SIGNIN_AUDIENCE

    value = os.getenv("APPLE_SIGNIN_AUDIENCE")

    if not value or value == "no_service_id":
        logging.error(f"APPLE_SIGNIN_AUDIENCE is not set correctly. ENV APPLE_SIGNIN_AUDIENCE is: {str(value)}")
        raise RuntimeError(f"APPLE_SIGNIN_AUDIENCE is not set correctly. ENV APPLE_SIGNIN_AUDIENCE is: {str(value)}")

    APPLE_SIGNIN_AUDIENCE = value
    return value

#initialise at import time
get_apple_audience()
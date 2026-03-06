from functools import wraps
from flask import make_response

def cache_control(max_age=300):
    """
    Decorator to add Cache-Control headers to Flask responses.
    max_age is in seconds (default 300s = 5 minutes).
    """
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            response = make_response(f(*args, **kwargs))
            # public: cacheable by CDNs and browsers
            response.cache_control.public = True
            response.cache_control.max_age = max_age
            return response
        return decorated_function
    return decorator

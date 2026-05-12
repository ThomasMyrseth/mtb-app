from db.createClient import get_supabase
from typing import List, Dict, Any


class RideOperations:
    """Database operations for ride geometry and tiling"""

    @staticmethod
    def build_ride_geometry(ride_id: str) -> bool:
        """
        Build geometry for a ride from its ride_data points.
        Should be called after ride_data is inserted.

        Args:
            ride_id: ID of the ride

        Returns:
            True if successful, False otherwise
        """
        supabase = get_supabase()
        try:
            supabase.rpc('build_ride_geometry', {'p_ride_id': ride_id}).execute()
            return True
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[rideOperations.py] Error details: {e}", exc_info=True)
            print(f"🔴 [rideOperations.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Error building geometry for ride {ride_id}: {e}")
            return False

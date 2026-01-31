import requests
import json
import time
from typing import List, Dict, Any, Optional
import overpy



class OSMService:
    """Service for fetching trail data from OpenStreetMap using Overpass API"""
    
    OVERPASS_URL = "https://overpass-api.de/api/interpreter"
    
    # Norway bounding box (approximate)
    OSLO_BBOX = {
        'south': 59.75,
        'west': 10.4,
        'north': 60.1,
        'east': 11.0
    }
    
    @classmethod
    def fetch_trails_in_bounds(cls, bounds: Optional[Dict[str, float]] = None, min_trail_length_meters: int = 1000) -> List[Dict[str, Any]]:
        """
        Fetch mountain bike and hiking trails in specified bounds from OpenStreetMap
        
        Args:
            bounds: Dict with keys 'south', 'west', 'north', 'east' (lat/lon coordinates)
                   If None, defaults to Oslo bounds
        
        Returns list of trails with coordinates and metadata
        """

        # Use provided bounds or default to Oslo
        bbox = bounds or cls.OSLO_BBOX
        bbox_string = cls._bbox_string(bbox)
        
        #mtb and hiking trails meeting min lenght requirement
        overpass_query = f"""
            [out:json][timeout:180];
            (
            /* MTB & hiking route relations */
            relation["route"~"mtb|hiking|foot"]{bbox_string};

            /* Core trail highways */
            way["highway"~"path|footway|bridleway|cycleway"]
                (if:length() > {min_trail_length_meters})
                {bbox_string};

            /* Explicit MTB trails */
            way["mtb"]
                (if:length() > {min_trail_length_meters})
                {bbox_string};

            way["mtb:scale"]
                (if:length() > {min_trail_length_meters})
                {bbox_string};

            /* Hiking difficulty trails */
            way["sac_scale"]
                (if:length() > {min_trail_length_meters})
                {bbox_string};
            );
            (._;>;);
            out geom;
        """


        #gives just dedicated mtb trails
        # overpass_query=f"""
        #     [out:json][timeout:180];
        #     (
        #     relation["route"="mtb"]{bbox_string};
        #     way["highway"="path"]["mtb"="yes"]{bbox_string};
        #     way["mtb:scale"]{bbox_string};
        #     way["highway"="bridleway"]["mtb"~"yes|designated"]{bbox_string};
        #     );
        #     (._;>;);
        #     out geom;

        # """
        
        # # Overpass query for trails in Norway
        # overpass_query = f"""
        # [out:json][timeout:240];
        # (
        #     // Mountain bike routes
        #     relation["route"="mtb"]["network"~"lcn|rcn|ncn"]{cls._bbox_string()};
        #     way["highway"="path"]["mtb"="yes"]{cls._bbox_string()};
        #     way["highway"="track"]["mtb"="yes"]{cls._bbox_string()};
            
        #     // Hiking trails that might be suitable for MTB
        #     relation["route"="hiking"]["network"~"lwn|rwn|nwn"]{cls._bbox_string()};
        #     way["highway"="path"]["foot"="yes"]{cls._bbox_string()};
        #     way["highway"="track"]["foot"="yes"]{cls._bbox_string()};
            
        #     // Specific trail types
        #     way["highway"~"residential|tertiary|secondary"]["bicycle"~"yes|designated"];
        #     way["highway"="cycleway"]["mtb"="yes"]{cls._bbox_string()};
        #     way["highway"~"path|track"]["bicycle"~"yes|designated"];
        # );
        # (._;>;);
        # out geom;
        # """

        # overpass_query = f"""
        #     [out:json][timeout:180];
        #     (
        #     relation["route"~"mtb|bicycle"]{cls._bbox_string()};
        #     way["highway"~"path|track"]["bicycle"~"yes|designated"]{cls._bbox_string()};
        #     );
        #     (._;>;);
        #     out geom;
        # """
        
        try:
            api = overpy.Overpass()
            print("Sending Overpass query...")
            result = api.query(overpass_query)
            print("Overpass query completed.")

            print("result", result)
            
            # Process the actual OSM data
            trails = []
            
            # Process relations (routes)
            for relation in result.relations:
                trail_data = cls._process_relation_from_overpy(relation)
                if trail_data:
                    trails.append(trail_data)
            
            # Process ways
            for way in result.ways:
                trail_data = cls._process_way_from_overpy(way)
                if trail_data:
                    trails.append(trail_data)
            
            print(f"Processed {len(trails)} trails from OSM data")
            print(f"First five examples: {trails[:5]}")
            return trails

        except requests.RequestException as e:
            print(f"Error fetching data from Overpass API: {e}")
            return []
        except json.JSONDecodeError as e:
            print(f"Error parsing JSON response: {e}")
            return []
    
    @classmethod
    def _bbox_string(cls, bbox: Optional[Dict[str, float]] = None) -> str:
        """Generate bbox string for Overpass query"""
        if bbox is None:
            bbox = cls.OSLO_BBOX
        return f"({bbox['south']},{bbox['west']},{bbox['north']},{bbox['east']})"
    
    @classmethod
    def fetch_trails_in_norway(cls) -> List[Dict[str, Any]]:
        """Backwards compatibility method - use Oslo bounds"""
        return cls.fetch_trails_in_bounds()
    
    @classmethod
    def _process_osm_data(cls, osm_data: Dict) -> List[Dict[str, Any]]:
        """
        Process raw OSM data into trail format suitable for database
        """
        trails = []
        elements = osm_data.get('elements', [])
        
        # Group nodes, ways, and relations
        nodes = {elem['id']: elem for elem in elements if elem['type'] == 'node'}
        ways = [elem for elem in elements if elem['type'] == 'way']
        relations = [elem for elem in elements if elem['type'] == 'relation']
        
        # Process ways (most trails will be ways)
        for way in ways:
            trail = cls._process_way(way, nodes)
            if trail:
                trails.append(trail)
        
        # Process relations (route relations)
        for relation in relations:
            trail = cls._process_relation(relation, ways, nodes)
            if trail:
                trails.append(trail)
        
        print(f"Processed {len(trails)} trails from OSM data")
        return trails
    
    @classmethod
    def _process_way_from_overpy(cls, way) -> Optional[Dict[str, Any]]:
        """Process a single overpy way into trail format"""
        tags = way.tags
        
        # Extract coordinates from the way
        coordinates = []
        for node in way.nodes:
            coordinates.append([float(node.lon), float(node.lat)])
        
        if len(coordinates) < 2:
            return None
        
        # Extract trail information
        name = tags.get('name', f"Trail {way.id}")
        print(f"Processing way: {name}")
        print(f"  Tags: {dict(tags)}")
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        print(f"  Final classification: {style}")
        
        return {
            'name': name,
            'description': description,
            'difficulty': difficulty,
            'style': style,
            'coordinates': coordinates,
            'osm_id': way.id,
            'osm_type': 'way'
        }
    
    @classmethod
    def _process_relation_from_overpy(cls, relation) -> Optional[Dict[str, Any]]:
        """Process an overpy relation into trail format"""
        tags = relation.tags
        
        # Skip if not a relevant route type
        route_type = tags.get('route', '')
        if route_type not in ['mtb', 'hiking', 'bicycle']:
            return None
        
        # Collect coordinates from member ways
        coordinates = []
        for member in relation.members:
            if member.role != 'way':
                continue
            way = member.resolve()
            if way:
                for node in way.nodes:
                    coordinates.append([float(node.lon), float(node.lat)])
        
        if len(coordinates) < 2:
            return None
        
        name = tags.get('name', f"Route {relation.id}")
        print(f"Processing relation: {name}")
        print(f"  Tags: {dict(tags)}")
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        print(f"  Final classification: {style}")
        
        return {
            'name': name,
            'description': description,
            'difficulty': difficulty,
            'style': style,
            'coordinates': coordinates,
            'osm_id': relation.id,
            'osm_type': 'relation'
        }

    @classmethod
    def _process_way(cls, way: Dict, nodes: Dict) -> Optional[Dict[str, Any]]:
        """Process a single way into trail format"""
        tags = way.get('tags', {})
        
        # Extract coordinates from geometry or nodes
        coordinates = []
        if 'geometry' in way:
            coordinates = [[point['lon'], point['lat']] for point in way['geometry']]
        elif 'nodes' in way:
            for node_id in way['nodes']:
                if node_id in nodes:
                    node = nodes[node_id]
                    coordinates.append([node['lon'], node['lat']])
        
        if len(coordinates) < 2:
            return None
        
        # Extract trail information
        name = tags.get('name', f"Trail {way['id']}")
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        
        return {
            'name': name,
            'description': description,
            'difficulty': difficulty,
            'style': style,
            'coordinates': coordinates,
            'osm_id': way['id'],
            'osm_type': 'way'
        }
    
    @classmethod
    def _process_relation(cls, relation: Dict, ways: List[Dict], nodes: Dict) -> Optional[Dict[str, Any]]:
        """Process a route relation into trail format"""
        tags = relation.get('tags', {})
        
        # Skip if not a relevant route type
        route_type = tags.get('route', '')
        if route_type not in ['mtb', 'hiking', 'bicycle']:
            return None
        
        # Collect coordinates from member ways
        coordinates = []
        members = relation.get('members', [])
        
        for member in members:
            if member.get('type') == 'way':
                # Find the way in our ways list
                way_id = member['ref']
                way = next((w for w in ways if w['id'] == way_id), None)
                if way and 'geometry' in way:
                    way_coords = [[p['lon'], p['lat']] for p in way['geometry']]
                    coordinates.extend(way_coords)
        
        if len(coordinates) < 2:
            return None
        
        name = tags.get('name', f"Route {relation['id']}")
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        
        return {
            'name': name,
            'description': description,
            'difficulty': difficulty,
            'style': style,
            'coordinates': coordinates,
            'osm_id': relation['id'],
            'osm_type': 'relation'
        }
    
    @classmethod
    def _build_description(cls, tags: Dict) -> str:
        """Build description from OSM tags"""
        parts = []
        
        if 'description' in tags:
            parts.append(tags['description'])
        
        # Add relevant tags
        if 'surface' in tags:
            parts.append(f"Surface: {tags['surface']}")
        
        if 'trail_visibility' in tags:
            parts.append(f"Visibility: {tags['trail_visibility']}")
            
        if 'sac_scale' in tags:
            parts.append(f"SAC Scale: {tags['sac_scale']}")
            
        if 'mtb:scale' in tags:
            parts.append(f"MTB Scale: {tags['mtb:scale']}")
        
        return '. '.join(parts) if parts else "Trail from OpenStreetMap"
    
    @classmethod
    def _extract_difficulty(cls, tags: Dict) -> str:
        """Extract difficulty level from OSM tags"""
        # Check MTB-specific difficulty
        if 'mtb:scale' in tags:
            mtb_scale = tags['mtb:scale']
            if mtb_scale in ['0', '1']:
                return 'easy'
            elif mtb_scale in ['2', '3']:
                return 'moderate'  
            else:
                return 'hard'
        
        # Check SAC scale for hiking trails
        if 'sac_scale' in tags:
            sac_scale = tags['sac_scale']
            if sac_scale in ['hiking', 'mountain_hiking']:
                return 'easy'
            elif sac_scale in ['demanding_mountain_hiking']:
                return 'moderate'
            else:
                return 'hard'
        
        # Default based on trail type
        highway = tags.get('highway', '')
        if highway in ['cycleway', 'path']:
            return 'easy'
        elif highway in ['track']:
            return 'moderate'
        else:
            return 'easy'
    
    @classmethod
    def _extract_style(cls, tags: Dict) -> str:
        """Extract riding style from OSM tags with improved surface-based classification"""
        
        # Priority 1: Surface type (most reliable indicator)
        surface = tags.get('surface', '').lower()
        if surface in ['asphalt', 'concrete', 'paved', 'paving_stones']:
            print(f"  → Classified as 'road' due to surface: {surface}")
            return 'road'
        elif surface in ['gravel', 'compacted', 'fine_gravel', 'pebblestone']:
            print(f"  → Classified as 'gravel' due to surface: {surface}")
            return 'gravel'
        elif surface in ['dirt', 'earth', 'ground', 'mud', 'sand']:
            print(f"  → Classified as 'trail' due to natural surface: {surface}")
            return 'trail'
        
        # Priority 2: Highway type with urban context
        highway = tags.get('highway', '').lower()
        if highway in ['primary', 'secondary', 'tertiary', 'residential', 'living_street', 'pedestrian']:
            print(f"  → Classified as 'road' due to highway type: {highway}")
            return 'road'
        elif highway == 'cycleway':
            # Urban cycling infrastructure is typically paved
            print(f"  → Classified as 'road' due to cycleway")
            return 'road'
        elif highway == 'bridleway':
            print(f"  → Classified as 'trail' due to bridleway")
            return 'trail'
        elif highway == 'track':
            # Check if it's for vehicles or recreation
            tracktype = tags.get('tracktype', '')
            if tracktype in ['grade1', 'grade2']:  # Better maintained tracks
                print(f"  → Classified as 'gravel' due to track grade: {tracktype}")
                return 'gravel'
            else:
                print(f"  → Classified as 'trail' due to track")
                return 'trail'
        elif highway == 'path':
            # Paths need more context
            bicycle = tags.get('bicycle', '')
            mtb = tags.get('mtb', '')
            foot = tags.get('foot', '')
            
            if mtb == 'yes' or mtb == 'designated':
                print(f"  → Classified as 'mtb' due to MTB designation")
                return 'mtb'
            elif bicycle in ['yes', 'designated'] and foot in ['yes', 'designated']:
                # Mixed use path, likely urban
                print(f"  → Classified as 'road' due to mixed bicycle/foot path")
                return 'road'
            elif bicycle in ['yes', 'designated']:
                print(f"  → Classified as 'road' due to bicycle path")
                return 'road'
            elif foot in ['yes', 'designated'] or foot == '':
                print(f"  → Classified as 'hiking' due to foot path")
                return 'hiking'
        
        # Priority 3: Route type
        route = tags.get('route', '').lower()
        if route == 'mtb':
            print(f"  → Classified as 'mtb' due to MTB route")
            return 'mtb'
        elif route in ['hiking', 'foot']:
            print(f"  → Classified as 'hiking' due to hiking route")
            return 'hiking'
        elif route == 'bicycle':
            print(f"  → Classified as 'road' due to bicycle route")
            return 'road'
        
        # Priority 4: Special tags
        if tags.get('leisure') == 'track' and tags.get('sport') == 'cycling':
            print(f"  → Classified as 'xc' due to cycling track")
            return 'xc'
        
        # Default based on location and context
        # If we have no clear indicators, default to most generic
        name = tags.get('name', '').lower()
        if 'gate' in name or 'street' in name or 'road' in name or 'plass' in name:
            print(f"  → Classified as 'road' due to urban name pattern: {name}")
            return 'road'
        
        # Last resort - log this for investigation
        print(f"  → Defaulted to 'xc' (no clear classification). Tags: {tags}")
        return 'xc'
    
    @classmethod
    def save_trails_to_file(
        cls,
        filepath: str,
        bounds: Optional[Dict[str, float]] = None,
        min_trail_length_meters: int = 1000
    ) -> None:
        """
        Fetch trails and save them to a local JSON file.

        Args:
            filepath: Path where the file should be written
            bounds: Optional bounding box
            min_trail_length_meters: Minimum trail length
        """
        print("Fetching trails from OpenStreetMap...")
        trails = cls.fetch_trails_in_bounds(
            bounds=bounds,
            min_trail_length_meters=min_trail_length_meters
        )

        output = {
            "metadata": {
                "generated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                "trail_count": len(trails),
                "bounds": bounds or cls.OSLO_BBOX,
                "min_trail_length_meters": min_trail_length_meters
            },
            "trails": trails
        }

        with open(filepath, "w", encoding="utf-8") as f:
            json.dump(output, f, indent=2, ensure_ascii=False)

        print(f"Saved {len(trails)} trails to {filepath}")


if __name__ == "__main__":
    OUTPUT_FILE = "oslo_trails_osm.json"

    print("Starting OSM trail fetcher…")

    OSMService.save_trails_to_file(
        filepath=OUTPUT_FILE,
        bounds=OSMService.OSLO_BBOX,
        min_trail_length_meters=1000
    )

    print("Done ✅")
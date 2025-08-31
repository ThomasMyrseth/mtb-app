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
    def fetch_trails_in_norway(cls) -> List[Dict[str, Any]]:
        """
        Fetch mountain bike and hiking trails in Norway from OpenStreetMap
        Returns list of trails with coordinates and metadata
        """
        
        # Overpass query for trails in Norway
        # overpass_query = f"""
        # [out:json][timeout:120];
        # (
        #   // Mountain bike routes
        #   relation["route"="mtb"]["network"~"lcn|rcn|ncn"]{cls._bbox_string()};
        #   way["highway"="path"]["mtb"="yes"]{cls._bbox_string()};
        #   way["highway"="track"]["mtb"="yes"]{cls._bbox_string()};
        #   way["highway"="cycleway"]["mtb"="yes"]{cls._bbox_string()};
          
        #   // Hiking trails that might be suitable for MTB
        #   relation["route"="hiking"]["network"~"lwn|rwn|nwn"]{cls._bbox_string()};
        #   way["highway"="path"]["foot"="yes"]{cls._bbox_string()};
        #   way["highway"="track"]["foot"="yes"]{cls._bbox_string()};
          
        #   // Specific trail types
        #   way["highway"="bridleway"]{cls._bbox_string()};
        #   way["leisure"="track"]["sport"="cycling"]{cls._bbox_string()};
        # );
        # (._;>;);
        # out geom;
        # """

        overpass_query = f"""
            [out:json][timeout:180];
            (
            relation["route"~"mtb|bicycle"]{cls._bbox_string()};
            way["highway"~"path|track"]["bicycle"~"yes|designated"]{cls._bbox_string()};
            );
            (._;>;);
            out geom;
        """
        
        try:
            api = overpy.Overpass()
            result = api.query(overpass_query)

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
    def _bbox_string(cls) -> str:
        """Generate bbox string for Overpass query"""
        bbox = cls.OSLO_BBOX
        return f"({bbox['south']},{bbox['west']},{bbox['north']},{bbox['east']})"
    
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
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        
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
        description = cls._build_description(tags)
        difficulty = cls._extract_difficulty(tags)
        style = cls._extract_style(tags)
        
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
        """Extract riding style from OSM tags"""
        # Check route type
        route = tags.get('route', '')
        if route == 'mtb':
            return 'mtb'
        elif route in ['hiking', 'foot']:
            return 'hiking'
        
        # Check highway type
        highway = tags.get('highway', '')
        if highway == 'cycleway':
            return 'xc'
        elif highway == 'bridleway':
            return 'xc'
        elif highway == 'track':
            return 'xc'
        elif highway == 'path':
            # Could be various types
            if tags.get('mtb') == 'yes':
                return 'mtb'
            else:
                return 'hiking'
        
        return 'xc'  # Default to cross-country
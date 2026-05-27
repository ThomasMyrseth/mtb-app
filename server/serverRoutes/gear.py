from flask import request, jsonify, Blueprint
import logging
import uuid
import requests as http_requests
from urllib.parse import urlparse
from bs4 import BeautifulSoup
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.database import db
from utils.response import list_response, model_response
from db.gear.gets import get_gear_by_id, get_gear_by_user_id, get_gear_by_attributes
from db.gear.upserts import upsert_gear_by_id
from db.gear.deletes import delete_gear_by_id
from db.gear.schema import GearSchema

gear_bp = Blueprint('gear', __name__, url_prefix='/gear')


@gear_bp.route('/<gear_id>', methods=['GET'])
@requireSupabaseAuth
def get_gear(gear_id):
    try:
        gear = get_gear_by_id(db.session, gear_id)
        if gear:
            return model_response(GearSchema.model_validate(gear))
        else:
            return jsonify({"msg": "Gear not found"}), 404
    except Exception as e:
        logging.error(f"Error retrieving gear with id {gear_id}: {e}")
        return jsonify({"msg": "Error retrieving gear", "error": str(e)}), 500
    
@gear_bp.route('/user/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_gear(user_id):
    try:
        gear_list = get_gear_by_user_id(db.session, user_id)
        return list_response(gear_list, GearSchema)
    except Exception as e:
        logging.error(f"Error retrieving gear for user {user_id}: {e}")
        return jsonify({"msg": "Error retrieving gear", "error": str(e)}), 500
    
@gear_bp.route('/search', methods=['GET'])
@requireSupabaseAuth
def search_gear():
    try:
        name = request.args.get('name')
        type = request.args.get('type')
        brand = request.args.get('brand')
        gear_list = get_gear_by_attributes(db.session, name, type, brand)
        return list_response(gear_list, GearSchema)
    except Exception as e:
        logging.error(f"Error searching for gear: {e}")
        return jsonify({"msg": "Error searching for gear", "error": str(e)}), 500
    
@gear_bp.route('/<gear_id>', methods=['POST'])
@requireSupabaseAuth
def upsert_gear(gear_id):
    try:
        gear_data = GearSchema(**request.get_json())
        gear = upsert_gear_by_id(db.session, uuid.UUID(gear_id), gear_data)
        return model_response(GearSchema.model_validate(gear))
    except Exception as e:
        logging.error(f"Error upserting gear with id {gear_id}: {e}")
        return jsonify({"msg": "Error upserting gear", "error": str(e)}), 500
    
@gear_bp.route('/<gear_id>', methods=['DELETE'])
@requireSupabaseAuth
def delete_gear(gear_id):
    try:
        gear = delete_gear_by_id(db.session, gear_id)
        if gear:
            return model_response(GearSchema.model_validate(gear))
        else:
            return jsonify({"msg": "Gear not found"}), 404
    except Exception as e:
        logging.error(f"Error deleting gear with id {gear_id}: {e}")
        return jsonify({"msg": "Error deleting gear", "error": str(e)}), 500


@gear_bp.route('/og-preview', methods=['GET'])
@requireSupabaseAuth
def og_preview():
    url = request.args.get('url')
    if not url:
        return jsonify({"msg": "Missing url parameter"}), 400
    try:
        resp = http_requests.get(url, timeout=5, headers={"User-Agent": "Mozilla/5.0"})
        soup = BeautifulSoup(resp.text, 'html.parser')

        def og(prop):
            tag = soup.find('meta', property=f'og:{prop}') or soup.find('meta', attrs={'name': f'og:{prop}'})
            return tag['content'] if tag and tag.get('content') else None

        title = og('title') or (soup.title.string.strip() if soup.title else None)
        description = og('description') or (soup.find('meta', attrs={'name': 'description'}) or {}).get('content')
        image_url = og('image')
        domain = urlparse(url).netloc

        return jsonify({
            "title": title,
            "description": description,
            "image_url": image_url,
            "url": url,
            "domain": domain,
        }), 200
    except Exception as e:
        logging.error(f"Error fetching OG preview for {url}: {e}")
        return jsonify({"msg": "Failed to fetch preview", "error": str(e)}), 500
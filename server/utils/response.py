from flask import Response
from pydantic import BaseModel, TypeAdapter
import json


def model_response(model: BaseModel, status: int = 200):
    return Response(model.model_dump_json(), mimetype="application/json"), status


def list_response(items: list, schema_type: type, status: int = 200):
    ta = TypeAdapter(list[schema_type])
    return Response(ta.dump_json(items), mimetype="application/json"), status


def to_dict(model: BaseModel) -> dict:
    return json.loads(model.model_dump_json())

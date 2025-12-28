from flask import jsonify, Blueprint

hello = Blueprint('hello', __name__, url_prefix='/hello')


@hello.route('/', methods=['GET'])
def helloRoute():
    return jsonify({"msg": "Hello, world!"}), 200
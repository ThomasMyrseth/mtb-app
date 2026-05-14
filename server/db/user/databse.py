from sqalchemy import base

class Users(base):
    __tablename__ = 'users'

    id = base.Column(base.Integer, primary_key=True)
    name = base.Column(base.String(50), nullable=False)
    email = base.Column(base.String(100), unique=True, nullable=False)
    password_hash = base.Column(base.String(128), nullable=False)

    def __repr__(self):
        return f"<User(name='{self.name}', email='{self.email}')>"
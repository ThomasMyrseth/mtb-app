from db.likes.getLikes import getLikesFor
from db.likes.addLikes import addLikeToPost

if __name__ == "__main__":
    print(getLikesFor("550e8400-e29b-41d4-a716-446655440001"))  # Example ride ID
    print(addLikeToPost("550e8400-e29b-41d4-a716-446655440001", "a91c1d93-f052-461f-b194-70fc91cf8a0f"))  # Example ride ID and user ID
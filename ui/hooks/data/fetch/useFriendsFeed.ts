import { useState, useEffect } from 'react';
import { Post } from '@/types/post';
import api from '@/api/axios/axios-api';

const useFriendsFeed = () => {
    const [posts, setPosts] = useState<Post[]>([]);
    const [myLatestPost, setMyLatestPost] = useState<Post | null>(null);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState<string | null>(null);

    useEffect(() => {
        const fetchFriendsPosts = async () => {
            try {
                setLoading(true);
                const response = await api.get('/feed/friends-feed');
                const data = response.data;
                setMyLatestPost(data.myLatestPost);
                setPosts(data.posts);
                console.log(`Fetched friends feed: ${data.posts?.length || 0} posts from friends`);
            } catch (error) {
                console.error('Error fetching friends posts:', error);
                setError(String(error));
            } finally {
                setLoading(false);
            }
        };

        fetchFriendsPosts();
    }, []);

    return { myLatestPost, posts, loading, error };
};

export { useFriendsFeed };
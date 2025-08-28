import { useState, useEffect } from 'react';
import { Post } from '@/types/post';
import api from '@/api/axios/axios-api';

const useFeed = () => {
    const [posts, setPosts] = useState<Post[]>([]);
    const [myLatestPost, setMyLatestPost] = useState<Post | null>(null);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState<string | null>(null);

    useEffect(() => {
        const fetchPosts = async () => {
            try {
                const response = await api.get('/feed/my-feed');
                const data = response.data;
                setMyLatestPost(data.myLatestPost);
                setPosts(data.posts);
                // console.log('ride data: ', posts[3].ride_data);

            } catch (error) {
                console.error('Error fetching posts:', error);
                setError(String(error));
            } finally {
                setLoading(false);
            }
        };

        fetchPosts();
    }, []);

    return { myLatestPost, posts, loading, error };
};

export { useFeed };

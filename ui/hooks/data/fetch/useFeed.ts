import { useState, useEffect } from 'react';
import { Post } from '@/app/types/post';
import api from '@/api/axios/axios-api';

const useFeed = () => {
    const [posts, setPosts] = useState<Post[]>([]);
    const [myLatestPost, setMyLatestPost] = useState<Post | null>(null);
    const [loading, setLoading] = useState(true);

    useEffect(() => {
        const fetchPosts = async () => {
            try {
                const response = await api.get('/feed/my-feed');
                const data = response.data;
                setMyLatestPost(data.myLatestPost);
                setPosts(data.posts);

                console.log('Fetched my latest post:', data.myLatestPost);
                console.log('Fetched posts:', data.posts);
            } catch (error) {
                console.error('Error fetching posts:', error);
            } finally {
                setLoading(false);
            }
        };

        fetchPosts();
    }, []);

    return { myLatestPost, posts, loading };
};

export { useFeed };

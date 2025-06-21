import { useEffect } from 'react';
import * as Google from 'expo-auth-session/providers/google';
import { saveToken } from './tokenManagment';
import axios from 'axios';


export const useGoogleSignIn = () => {
    const BASEURL = process.env.SERVER_BASE_URL || 'http://localhost:8080';
        
    // Prepare the Google auth request once per render cycle
    const [request, response, promptAsync] = Google.useAuthRequest({
        clientId: process.env.EXPO_PUBLIC_GOOGLE_CLIENT_ID ?? 'YOUR_GOOGLE_CLIENT_ID',
    });

    // Whenever the auth response updates, exchange the Google ID token
    // for your own JWT and persist it.
    useEffect(() => {
        if (response?.type === 'success') {
            const { id_token } = response.params as { id_token: string };

            axios
                .post(`${BASEURL}/auth/google`, { id_token })
                .then(res => saveToken(res.data.access_token)) // Save the token to AsyncStorage
                .catch(err => console.error('[Google Sign‑In] Token exchange failed', err));
        }
    }, [response, BASEURL]);

    // Expose a callable function so UI components can start the flow.
    const signIn = () => {
        promptAsync();
    };

    return { request, signIn };
};
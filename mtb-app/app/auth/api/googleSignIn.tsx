import { useEffect } from 'react';
import * as Google from 'expo-auth-session/providers/google';
import { saveToken } from './tokenManagment';
import axios from 'axios';
import { Platform } from 'react-native';
import Constants, { ExecutionEnvironment } from 'expo-constants';
import * as AuthSession from 'expo-auth-session';



export const useGoogleSignIn = () => {
    const BASEURL   = process.env.SERVER_BASE_URL!;
    const expoGoogleClientId  = process.env.EXPO_PUBLIC_EXPO_GOOGLE_CLIENT_ID!;
    const appleGoogleClientId = process.env.EXPO_PUBLIC_APPLE_GOOGLE_CLIENT_ID!;
    const androidGoogleClientId = process.env.EXPO_PUBLIC_ANDROID_CLIENT_ID!;


    

    const isExpoGo = Constants.executionEnvironment === ExecutionEnvironment.StoreClient;

    const config = Platform.select({
    ios: {
        clientId: appleGoogleClientId,
        redirectUri: isExpoGo
        ? AuthSession.makeRedirectUri()                // → https://auth.expo.io/@user/app
        : AuthSession.makeRedirectUri({
            scheme: `com.googleusercontent.apps.${appleGoogleClientId}`,
            path: 'oauthredirect',
            }),
    },
    android: {
        clientId: androidGoogleClientId,
        redirectUri: isExpoGo
        ? AuthSession.makeRedirectUri()
        : AuthSession.makeRedirectUri({
            scheme: `com.googleusercontent.apps.${androidGoogleClientId}`,
            path: 'oauthredirect',
            }),
    },
    default: {
        clientId: expoGoogleClientId,                     // the “web / Expo” client-ID
        redirectUri: AuthSession.makeRedirectUri(),       // proxy URL
    },
    });

    const [request, response, promptAsync] = Google.useAuthRequest({
    ...config,
    useProxy: isExpoGo,      // important: pass here, not to makeRedirectUri!
    scopes: ['openid', 'profile', 'email'],
    responseType: 'id_token',
    });
    

    console.log('[Google Sign‑In] Request prepared:', request);
    console.log('[Google Sign‑In] Response received:', response);

    // Whenever the auth response updates, exchange the Google ID token
    // for your own JWT and persist it.
    useEffect(() => {
        console.log("🔁 Auth response changed:", response);
        if (response?.type === 'success') {
            const { id_token } = response.params as { id_token: string };

            axios
                .post(`${BASEURL}/auth/google`, { id_token })
                .then(res => {console.log("token saved!"); saveToken(res.data.access_token)}) // Save the token to AsyncStorage
                .catch(err => console.error('[Google Sign‑In] Token exchange failed', err));
        }
        else {
            console.warn('[Google Sign‑In] No response or response type is not success', response);
        }
    }, [response, BASEURL]);

    // Expose a callable function so UI components can start the flow.
    const signIn = () => {
        console.log("🚀 Starting Google Sign-In");
        promptAsync();            // proxy URI is already hard‑coded
    };

    return { request, signIn };
};
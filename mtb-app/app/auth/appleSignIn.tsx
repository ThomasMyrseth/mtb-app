import * as AppleAuthentication from 'expo-apple-authentication';
import { saveToken } from './tokenManagment';
import axios from 'axios';


export const appleLogin = async () => {
    const BASEURL = process.env.SERVER_BASE_URL || 'http://localhost:8080';

    const credential = await AppleAuthentication.signInAsync({
        requestedScopes: [
        AppleAuthentication.AppleAuthenticationScope.FULL_NAME,
        AppleAuthentication.AppleAuthenticationScope.EMAIL,
        ],
    });

        const idToken = credential.identityToken;
        if (!idToken) throw new Error('Apple sign‑in failed: no identity token');

        // 2. Send the Apple token to your Flask backend
        const response = await axios.post(`${BASEURL}/auth/apple`, {
            id_token: idToken,
        });

        const { access_token } = response.data;

        saveToken(access_token!); // Save the token to AsyncStorage
        return access_token; // This is the token you can send to your backend
        // Send to backend like with Google
};
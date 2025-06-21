import { appleLogin } from "./api/appleSignIn";
import { useGoogleSignIn } from "./api/googleSignIn";
import { View, Text } from "react-native";

export default function Auth() {
    const { request, signIn } = useGoogleSignIn();

    return (
        <View className="flex-1 items-center justify-center bg-white p-4">
            <Text className="text-3xl font-bold underline">Hello Auth!</Text>
            <Text className="text-lg text-red-700">Welcome to your app!</Text>

            {/* 👇 Google login */}
            <Text className="text-lg text-blue-700" onPress={signIn}>
                Sign in with Google
            </Text>

            {/* 👇 Apple login */}
            <Text className="text-lg text-blue-700" onPress={appleLogin}>
                Sign in with Apple
            </Text>
        </View>
    );
}
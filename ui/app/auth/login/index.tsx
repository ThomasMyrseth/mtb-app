//app/auth/login/index.tsx
import LoginWithEmail from "./loginWithEmail";
import { View} from 'react-native';
import { Button, ButtonText } from "@/components/ui/button";
import { useRouter } from "expo-router";
import { Divider } from "@/components/ui/divider";

export default function AuthIndexPage() {
  const router = useRouter();

  return (
    <View className="flex flex-col h-full items-center justify-center bg-custom-secondary">
      <LoginWithEmail />
      <Divider className="mt-4 mb-1 w-2/3" />
      <Button className="w-2/3 rounded-xl bg-transparent" onPress={() => router.push('/auth/register')} >
        <ButtonText className="text-custom-quaternary bg-transparent">
          No account? Register
        </ButtonText>
      </Button>
    </View>
  );
}
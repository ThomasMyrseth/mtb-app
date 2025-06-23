//app/auth/register/index.tsx
import RegisterWithEmail from "./registerWithEmail";
import { Divider } from "@/components/ui/divider";
import { Button, ButtonText } from "@/components/ui/button";
import { View } from "react-native";
import { useRouter } from "expo-router";


export default function RegisterIndex() {
  const router = useRouter();

  return (<View className="h-full flex flex-col items-center justify-center bg-custom-secondary">
    <RegisterWithEmail />
    <Divider className="mt-4 w-2/3" />
    <Button className="w-2/3 mt-4 bg-transparent" onPress={() => router.push('/auth/login')}>
      <ButtonText>
        Already have an account? Login
      </ButtonText>
    </Button>

  </View>
  );
}
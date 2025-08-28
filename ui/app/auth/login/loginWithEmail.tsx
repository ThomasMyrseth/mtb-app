//app/auth/login/loginWithEmail.tsx

import { useState } from 'react';
import { loginWithEmail} from '@/api/auth/user';

import { Button, ButtonText } from "@/components/ui/button";
import { FormControl, FormControlError, FormControlErrorText, FormControlErrorIcon, FormControlLabel, FormControlLabelText } from "@/components/ui/form-control";
import { Input, InputField } from "@/components/ui/input";
import { VStack } from "@/components/ui/vstack";
import { AlertCircleIcon } from "lucide-react-native";
import { Spinner } from '@/components/ui/spinner';
import { useRouter } from 'expo-router';
import { useUserContext } from '@/app/context/userContext';

export default function LoginWithEmail() {
  const router = useRouter();
  const { refetch } = useUserContext();
  const [isInvalid, setIsInvalid] = useState<boolean>(false);
  const [isLoading, setIsLoading] = useState<boolean>(false);
  const [error, setError] = useState<string | null>(null);
  const [email, setEmail] = useState<string>('');
  const [password, setPassword] = useState<string>('');

  const handleSubmit = async () => {
    if (!email || !password) {
      setIsInvalid(true);
      setError("Please enter both email and password.");
      return;
    }

    setIsLoading(true);
    try {
      await loginWithEmail(email, password);
      // Refetch user data after successful login
      await refetch();
      setIsLoading(false);
      router.push('/feed'); // Redirect to home page after successful login
    } catch (err: any) {
      console.error('Error logging in:', err);
      setError(err.message);
      setIsInvalid(true);
      setIsLoading(false);
    }
  };
  
  return (
    <VStack className="flex flex-col h-fit w-full p-4 items-center justify-center bg-custom-secondary">

      {isLoading && <Spinner className="absolute top-1/2 left-1/2" />}

      <FormControl isInvalid={isInvalid} className='w-full' isDisabled={false} isReadOnly={false} isRequired={false} >

        <FormControlLabel>
          <FormControlLabelText>Email</FormControlLabelText>
        </FormControlLabel>
        <Input className="my-1">
          <InputField
            type="text"
            placeholder="john.doe@redbull.com"
            value={email}
            onChangeText={(text) => setEmail(text)}
          />
        </Input>

        <FormControlLabel>
          <FormControlLabelText>Password</FormControlLabelText>
        </FormControlLabel>
        <Input className="my-1">
          <InputField
            type="password"
            placeholder="Banana-123"
            value={password}
            onChangeText={(text) => setPassword(text)}
          />
        </Input>

        <FormControlError>
          <FormControlErrorIcon as={AlertCircleIcon} />
          <FormControlErrorText>
            {error || "Please fill out all fields correctly."}
          </FormControlErrorText>
        </FormControlError>

      </FormControl>

      <Button className="w-full mt-4" size="sm" onPress={handleSubmit}>
        <ButtonText>Login</ButtonText>
      </Button>
    </VStack>
  );
}
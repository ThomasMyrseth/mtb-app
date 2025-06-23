//app/auth/register/registerWithEmail.tsx

import { useState } from 'react';
import { registerWithEmail} from '@/api/auth/signInWithEmail';
import { View } from 'react-native';

import { Button, ButtonText } from "@/components/ui/button";
import { FormControl, FormControlError, FormControlErrorText, FormControlErrorIcon, FormControlLabel, FormControlLabelText } from "@/components/ui/form-control";
import { Input, InputField } from "@/components/ui/input";
import { VStack } from "@/components/ui/vstack";
import { AlertCircleIcon } from "lucide-react-native";
import { Spinner } from '@/components/ui/spinner';
import { useRouter } from 'expo-router';

export default function RegisterWithEmail() {
  const router = useRouter();
  const [isInvalid, setIsInvalid] = useState<boolean>(false);
  const [isLoading, setIsLoading] = useState<boolean>(false);
  const [error, setError] = useState<string | null>(null);
  const [email, setEmail] = useState<string>('');
  const [password, setPassword] = useState<string>('');
  const [confirmPassword, setConfirmPassword] = useState<string>('');
  const [firstName, setFirstName] = useState<string>('');
  const [lastName, setLastName] = useState<string>('');
  const [nationality, setNationality] = useState<string | null>('');


  const handleSubmit = () => {
    if (!email || !password || !confirmPassword || !firstName || !lastName) {
      setIsInvalid(true);
      setError("Make sure you fill out every field ;D");
      return;
    }
    if (password !== confirmPassword) {
      setError("Passwords do not match");
      setIsInvalid(true);
      return;
    }

    setIsLoading(true)
    registerWithEmail(email, password, firstName, lastName, nationality)
      .then((user) => {
        console.log('User registered successfully:', user);
        setIsLoading(false);
        router.push('/home');
      })
      .catch((err) => {
        console.error('Error registering user:', err);
        setError(err.message);
        setIsInvalid(true);
        setIsLoading(false);
      }
    );
  };
  
  return (
    <VStack className="flex flex-col h-fit w-full p-4 items-center justify-center bg-custom-secondary">

      {isLoading && <Spinner className="absolute top-1/2 left-1/2" />}

      <FormControl isInvalid={isInvalid} className='w-full' isDisabled={false} isReadOnly={false} isRequired={false} >

        <View className='grid grid-rows-2 gap-2 w-full'>
          <View className='flex flex-col'>
            <FormControlLabel>
              <FormControlLabelText className='text-primary text-sm'>Firstname</FormControlLabelText>
            </FormControlLabel>
            <Input className="mb-1 w-full">
              <InputField
                type="text"
                placeholder="Joe"
                value={firstName}
                onChangeText={(text) => setFirstName(text)}
              />
            </Input>
          </View>

          <View className='flex flex-col ml-2'>
            <FormControlLabel>
              <FormControlLabelText>Lastname</FormControlLabelText>
            </FormControlLabel>
            <Input className="my-1">
              <InputField
                type="text"
                placeholder="Doe"
                value={lastName}
                onChangeText={(text) => setLastName(text)}
              />
            </Input>
          </View>
        </View>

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

        <FormControlLabel>
          <FormControlLabelText>Confirm password</FormControlLabelText>
        </FormControlLabel>
        <Input className="my-1">
          <InputField
            type="password"
            placeholder="Banana-123"
            value={confirmPassword}
            onChangeText={(text) => setConfirmPassword(text)}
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
        <ButtonText>Lets go</ButtonText>
      </Button>
    </VStack>
  );
}
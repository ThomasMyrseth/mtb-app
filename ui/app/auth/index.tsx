//app/auth/index.tsx

import { useState } from 'react';
import { TextInput, View, Button, Alert, Text } from 'react-native';
import { loginWithEmail, registerWithEmail, getCurrentUser} from '@/api/auth/signInWithEmail';
import '@/global.css'; // Ensure global styles are imported

export default function Auth() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');

  async function handleLogin() {
    try {
      const user = await loginWithEmail(email, password);
      Alert.alert("Success", `Welcome ${user.email}`);
    } catch (err: any) {
      Alert.alert("Login failed", err.message);
    }
  }

  async function handleRegister() {
    try {
      const user = await registerWithEmail(email, password);
      Alert.alert("Success", `Registered ${user.email}`);
    } catch (err: any) {
      Alert.alert("Registration failed", err.message);
    }
  }

  return (
    <View>
        <TextInput
            placeholder="Email"
            onChangeText={setEmail}
            value={email}
            className='text-red-400'
        />
        <TextInput
            placeholder="Password"
            secureTextEntry
            onChangeText={setPassword}
            value={password}
        />
        <Button title="Login" onPress={handleLogin} />
        <Button title="Register" onPress={handleRegister} />
        <Button title="Get current user" onPress={getCurrentUser}/>
        <Text className="text-red-400 bg-blue-400">bananan</Text>
    </View>
  );
}
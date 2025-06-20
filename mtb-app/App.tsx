// App.tsx
import 'react-native-gesture-handler';
import { GluestackUIProvider } from "./components/ui/gluestack-ui-provider";
import './global.css';
import Navigation from './app/navigation'; // this should point to your Navigation component

export default function App() {
  return <GluestackUIProvider mode="light"><Navigation /></GluestackUIProvider>;
}
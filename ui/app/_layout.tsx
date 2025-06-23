//app/_layout.tsx

import { Slot } from 'expo-router';
import "@/global.css";
import { GluestackUIProvider } from "@/components/ui/gluestack-ui-provider";
import '../global.css';

export default function Layout() {
  return <GluestackUIProvider mode="light"><Slot /></GluestackUIProvider>;
}
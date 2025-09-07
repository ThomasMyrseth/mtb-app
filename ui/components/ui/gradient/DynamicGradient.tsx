import { useColorScheme } from "react-native";
import LinearGradient from "react-native-linear-gradient";

interface DynamicGradientProps {
  children: React.ReactNode;
  className?: string;
}

export function DynamicGradient({ children, className }: DynamicGradientProps) {
  const colorScheme = useColorScheme();

  // Light vs dark gradient colors
  const colors =
    colorScheme === "dark"
      ? ["#0f172a", "#000000"] // blue-950 -> black
      : ["#ffffff", "rgba(255,255,255,0.8)"]; // white -> white/80

  return (
    <LinearGradient
      colors={colors}
      start={{ x: 0.5, y: 0 }}   // top center
      end={{ x: 0.5, y: 1 }}     // bottom center
      style={{ flex: 1 }}
    >
      {children}
    </LinearGradient>
  );
}
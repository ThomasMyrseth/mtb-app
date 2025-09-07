import { View } from "react-native";

interface DynamicGradientProps {
  children: React.ReactNode;
  className?: string;
}



export function DynamicGradient({ children, className }: DynamicGradientProps) {

  return (
    <View className={`bg-white dark:bg-blue-800 flex-1 ${className}`}>
      {children}
    </View>
  );
}
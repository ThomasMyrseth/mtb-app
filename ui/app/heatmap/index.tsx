import React, { useState, useRef } from 'react';
import { View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  runOnJS,
  withSpring,
} from 'react-native-reanimated';
import { HeatMap, RideStats } from '@/components/ui/heatmap';
import { Heading } from '@/components/ui/heading';
import { useAllRidesEverContext } from '@/app/context/allRidesEverContext';
import { Spinner } from '@/components/ui/spinner';
import { Text } from '@/components/ui/text';
import { TopNavigationBar, TopNavigationBarRef } from '@/components/ui/navigationBar/topNavigationBar';
import { TrailStyleToggle } from '@/components/ui/map/TrailStyleToggle';
import { TRAIL_STYLES } from '@/components/ui/map/TrailMapOverlay';
import { Button } from '@/components/ui/button';
import { HStack } from '@/components/ui/hstack';

export default function HeatmapScreen() {
    const { rides, loading, error } = useAllRidesEverContext();
    const [isCollapsed, setIsCollapsed] = useState(false);
    const [showTrails, setShowTrails] = useState(false);
    const [selectedTrailStyles, setSelectedTrailStyles] = useState<string[]>(TRAIL_STYLES);
    const [showTrailControls, setShowTrailControls] = useState(false);
    const translateX = useSharedValue(0);
    const topNavRef = useRef<TopNavigationBarRef>(null);

    const handleUserInteraction = () => {
        topNavRef.current?.triggerHideShow();
    };

    const handleTrailStyleToggle = (style: string) => {
        setSelectedTrailStyles(prev => {
            if (prev.includes(style)) {
                return prev.filter(s => s !== style);
            } else {
                return [...prev, style];
            }
        });
    };

    const panGesture = Gesture.Pan()
        .onStart(() => {
            'worklet';
            runOnJS(handleUserInteraction)();
        })
        .onUpdate((event) => {
            'worklet';
            const newTranslateX = event.translationX;
            translateX.value = Math.max(-50, Math.min(350, newTranslateX));
        })
        .onEnd((event) => {
            'worklet';
            const shouldCollapse = event.translationX > 50 || event.velocityX > 500;
            const shouldExpand = event.translationX < -50 || event.velocityX < -500;

            if (shouldCollapse) {
                translateX.value = withSpring(350);
                runOnJS(setIsCollapsed)(true);
            } else if (shouldExpand) {
                translateX.value = withSpring(0);
                runOnJS(setIsCollapsed)(false);
            } else {
                translateX.value = withSpring(isCollapsed ? 350 : 0);
            }
        });

    const animatedStyle = useAnimatedStyle(() => ({
        transform: [{ translateX: translateX.value }],
    }));

    if (loading) {
        return <Spinner className="absolute top-1/2 left-1/2" />;
    }

    if (error) {
        return (
            <SafeAreaView className="flex-1 bg-red-500">
                <TopNavigationBar />
                <View className="p-4">
                    <Heading size="xl" className="text-white mb-4">Error</Heading>
                    <Text className="text-white">{error}</Text>
                </View>
            </SafeAreaView>
        );
    }

    return (
        <View 
            className="flex-1 bg-black"
            onTouchStart={handleUserInteraction}
        >
            {/* Full screen heatmap */}
            <HeatMap 
                rides={rides} 
                className="absolute inset-0" 
                showTrails={showTrails}
                selectedTrailStyles={selectedTrailStyles}
            />
            
            {/* Top navigation overlay */}
            <SafeAreaView className="absolute top-0 left-0 right-0 z-10">
                <TopNavigationBar ref={topNavRef} />
            </SafeAreaView>
            
            {/* Trail toggle controls */}
            <SafeAreaView className="absolute top-20 right-4 z-20">
                <HStack space="sm">
                    <Button 
                        onPress={() => setShowTrails(!showTrails)}
                        variant={showTrails ? "solid" : "outline"}
                        size="sm"
                        className="bg-background-0/90 backdrop-blur-sm"
                    >
                        <Text>🗺️ Trails</Text>
                    </Button>
                    {showTrails && (
                        <Button 
                            onPress={() => setShowTrailControls(!showTrailControls)}
                            variant="outline"
                            size="sm"
                            className="bg-background-0/90 backdrop-blur-sm"
                        >
                            <Text>⚙️</Text>
                        </Button>
                    )}
                </HStack>
            </SafeAreaView>
            
            {/* Trail style controls */}
            {showTrails && showTrailControls && (
                <View className="absolute top-32 right-4 z-20 max-w-64">
                    <TrailStyleToggle 
                        selectedStyles={selectedTrailStyles}
                        onStyleToggle={handleTrailStyleToggle}
                    />
                </View>
            )}
            
            {/* Swipeable floating stats overlay */}
            <GestureDetector gesture={panGesture}>
                <Animated.View 
                    style={animatedStyle}
                    className="absolute bottom-28 left-4 right-4 z-20"
                >
                    {/* Drag handle */}
                    <View className="flex flex-row items-center m-4">
                        <View className="h-12 w-1 mr-2 bg-white rounded-full" />
                        <RideStats rides={rides} className='w-full'/>
                    </View>
                </Animated.View>
            </GestureDetector>
        </View>
    );
}
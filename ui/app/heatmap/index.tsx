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
import { TrailFilterPanel } from '@/components/ui/map/TrailFilterPanel';
import { TRAIL_STYLES } from '@/components/ui/map/TrailMapOverlay';

export default function HeatmapScreen() {
    const { rides, loading, error } = useAllRidesEverContext();
    const [isCollapsed, setIsCollapsed] = useState(false);
    const [selectedTrailStyles, setSelectedTrailStyles] = useState<string[]>(TRAIL_STYLES);
    const [selectedDifficulties, setSelectedDifficulties] = useState<string[]>(['easy', 'moderate', 'hard']);
    const [isFilterCollapsed, setIsFilterCollapsed] = useState(false);
    const translateX = useSharedValue(0);
    const filterTranslateX = useSharedValue(350); // Start collapsed to the side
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

    const handleDifficultyToggle = (difficulty: string) => {
        setSelectedDifficulties(prev => {
            if (prev.includes(difficulty)) {
                return prev.filter(d => d !== difficulty);
            } else {
                return [...prev, difficulty];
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

    const filterPanGesture = Gesture.Pan()
        .onStart(() => {
            'worklet';
            runOnJS(handleUserInteraction)();
        })
        .onUpdate((event) => {
            'worklet';
            const newTranslateX = event.translationX;
            // For right-to-left drag: positive translation moves left (reveals panel)
            filterTranslateX.value = Math.max(0, Math.min(350, isFilterCollapsed ? 350 + newTranslateX : newTranslateX));
        })
        .onEnd((event) => {
            'worklet';
            const shouldExpand = event.translationX < -100 || event.velocityX < -500; // Drag left to expand
            const shouldCollapse = event.translationX > 100 || event.velocityX > 500; // Drag right to collapse

            if (shouldExpand) {
                filterTranslateX.value = withSpring(0);
                runOnJS(setIsFilterCollapsed)(false);
            } else if (shouldCollapse) {
                filterTranslateX.value = withSpring(350);
                runOnJS(setIsFilterCollapsed)(true);
            } else {
                filterTranslateX.value = withSpring(isFilterCollapsed ? 350 : 0);
            }
        });

    const animatedStyle = useAnimatedStyle(() => ({
        transform: [{ translateX: translateX.value }],
    }));

    const filterAnimatedStyle = useAnimatedStyle(() => ({
        transform: [{ translateX: filterTranslateX.value }],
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
                showTrails={!isFilterCollapsed}
                selectedTrailStyles={selectedTrailStyles}
                selectedDifficulties={selectedDifficulties}
            />
            
            {/* Top navigation overlay */}
            <SafeAreaView className="absolute top-0 left-0 right-0 z-10">
                <TopNavigationBar ref={topNavRef} />
            </SafeAreaView>
            
            
            {/* Trail filter panel with drag handle */}
            <GestureDetector gesture={filterPanGesture}>
                <Animated.View 
                    style={filterAnimatedStyle}
                    className="absolute top-20 left-4 right-4 bottom-20 w-80 z-20"
                >
                    {/* Drag handle on the left edge */}
                    <View className="flex flex-row items-center m-4">
                        <View className="h-12 w-1 mr-2 bg-white rounded-full" />
                    
                        {/* Filter panel content */}
                        <TrailFilterPanel
                            selectedStyles={selectedTrailStyles}
                            selectedDifficulties={selectedDifficulties}
                            onStyleToggle={handleTrailStyleToggle}
                            onDifficultyToggle={handleDifficultyToggle}
                            className="h-full"
                        />
                    </View>
                </Animated.View>
            </GestureDetector>
            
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
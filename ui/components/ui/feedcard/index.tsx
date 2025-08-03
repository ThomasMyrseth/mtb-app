import { VStack } from "../vstack";
import { Divider } from "../divider";
import { Avatar, AvatarFallbackText, AvatarImage } from "../avatar";
import { Image } from "../image";
import { Progress, ProgressFilledTrack } from "../progress";
import { Text } from "../text";
import { Heading } from "../heading";
import { BlurView } from 'expo-blur';
import { ScrollView, View } from "react-native";
import { Heart, LocateIcon } from "lucide-react-native";
import { RideData } from "@/types/rideData";
import { MapBox } from "../map/mapBox";

interface PostProps {
  id: string;
  firstname: string;
  lastname: string;
  title: string;
  description: string;
  profileImageUrl: string;
  imageUrls: string[];
  location: string;
  speed: number;
  bestSpeed: number;
  likes?: number;
  rideData: RideData[];
}


export function FeedCard({
    id,
    firstname,
    lastname,
    title,
    description,
    profileImageUrl,
    imageUrls,
    location,
    speed,
    bestSpeed,
    likes = 0,
    rideData
}: PostProps) {

    // const [numLikes, setNumLikes] = useState<number>(likes);  
    const progress = bestSpeed > 0 ? (speed / bestSpeed) * 100 : 0;

    return (
        <BlurView
            intensity={70}
            tint="default"
            blurReductionFactor={6}
            className="m-4 p-4 rounded-xl overflow-hidden"
        >
            <VStack className="items-start gap-2 w-full">

                <View className="flex flex-row items-center gap-4">
                    <Avatar size="md">
                        <AvatarFallbackText>
                            {firstname.charAt(0).toUpperCase()}{lastname.charAt(0).toUpperCase()}
                        </AvatarFallbackText>
                        <AvatarImage source={{ uri: profileImageUrl }} />
                    </Avatar>

                    <Heading className="text-lg font-bold">{firstname} {lastname}</Heading>
                </View>

                <Heading size="3xl">{title}</Heading>
                <Text className="flex flex-rowtext-sm text-white items-center justify-center"><LocateIcon/>{location}</Text>
                <Text className="text-sm text-white">{description}</Text>

                {imageUrls && imageUrls.length > 0 && <ScrollView 
                    horizontal
                    showsHorizontalScrollIndicator={false}  
                    contentContainerStyle={{
                        flexDirection: "row",
                        gap: 8, // adjust as needed
                    }}
            >
                    {imageUrls.map((imageUrl, index) => {
                        return (
                            <Image
                            key={`${id}-image-${index}`}
                            source={{ uri: imageUrl }}
                            className="w-48 h-96 object-cover rounded-lg"
                            alt="Feed image"
                            />
                        );
                    })}
                </ScrollView>
                }
                <Progress value={progress} max={100} className="w-full">
                    <ProgressFilledTrack/>
                </Progress>
                <Text>{speed}km/h</Text>
            </VStack>

            {rideData && rideData.length > 0 && (
                <MapBox
                    className="w-full h-64 mt-4"
                    rideData={rideData}
                />
            )}

            <Divider className="my-4" />

            <Text className="flex flex-row items-center justify-center"><Heart/>{likes}</Text>
        </BlurView>
    );
}
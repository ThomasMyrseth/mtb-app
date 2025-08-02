// import { View, Text, TouchableOpacity, StyleSheet, Alert } from "react-native";
// import { useState, useEffect } from "react";
// import { rideRecorder } from "../../api/location/rideRecorder";

// export default function RecordPage() {
//   const [isRecording, setIsRecording] = useState(false);
//   const [currentRideId, setCurrentRideId] = useState<string | null>(null);

//   useEffect(() => {
//     setIsRecording(rideRecorder.isCurrentlyRecording());
//     setCurrentRideId(rideRecorder.getCurrentRideId());
//   }, []);

//   const handleStartRecording = async () => {
//     try {
//       const success = await rideRecorder.startRecording();
//       if (success) {
//         setIsRecording(true);
//         setCurrentRideId(rideRecorder.getCurrentRideId());
//         Alert.alert("Success", "Recording started!");
//       } else {
//         Alert.alert("Error", "Failed to start recording. Check location permissions.");
//       }
//     } catch (error) {
//       Alert.alert("Error", "Failed to start recording");
//       console.error(error);
//     }
//   };

//   const handleStopRecording = async () => {
//     try {
//       const success = await rideRecorder.stopRecording();
//       if (success) {
//         setIsRecording(false);
//         setCurrentRideId(null);
//         Alert.alert("Success", "Recording stopped!");
//       } else {
//         Alert.alert("Error", "Failed to stop recording");
//       }
//     } catch (error) {
//       Alert.alert("Error", "Failed to stop recording");
//       console.error(error);
//     }
//   };

//   return (
//     <View style={styles.container}>
//       <Text style={styles.title}>Ride Recorder</Text>
      
//       {currentRideId && (
//         <Text style={styles.rideId}>Current Ride: {currentRideId}</Text>
//       )}
      
//       <Text style={styles.status}>
//         Status: {isRecording ? "Recording..." : "Stopped"}
//       </Text>

//       <View style={styles.buttonContainer}>
//         {!isRecording ? (
//           <TouchableOpacity 
//             style={[styles.button, styles.startButton]} 
//             onPress={handleStartRecording}
//           >
//             <Text style={styles.buttonText}>Start Recording</Text>
//           </TouchableOpacity>
//         ) : (
//           <TouchableOpacity 
//             style={[styles.button, styles.stopButton]} 
//             onPress={handleStopRecording}
//           >
//             <Text style={styles.buttonText}>Stop Recording</Text>
//           </TouchableOpacity>
//         )}
//       </View>

//       <Text style={styles.info}>
//         This will record GPS points every 2 seconds while recording.
//       </Text>
//     </View>
//   );
// }

// const styles = StyleSheet.create({
//   container: {
//     flex: 1,
//     padding: 20,
//     justifyContent: 'center',
//     alignItems: 'center',
//     backgroundColor: '#f5f5f5',
//   },
//   title: {
//     fontSize: 24,
//     fontWeight: 'bold',
//     marginBottom: 20,
//     color: '#333',
//   },
//   rideId: {
//     fontSize: 14,
//     marginBottom: 10,
//     color: '#666',
//     textAlign: 'center',
//   },
//   status: {
//     fontSize: 18,
//     marginBottom: 30,
//     color: '#333',
//   },
//   buttonContainer: {
//     marginBottom: 30,
//   },
//   button: {
//     paddingHorizontal: 30,
//     paddingVertical: 15,
//     borderRadius: 8,
//     minWidth: 150,
//     alignItems: 'center',
//   },
//   startButton: {
//     backgroundColor: '#4CAF50',
//   },
//   stopButton: {
//     backgroundColor: '#f44336',
//   },
//   buttonText: {
//     color: 'white',
//     fontSize: 16,
//     fontWeight: 'bold',
//   },
//   info: {
//     fontSize: 12,
//     color: '#666',
//     textAlign: 'center',
//     maxWidth: 250,
//   },
// });
import { initializeBackgroundTask } from "./utils";
import { useEffect, useState } from "react";
import { Text, View } from "react-native";
import { Button } from "@/components/ui/button";
import * as BackgroundTask from 'expo-background-task';
import * as TaskManager from 'expo-task-manager';


let resolver: (() => void) | null;

const promise = new Promise<void>((resolve) => {
  resolver = resolve;
});

initializeBackgroundTask(promise)

export default function RunBGTaskPage() {
    const [registeredTasks, setRegisteredTasks] = useState<string[]>([]);

    //make sure the BG task is initialized when this page is mounted
    useEffect(() => {
        if (resolver) {
            resolver();
            resolver = null; // Clear resolver to prevent multiple calls
        }
    }, []);

    TaskManager.getRegisteredTasksAsync().then((tasks) => {
        setRegisteredTasks(tasks.map(task => task.taskName));
    });

    return (
        <View>
            <Text>Running Background Task...</Text>
            <Button
                onPress={async () => {
                    // Trigger the background task manually
                    await BackgroundTask.triggerTaskWorkerForTestingAsync()
                    console.log("Background task initialized");
                }}
            >
                Initialize BG task
            </Button>
            <Text>Registered Tasks:</Text>
            {registeredTasks.length > 0 ? (
                registeredTasks.map((task, index) => (
                    <Text key={index}>{task}</Text>
                ))
            ) : (
                <Text>No tasks registered</Text>
            )}
        </View>
    );
}
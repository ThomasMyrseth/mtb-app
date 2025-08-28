import { RideData } from "@/types/rideData";



export function calculateSpeed(rideData: RideData[]): [number[], number, number]     {
    const speeds: number[] = [];

    for (let i = 1; i < rideData.length; i++) {
        const prevPoint = rideData[i - 1];
        const currPoint = rideData[i];

        const timeDiff = (new Date(currPoint.timestamp).getTime() - new Date(prevPoint.timestamp).getTime()) / 1000; // in seconds
        if (timeDiff <= 0) continue; // Skip if timestamps are the same or invalid

        const distance = getDistanceFromLatLonInMeters(
            prevPoint.latitude,
            prevPoint.longitude,
            currPoint.latitude,
            currPoint.longitude
        );

        const speed = (distance / timeDiff) * 3.6; // Convert m/s to km/h
        speeds.push(speed);
    }

    const avgSpeed = speeds.length > 0 ? speeds.reduce((a, b) => a + b) / speeds.length : 0;
    const maxSpeed = speeds.length > 0 ? Math.max(...speeds) : 0;

    return [speeds, avgSpeed, maxSpeed];
}

export function getDistanceFromLatLonInMeters(prevLat :number, prevLong :number, curLat :number, curLong :number) :number {
    const R = 6371e3; // Radius of the earth in meters
    const φ1 = prevLat * Math.PI / 180; // φ, λ in radians
    const φ2 = curLat * Math.PI / 180;
    const Δφ = (curLat - prevLat) * Math.PI / 180;
    const Δλ = (curLong - prevLong) * Math.PI / 180;

    const a = Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
        Math.cos(φ1) * Math.cos(φ2) *
        Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

    const distance = R * c; // in meters
    return distance;
}

export function getTotalDistance(rideData: RideData[]): number {
    let totalDistance = 0;

    for (let i = 1; i < rideData.length; i++) {
        const prevPoint = rideData[i - 1];
        const currPoint = rideData[i];

        const distance = getDistanceFromLatLonInMeters(
            prevPoint.latitude,
            prevPoint.longitude,
            currPoint.latitude,
            currPoint.longitude
        );

        totalDistance += distance;
    }

    return totalDistance; // meters
}
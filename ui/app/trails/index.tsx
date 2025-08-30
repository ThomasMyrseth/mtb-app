import React, { useState, useEffect } from 'react';
import { View, ScrollView, Alert, ActivityIndicator } from 'react-native';
import { VStack } from '@/components/ui/vstack';
import { HStack } from '@/components/ui/hstack';
import { Button } from '@/components/ui/button';
import { Text } from '@/components/ui/text';
import { Heading } from '@/components/ui/heading';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { TrailService, Trail, TrailMatch } from '@/api/services/trailService';

export default function TrailsScreen() {
  const [trails, setTrails] = useState<Trail[]>([]);
  const [loading, setLoading] = useState(false);
  const [syncing, setSyncing] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [newTrail, setNewTrail] = useState({
    name: '',
    description: '',
    difficulty: 'easy' as const,
    style: 'xc' as const
  });
  const [testCoordinates, setTestCoordinates] = useState('');
  const [detectionResults, setDetectionResults] = useState<TrailMatch[]>([]);

  useEffect(() => {
    loadTrails();
  }, []);

  const loadTrails = async () => {
    try {
      setLoading(true);
      const response = await TrailService.getTrails({ 
        limit: 50,
        search: searchQuery || undefined
      });
      
      if (response.success) {
        setTrails(response.trails);
      } else {
        Alert.alert('Error', 'Failed to load trails');
      }
    } catch (error) {
      console.error('Error loading trails:', error);
      Alert.alert('Error', 'Failed to load trails');
    } finally {
      setLoading(false);
    }
  };

  const handleSyncTrails = async () => {
    Alert.alert(
      'Sync Norwegian Trails',
      'This will fetch trails from OpenStreetMap for Norway. This may take a while. Continue?',
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Continue',
          onPress: async () => {
            try {
              setSyncing(true);
              const response = await TrailService.syncNorwegianTrails();
              
              if (response.success) {
                Alert.alert(
                  'Sync Complete',
                  `Successfully imported ${response.total_inserted} trails out of ${response.total_processed} processed.`
                );
                loadTrails(); // Refresh the list
              } else {
                Alert.alert('Error', response.message || 'Failed to sync trails');
              }
            } catch (error) {
              console.error('Error syncing trails:', error);
              Alert.alert('Error', 'Failed to sync trails from OpenStreetMap');
            } finally {
              setSyncing(false);
            }
          }
        }
      ]
    );
  };

  const handleCreateTrail = async () => {
    if (!newTrail.name.trim()) {
      Alert.alert('Error', 'Trail name is required');
      return;
    }

    // Simple test coordinates (replace with actual coordinate input in production)
    const testCoords = [
      [10.7522, 59.9139], // Oslo area
      [10.7542, 59.9149],
      [10.7562, 59.9159]
    ];

    try {
      setLoading(true);
      const response = await TrailService.createTrail({
        ...newTrail,
        coordinates: testCoords
      });

      if (response.success) {
        Alert.alert('Success', 'Trail created successfully');
        setNewTrail({ name: '', description: '', difficulty: 'easy', style: 'xc' });
        loadTrails();
      } else {
        Alert.alert('Error', response.message || 'Failed to create trail');
      }
    } catch (error) {
      console.error('Error creating trail:', error);
      Alert.alert('Error', 'Failed to create trail');
    } finally {
      setLoading(false);
    }
  };

  const handleTestDetection = async () => {
    if (!testCoordinates.trim()) {
      Alert.alert('Error', 'Please enter test coordinates');
      return;
    }

    try {
      // Parse coordinates from text input (expecting format: "lng1,lat1;lng2,lat2;...")
      const coords = testCoordinates.split(';').map(coord => {
        const [lng, lat] = coord.split(',').map(n => parseFloat(n.trim()));
        return [lng, lat];
      });

      if (coords.some(coord => coord.some(n => isNaN(n)))) {
        Alert.alert('Error', 'Invalid coordinate format. Use: lng1,lat1;lng2,lat2');
        return;
      }

      setLoading(true);
      const response = await TrailService.detectTrailsForRide(coords);

      if (response.success) {
        setDetectionResults(response.matches);
        Alert.alert('Detection Complete', `Found ${response.count} potential trail matches`);
      } else {
        Alert.alert('Error', 'Failed to detect trails');
      }
    } catch (error) {
      console.error('Error detecting trails:', error);
      Alert.alert('Error', 'Failed to detect trails');
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteTrail = async (trailId: string, trailName: string) => {
    Alert.alert(
      'Delete Trail',
      `Are you sure you want to delete "${trailName}"?`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Delete',
          style: 'destructive',
          onPress: async () => {
            try {
              setLoading(true);
              const response = await TrailService.deleteTrail(trailId);
              
              if (response.success) {
                Alert.alert('Success', 'Trail deleted successfully');
                loadTrails();
              } else {
                Alert.alert('Error', response.message || 'Failed to delete trail');
              }
            } catch (error) {
              console.error('Error deleting trail:', error);
              Alert.alert('Error', 'Failed to delete trail');
            } finally {
              setLoading(false);
            }
          }
        }
      ]
    );
  };

  return (
    <ScrollView className="flex-1 bg-background p-4">
      <VStack space="lg" className="pb-8">
        <Heading size="xl" className="text-center">Trail Management</Heading>
        
        {/* Sync Section */}
        <Card className="p-4">
          <VStack space="md">
            <Heading size="md">OpenStreetMap Sync</Heading>
            <Text size="sm" className="text-typography-500">
              Import trails from OpenStreetMap for Norway (one-time setup)
            </Text>
            <Button 
              onPress={handleSyncTrails} 
              isDisabled={syncing}
              variant="outline"
            >
              <Text>{syncing ? 'Syncing...' : 'Sync Norwegian Trails'}</Text>
            </Button>
            {syncing && <ActivityIndicator size="small" />}
          </VStack>
        </Card>

        {/* Search Section */}
        <Card className="p-4">
          <VStack space="md">
            <Heading size="md">Search Trails</Heading>
            <Input
              placeholder="Search by name or description..."
              value={searchQuery}
              onChangeText={setSearchQuery}
            />
            <Button onPress={loadTrails} variant="outline">
              <Text>Search</Text>
            </Button>
          </VStack>
        </Card>

        {/* Create Trail Section */}
        <Card className="p-4">
          <VStack space="md">
            <Heading size="md">Create New Trail</Heading>
            <Input
              placeholder="Trail name"
              value={newTrail.name}
              onChangeText={(text) => setNewTrail({...newTrail, name: text})}
            />
            <Input
              placeholder="Description (optional)"
              value={newTrail.description}
              onChangeText={(text) => setNewTrail({...newTrail, description: text})}
            />
            <Button onPress={handleCreateTrail} isDisabled={loading}>
              <Text>Create Trail</Text>
            </Button>
          </VStack>
        </Card>

        {/* Trail Detection Test */}
        <Card className="p-4">
          <VStack space="md">
            <Heading size="md">Test Trail Detection</Heading>
            <Text size="sm" className="text-typography-500">
              Enter coordinates in format: lng1,lat1;lng2,lat2;lng3,lat3
            </Text>
            <Input
              placeholder="10.7522,59.9139;10.7542,59.9149;10.7562,59.9159"
              value={testCoordinates}
              onChangeText={setTestCoordinates}
              multiline
            />
            <Button onPress={handleTestDetection} isDisabled={loading}>
              <Text>Detect Trails</Text>
            </Button>
            
            {detectionResults.length > 0 && (
              <VStack space="sm">
                <Text className="font-bold">Detection Results:</Text>
                {detectionResults.map((match, index) => (
                  <Card key={index} className="p-3 bg-background-50">
                    <VStack space="xs">
                      <Text className="font-semibold">{match.trail.name}</Text>
                      <Text size="sm">Confidence: {match.confidence.toFixed(1)}%</Text>
                      <Text size="sm">Match: {match.match_percentage.toFixed(1)}%</Text>
                      <Text size="sm">Coverage: {match.trail_coverage.toFixed(1)}%</Text>
                    </VStack>
                  </Card>
                ))}
              </VStack>
            )}
          </VStack>
        </Card>

        {/* Trails List */}
        <Card className="p-4">
          <VStack space="md">
            <HStack className="justify-between items-center">
              <Heading size="md">Trails ({trails.length})</Heading>
              <Button size="sm" onPress={loadTrails} variant="outline">
                <Text>Refresh</Text>
              </Button>
            </HStack>
            
            {loading && <ActivityIndicator size="small" />}
            
            {trails.map((trail) => (
              <Card key={trail.id} className="p-3 bg-background-50">
                <VStack space="sm">
                  <HStack className="justify-between items-start">
                    <VStack space="xs" className="flex-1">
                      <Text className="font-semibold">{trail.name}</Text>
                      {trail.description && (
                        <Text size="sm" className="text-typography-500">
                          {trail.description}
                        </Text>
                      )}
                      <HStack space="sm">
                        <Text size="xs" className="bg-primary-100 px-2 py-1 rounded">
                          {TrailService.formatDifficulty(trail.dificulty)}
                        </Text>
                        <Text size="xs" className="bg-secondary-100 px-2 py-1 rounded">
                          {TrailService.formatStyle(trail.style)}
                        </Text>
                      </HStack>
                    </VStack>
                    <Button 
                      size="sm" 
                      variant="outline"
                      action="negative"
                      onPress={() => handleDeleteTrail(trail.id, trail.name)}
                    >
                      <Text>Delete</Text>
                    </Button>
                  </HStack>
                </VStack>
              </Card>
            ))}
            
            {trails.length === 0 && !loading && (
              <Text className="text-center text-typography-500">
                No trails found. Try syncing from OpenStreetMap or create a new trail.
              </Text>
            )}
          </VStack>
        </Card>
      </VStack>
    </ScrollView>
  );
}
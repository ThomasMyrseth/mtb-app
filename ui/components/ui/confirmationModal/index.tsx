import React from 'react';
import { Modal, View, TouchableOpacity, Dimensions } from 'react-native';
import { BlurView } from 'expo-blur';
import { Heading } from '../heading';
import { Text } from '../text';
import { Button, ButtonText } from '../button';
import { VStack } from '../vstack';
import { HStack } from '../hstack';
import { AlertTriangle } from 'lucide-react-native';

interface ConfirmationModalProps {
  visible: boolean;
  onClose: () => void;
  onConfirm: () => void;
  title: string;
  description: string;
  confirmButtonText?: string;
  cancelButtonText?: string;
  isDestructive?: boolean;
  loading?: boolean;
}

const { width: screenWidth, height: screenHeight } = Dimensions.get('window');

export function ConfirmationModal({
  visible,
  onClose,
  onConfirm,
  title,
  description,
  confirmButtonText = "Confirm",
  cancelButtonText = "Cancel",
  isDestructive = false,
  loading = false
}: ConfirmationModalProps) {
  
  const handleOverlayPress = () => {
    if (!loading) {
      onClose();
    }
  };

  const handleConfirm = () => {
    if (!loading) {
      onConfirm();
    }
  };

  const handleCancel = () => {
    if (!loading) {
      onClose();
    }
  };

  return (
    <Modal
      visible={visible}
      transparent
      animationType="fade"
      onRequestClose={handleCancel}
      statusBarTranslucent
    >
      <TouchableOpacity
        style={{
          flex: 1,
          backgroundColor: 'rgba(0, 0, 0, 0.5)',
          justifyContent: 'center',
          alignItems: 'center',
          paddingHorizontal: 20,
        }}
        activeOpacity={1}
        onPress={handleOverlayPress}
      >
        <TouchableOpacity 
          activeOpacity={1} 
          onPress={() => {}} // Prevent modal close when tapping inside
          style={{ maxWidth: Math.min(screenWidth - 40, 400) }}
        >
          <BlurView
            intensity={70}
            tint="default"
            blurReductionFactor={6}
            style={{
              borderRadius: 16,
              padding: 24,
              minWidth: 280,
              overflow: 'hidden',
            }}
          >
            <VStack className="items-center gap-4">
              {/* Icon */}
              {isDestructive && (
                <View 
                  style={{
                    backgroundColor: 'rgba(239, 68, 68, 0.1)',
                    borderRadius: 50,
                    padding: 12,
                  }}
                >
                  <AlertTriangle 
                    size={24} 
                    color="#ef4444"
                  />
                </View>
              )}

              {/* Title */}
              <Heading 
                size="xl" 
                className={`font-bold text-center ${isDestructive ? 'text-red-600' : 'text-gray-800'}`}
              >
                {title}
              </Heading>

              {/* Description */}
              <Text 
                className="text-center text-gray-600 text-base leading-6"
              >
                {description}
              </Text>

              {/* Buttons */}
              <HStack className="gap-3 w-full">
                <Button
                  variant="outline"
                  onPress={handleCancel}
                  disabled={loading}
                  className="flex-1"
                >
                  <ButtonText className="text-gray-700">
                    {cancelButtonText}
                  </ButtonText>
                </Button>

                <Button
                  onPress={handleConfirm}
                  disabled={loading}
                  className={`flex-1 ${
                    isDestructive ? 'bg-red-600' : 'bg-blue-600'
                  }`}
                >
                  <ButtonText className="text-white">
                    {loading ? 'Processing...' : confirmButtonText}
                  </ButtonText>
                </Button>
              </HStack>
            </VStack>
          </BlurView>
        </TouchableOpacity>
      </TouchableOpacity>
    </Modal>
  );
}
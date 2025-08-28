// contexts/UserContext.tsx
import { createContext, useContext, ReactNode } from 'react';
import { User } from '@/types/user';
import { useUser } from '@/hooks/data/fetch/useUser';

interface UserContextType {
    user: User | null;
    loading: boolean;
    error: string | null;
    refetch: () => Promise<void>;
}

const UserContext = createContext<UserContextType | undefined>(undefined);

// Provider Component
export function UserProvider({ children }: { children: ReactNode }) {
    const { user, loading, error, refetch } = useUser();

    return (
        <UserContext.Provider value={{ user, loading, error, refetch }}>
            {children}
        </UserContext.Provider>
    );
}

// Hook to use the context
export function useUserContext() {
    const context = useContext(UserContext);
    if (context === undefined) {
        throw new Error('useUserContext must be used within a UserProvider');
    }
    return context;
}
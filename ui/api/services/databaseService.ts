// services/DatabaseService.ts
import * as SQLite from 'expo-sqlite';

class DatabaseService {
  private static instance: DatabaseService; // this is the current db instance
  private db: SQLite.SQLiteDatabase | null = null;
  private initialized = false;

  private constructor() {}

  static getInstance(): DatabaseService {
    if (!DatabaseService.instance) {
      DatabaseService.instance = new DatabaseService();
    }
    return DatabaseService.instance;
  }

  async initialize(): Promise<void> {
    if (this.initialized && this.db) return;

    try {
      // Open database connection
      this.db = await SQLite.openDatabaseAsync('ridedata.db', {
        useNewConnection: true,
      });

      // Enable foreign key constraints
      await this.db.execAsync('PRAGMA foreign_keys = ON;');

      // Create tables
      await this.createTables();

      this.initialized = true;
      console.log('Database initialized successfully');
    } catch (error) {
      console.error('Database initialization failed:', error);
      throw error;
    }
  }


  async resetDatabase(): Promise<void> {
    try {
      // Close existing connection first
      if (this.db) {
        await this.db.closeAsync();
        this.db = null;
      }
      this.initialized = false;
      
      // Now delete the database file
      await SQLite.deleteDatabaseAsync('ridedata.db');
      
      // Reinitialize with new schema
      await this.initialize();
      
      console.log('Database reset successfully');
    } catch (error) {
      console.error('Failed to reset database:', error);
      throw error;
    }
  }

  private async createTables(): Promise<void> {
    if (!this.db) throw new Error('Database not initialized');

    console.log('Creating tables');

    await this.db.execAsync(`
      CREATE TABLE IF NOT EXISTS rides (
        id TEXT PRIMARY KEY NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT,
        title TEXT,
        description TEXT,
        total_distance REAL DEFAULT 0,
        total_duration INTEGER DEFAULT 0,
        status TEXT DEFAULT 'active',
        synced BOOLEAN DEFAULT FALSE,
        images TEXT DEFAULT '[]',
        is_public BOOLEAN DEFAULT FALSE
      );

      CREATE TABLE IF NOT EXISTS ride_data (
        id TEXT NOT NULL,
        ride_id TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        altitude REAL,
        accuracy REAL,
        altitude_accuracy REAL,
        heading REAL,
        speed REAL,
        PRIMARY KEY (id, timestamp),
        FOREIGN KEY (ride_id) REFERENCES rides(id) ON DELETE CASCADE
      );
    `);
  }

  async getDatabase(): Promise<SQLite.SQLiteDatabase> {
    if (!this.db || !this.initialized) {
      await this.initialize();
    }
    return this.db!;
  }

  async close(): Promise<void> {
    if (this.db) {
      await this.db.closeAsync();
      this.db = null;
      this.initialized = false;
    }
  }
}

export default DatabaseService;
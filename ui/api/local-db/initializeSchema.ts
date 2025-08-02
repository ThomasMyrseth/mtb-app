import { db } from './createdb';

//run this every time the app starts
//this is safe as we have IF NOT EXISTS in the SQL statements
export const initializeDatabase = async () => {
  try {
    await db.execAsync(
        `CREATE TABLE IF NOT EXISTS rides (
          id TEXT PRIMARY KEY NOT NULL,
          start_time TEXT NOT NULL,
          end_time TEXT,
          title TEXT,
          description TEXT,
          synced BOOLEAN DEFAULT FALSE
        );

          
        CREATE TABLE IF NOT EXISTS ride_data (
          id TEXT NOT NULL,
          timestamp INTEGER NOT NULL,
          latitude REAL,
          longitude REAL,
          altitude REAL,
          PRIMARY KEY (id, timestamp),
          FOREIGN KEY (id) REFERENCES rides(id) ON DELETE CASCADE
        );
      `
    );
    console.log('Database schema initialized successfully');
  } catch (error) {
    console.error('Error setting up database:', error);
  }
};
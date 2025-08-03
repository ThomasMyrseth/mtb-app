import * as SQLite from 'expo-sqlite';

export const db = await SQLite.openDatabaseAsync('ridedata.db', {
  useNewConnection: true,   // on Android this avoids “database locked” errors
});
// (enable FK constraints)
await db.execAsync('PRAGMA foreign_keys = ON;'); // enable foreign key constraints
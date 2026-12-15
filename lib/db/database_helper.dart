import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Single access point for the local SQLite database.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'hotel_log.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE rooms(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            number TEXT NOT NULL UNIQUE,
            type TEXT NOT NULL,
            price REAL NOT NULL,
            status TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE bookings(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            guest_name TEXT NOT NULL,
            phone TEXT NOT NULL,
            room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
            check_in TEXT NOT NULL,
            check_out TEXT NOT NULL,
            note TEXT
          )''');
        await db.execute('''
          CREATE TABLE housekeeping(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
            task TEXT NOT NULL,
            staff TEXT NOT NULL,
            status TEXT NOT NULL,
            note TEXT,
            logged_at TEXT NOT NULL
          )''');
      },
    );
  }

  // ---------- Rooms ----------
  Future<List<Room>> getRooms() async {
    final db = await database;
    final rows = await db.query('rooms', orderBy: 'number');
    return rows.map(Room.fromMap).toList();
  }

  Future<int> insertRoom(Room r) async =>
      (await database).insert('rooms', r.toMap()..remove('id'));

  Future<int> updateRoom(Room r) async => (await database)
      .update('rooms', r.toMap(), where: 'id = ?', whereArgs: [r.id]);

  Future<int> deleteRoom(int id) async =>
      (await database).delete('rooms', where: 'id = ?', whereArgs: [id]);

  // ---------- Bookings ----------
  Future<List<Booking>> getBookings() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT b.*, r.number AS room_number
      FROM bookings b JOIN rooms r ON r.id = b.room_id
      ORDER BY b.check_in DESC''');
    return rows.map(Booking.fromMap).toList();
  }

  Future<int> insertBooking(Booking b) async =>
      (await database).insert('bookings', b.toMap()..remove('id'));

  Future<int> updateBooking(Booking b) async => (await database)
      .update('bookings', b.toMap(), where: 'id = ?', whereArgs: [b.id]);

  Future<int> deleteBooking(int id) async =>
      (await database).delete('bookings', where: 'id = ?', whereArgs: [id]);

  /// True if the room already has a booking overlapping [checkIn]..[checkOut].
  Future<bool> hasOverlap(
      int roomId, DateTime checkIn, DateTime checkOut, int? excludeId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM bookings '
      'WHERE room_id = ? AND check_in < ? AND check_out > ? AND id != ?',
      [roomId, dateOnly(checkOut), dateOnly(checkIn), excludeId ?? -1],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  // ---------- Housekeeping ----------
  Future<List<HousekeepingLog>> getLogs() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT h.*, r.number AS room_number
      FROM housekeeping h JOIN rooms r ON r.id = h.room_id
      ORDER BY h.logged_at DESC''');
    return rows.map(HousekeepingLog.fromMap).toList();
  }

  Future<int> insertLog(HousekeepingLog l) async =>
      (await database).insert('housekeeping', l.toMap()..remove('id'));

  Future<int> updateLog(HousekeepingLog l) async => (await database)
      .update('housekeeping', l.toMap(), where: 'id = ?', whereArgs: [l.id]);

  Future<int> deleteLog(int id) async =>
      (await database).delete('housekeeping', where: 'id = ?', whereArgs: [id]);
}

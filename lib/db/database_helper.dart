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
      version: 2,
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
            status TEXT NOT NULL DEFAULT 'Reserved',
            note TEXT
          )''');
        await db.execute('''
          CREATE TABLE housekeeping(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
            task TEXT NOT NULL,
            staff TEXT NOT NULL,
            status TEXT NOT NULL,
            priority TEXT NOT NULL DEFAULT 'Medium',
            note TEXT,
            logged_at TEXT NOT NULL
          )''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              "ALTER TABLE bookings ADD COLUMN status TEXT NOT NULL DEFAULT 'Reserved'");
          await db.execute(
              "ALTER TABLE housekeeping ADD COLUMN priority TEXT NOT NULL DEFAULT 'Medium'");
        }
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
  static const _bookingSelect = '''
      SELECT b.*, r.number AS room_number, r.type AS room_type,
             r.price AS room_price
      FROM bookings b JOIN rooms r ON r.id = b.room_id''';

  Future<List<Booking>> getBookings() async {
    final db = await database;
    final rows = await db.rawQuery('$_bookingSelect ORDER BY b.check_in DESC');
    return rows.map(Booking.fromMap).toList();
  }

  Future<List<Booking>> getUpcomingCheckIns() async {
    final db = await database;
    final rows = await db.rawQuery(
      "$_bookingSelect WHERE b.status = 'Reserved' AND b.check_in >= ? "
      'ORDER BY b.check_in LIMIT 5',
      [dateOnly(DateTime.now())],
    );
    return rows.map(Booking.fromMap).toList();
  }

  Future<int> insertBooking(Booking b) async =>
      (await database).insert('bookings', b.toMap()..remove('id'));

  Future<int> updateBooking(Booking b) async => (await database)
      .update('bookings', b.toMap(), where: 'id = ?', whereArgs: [b.id]);

  Future<int> deleteBooking(int id) async =>
      (await database).delete('bookings', where: 'id = ?', whereArgs: [id]);

  /// Check-in marks the room Occupied. Check-out marks it Cleaning and
  /// automatically creates a high-priority housekeeping task.
  Future<void> changeBookingStatus(Booking b, String newStatus) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('bookings', {'status': newStatus},
          where: 'id = ?', whereArgs: [b.id]);
      if (newStatus == 'Checked in') {
        await txn.update('rooms', {'status': 'Occupied'},
            where: 'id = ?', whereArgs: [b.roomId]);
      } else if (newStatus == 'Checked out') {
        await txn.update('rooms', {'status': 'Cleaning'},
            where: 'id = ?', whereArgs: [b.roomId]);
        await txn.insert('housekeeping', {
          'room_id': b.roomId,
          'task': 'Full clean',
          'staff': 'Unassigned',
          'status': 'Pending',
          'priority': 'High',
          'note': 'Auto-created after check-out of ${b.guestName}',
          'logged_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  /// True if the room already has an active booking overlapping the dates.
  Future<bool> hasOverlap(
      int roomId, DateTime checkIn, DateTime checkOut, int? excludeId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM bookings '
      'WHERE room_id = ? AND check_in < ? AND check_out > ? AND id != ? '
      "AND status NOT IN ('Cancelled', 'Checked out')",
      [roomId, dateOnly(checkOut), dateOnly(checkIn), excludeId ?? -1],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  // ---------- Housekeeping ----------
  Future<List<HousekeepingLog>> getLogs() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT h.*, r.number AS room_number, r.type AS room_type
      FROM housekeeping h JOIN rooms r ON r.id = h.room_id
      ORDER BY h.logged_at DESC''');
    return rows.map(HousekeepingLog.fromMap).toList();
  }

  /// When a cleaning task is finished the room becomes Available again.
  Future<void> _releaseRoomIfDone(Database db, HousekeepingLog l) async {
    if (l.status == 'Done') {
      await db.rawUpdate(
          "UPDATE rooms SET status = 'Available' WHERE id = ? AND status = 'Cleaning'",
          [l.roomId]);
    }
  }

  Future<int> insertLog(HousekeepingLog l) async {
    final db = await database;
    final id = await db.insert('housekeeping', l.toMap()..remove('id'));
    await _releaseRoomIfDone(db, l);
    return id;
  }

  Future<int> updateLog(HousekeepingLog l) async {
    final db = await database;
    final n = await db
        .update('housekeeping', l.toMap(), where: 'id = ?', whereArgs: [l.id]);
    await _releaseRoomIfDone(db, l);
    return n;
  }

  Future<int> deleteLog(int id) async =>
      (await database).delete('housekeeping', where: 'id = ?', whereArgs: [id]);

  // ---------- Dashboard ----------
  Future<int> _count(Database db, String sql, [List<Object?>? args]) async =>
      Sqflite.firstIntValue(await db.rawQuery(sql, args)) ?? 0;

  Future<DashboardStats> getStats() async {
    final db = await database;
    final today = dateOnly(DateTime.now());
    return DashboardStats(
      totalRooms: await _count(db, 'SELECT COUNT(*) FROM rooms'),
      available: await _count(
          db, "SELECT COUNT(*) FROM rooms WHERE status = 'Available'"),
      occupied: await _count(
          db, "SELECT COUNT(*) FROM rooms WHERE status = 'Occupied'"),
      cleaning: await _count(
          db, "SELECT COUNT(*) FROM rooms WHERE status = 'Cleaning'"),
      maintenance: await _count(
          db, "SELECT COUNT(*) FROM rooms WHERE status = 'Maintenance'"),
      activeBookings: await _count(db,
          "SELECT COUNT(*) FROM bookings WHERE status IN ('Reserved', 'Checked in')"),
      checkInsToday: await _count(db,
          "SELECT COUNT(*) FROM bookings WHERE check_in = ? AND status != 'Cancelled'",
          [today]),
      checkOutsToday: await _count(db,
          "SELECT COUNT(*) FROM bookings WHERE check_out = ? AND status != 'Cancelled'",
          [today]),
      pendingTasks: await _count(
          db, "SELECT COUNT(*) FROM housekeeping WHERE status != 'Done'"),
    );
  }
}

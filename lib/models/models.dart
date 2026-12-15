const roomTypes = ['Single', 'Double', 'Suite'];
const roomStatuses = ['Available', 'Occupied', 'Cleaning', 'Maintenance'];
const housekeepingTasks = [
  'Full clean',
  'Change linen',
  'Restock minibar',
  'Inspection',
];
const housekeepingStatuses = ['Pending', 'In progress', 'Done'];

String dateOnly(DateTime d) => d.toIso8601String().substring(0, 10);

class Room {
  final int? id;
  final String number;
  final String type;
  final double price;
  final String status;

  const Room({
    this.id,
    required this.number,
    required this.type,
    required this.price,
    required this.status,
  });

  factory Room.fromMap(Map<String, Object?> m) => Room(
        id: m['id'] as int?,
        number: m['number'] as String,
        type: m['type'] as String,
        price: (m['price'] as num).toDouble(),
        status: m['status'] as String,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'number': number,
        'type': type,
        'price': price,
        'status': status,
      };
}

class Booking {
  final int? id;
  final String guestName;
  final String phone;
  final int roomId;
  final String? roomNumber; // filled by the JOIN query, not stored
  final DateTime checkIn;
  final DateTime checkOut;
  final String note;

  const Booking({
    this.id,
    required this.guestName,
    required this.phone,
    required this.roomId,
    this.roomNumber,
    required this.checkIn,
    required this.checkOut,
    this.note = '',
  });

  factory Booking.fromMap(Map<String, Object?> m) => Booking(
        id: m['id'] as int?,
        guestName: m['guest_name'] as String,
        phone: m['phone'] as String,
        roomId: m['room_id'] as int,
        roomNumber: m['room_number'] as String?,
        checkIn: DateTime.parse(m['check_in'] as String),
        checkOut: DateTime.parse(m['check_out'] as String),
        note: (m['note'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'guest_name': guestName,
        'phone': phone,
        'room_id': roomId,
        'check_in': dateOnly(checkIn),
        'check_out': dateOnly(checkOut),
        'note': note,
      };
}

class HousekeepingLog {
  final int? id;
  final int roomId;
  final String? roomNumber; // filled by the JOIN query, not stored
  final String task;
  final String staff;
  final String status;
  final String note;
  final DateTime loggedAt;

  const HousekeepingLog({
    this.id,
    required this.roomId,
    this.roomNumber,
    required this.task,
    required this.staff,
    required this.status,
    this.note = '',
    required this.loggedAt,
  });

  factory HousekeepingLog.fromMap(Map<String, Object?> m) => HousekeepingLog(
        id: m['id'] as int?,
        roomId: m['room_id'] as int,
        roomNumber: m['room_number'] as String?,
        task: m['task'] as String,
        staff: m['staff'] as String,
        status: m['status'] as String,
        note: (m['note'] as String?) ?? '',
        loggedAt: DateTime.parse(m['logged_at'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'room_id': roomId,
        'task': task,
        'staff': staff,
        'status': status,
        'note': note,
        'logged_at': loggedAt.toIso8601String(),
      };
}

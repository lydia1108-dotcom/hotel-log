const roomTypes = ['Single', 'Double', 'Suite'];
const roomStatuses = ['Available', 'Occupied', 'Cleaning', 'Maintenance'];
const bookingStatuses = ['Reserved', 'Checked in', 'Checked out', 'Cancelled'];
const housekeepingTasks = [
  'Full clean',
  'Change linen',
  'Restock minibar',
  'Inspection',
];
const housekeepingStatuses = ['Pending', 'In progress', 'Done'];
const priorities = ['High', 'Medium', 'Low'];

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
  final String? roomNumber; // from JOIN, not stored in bookings
  final String? roomType; // from JOIN
  final double? roomPrice; // from JOIN
  final DateTime checkIn;
  final DateTime checkOut;
  final String status;
  final String note;

  const Booking({
    this.id,
    required this.guestName,
    required this.phone,
    required this.roomId,
    this.roomNumber,
    this.roomType,
    this.roomPrice,
    required this.checkIn,
    required this.checkOut,
    this.status = 'Reserved',
    this.note = '',
  });

  int get nights => checkOut.difference(checkIn).inDays;

  factory Booking.fromMap(Map<String, Object?> m) => Booking(
        id: m['id'] as int?,
        guestName: m['guest_name'] as String,
        phone: m['phone'] as String,
        roomId: m['room_id'] as int,
        roomNumber: m['room_number'] as String?,
        roomType: m['room_type'] as String?,
        roomPrice: (m['room_price'] as num?)?.toDouble(),
        checkIn: DateTime.parse(m['check_in'] as String),
        checkOut: DateTime.parse(m['check_out'] as String),
        status: (m['status'] as String?) ?? 'Reserved',
        note: (m['note'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'guest_name': guestName,
        'phone': phone,
        'room_id': roomId,
        'check_in': dateOnly(checkIn),
        'check_out': dateOnly(checkOut),
        'status': status,
        'note': note,
      };
}

class HousekeepingLog {
  final int? id;
  final int roomId;
  final String? roomNumber; // from JOIN
  final String? roomType; // from JOIN
  final String task;
  final String staff;
  final String status;
  final String priority;
  final String note;
  final DateTime loggedAt;

  const HousekeepingLog({
    this.id,
    required this.roomId,
    this.roomNumber,
    this.roomType,
    required this.task,
    required this.staff,
    required this.status,
    this.priority = 'Medium',
    this.note = '',
    required this.loggedAt,
  });

  HousekeepingLog withStatus(String newStatus) => HousekeepingLog(
        id: id,
        roomId: roomId,
        roomNumber: roomNumber,
        roomType: roomType,
        task: task,
        staff: staff,
        status: newStatus,
        priority: priority,
        note: note,
        loggedAt: loggedAt,
      );

  factory HousekeepingLog.fromMap(Map<String, Object?> m) => HousekeepingLog(
        id: m['id'] as int?,
        roomId: m['room_id'] as int,
        roomNumber: m['room_number'] as String?,
        roomType: m['room_type'] as String?,
        task: m['task'] as String,
        staff: m['staff'] as String,
        status: m['status'] as String,
        priority: (m['priority'] as String?) ?? 'Medium',
        note: (m['note'] as String?) ?? '',
        loggedAt: DateTime.parse(m['logged_at'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'room_id': roomId,
        'task': task,
        'staff': staff,
        'status': status,
        'priority': priority,
        'note': note,
        'logged_at': loggedAt.toIso8601String(),
      };
}

class DashboardStats {
  final int totalRooms;
  final int available;
  final int occupied;
  final int cleaning;
  final int maintenance;
  final int activeBookings;
  final int checkInsToday;
  final int checkOutsToday;
  final int pendingTasks;

  const DashboardStats({
    required this.totalRooms,
    required this.available,
    required this.occupied,
    required this.cleaning,
    required this.maintenance,
    required this.activeBookings,
    required this.checkInsToday,
    required this.checkOutsToday,
    required this.pendingTasks,
  });
}

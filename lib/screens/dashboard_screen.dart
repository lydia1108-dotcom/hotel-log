import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fmt = DateFormat('d MMM');
  DashboardStats? _stats;
  List<Booking> _upcoming = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = DatabaseHelper.instance;
      final stats = await db.getStats();
      final upcoming = await db.getUpcomingCheckIns();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _upcoming = upcoming;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, 'Could not load dashboard: $e');
    }
  }

  Widget _statCard(
      String label, int value, IconData icon, List<Color> colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold)),
                Text(label,
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
          Icon(icon, color: Colors.white70, size: 36),
        ],
      ),
    );
  }

  Widget _legend(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _roomsCard(DashboardStats s) {
    final colors = [
      statusColor('Available'),
      statusColor('Occupied'),
      statusColor('Cleaning'),
      statusColor('Maintenance'),
    ];
    final values = [
      s.available.toDouble(),
      s.occupied.toDouble(),
      s.cleaning.toDouble(),
      s.maintenance.toDouble(),
    ];
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Room status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (s.totalRooms == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Add rooms to see your room status here.',
                  style: TextStyle(color: Colors.grey)),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                            painter: DonutPainter(values, colors)),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${s.available}',
                              style: const TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.bold)),
                          const Text('available',
                              style: TextStyle(fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      _legend('Available', s.available, colors[0]),
                      _legend('Occupied', s.occupied, colors[1]),
                      _legend('Cleaning', s.cleaning, colors[2]),
                      _legend('Maintenance', s.maintenance, colors[3]),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _upcomingCard() {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Upcoming check-ins',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No upcoming reservations.',
                  style: TextStyle(color: Colors.grey)),
            )
          else
            ..._upcoming.map(
              (b) => ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: roomTypeColor(b.roomType).withAlpha(40),
                  foregroundColor: roomTypeColor(b.roomType),
                  child: FittedBox(child: Text(b.roomNumber ?? '?')),
                ),
                title: Text(b.guestName,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${_fmt.format(b.checkIn)} → ${_fmt.format(b.checkOut)}'),
                trailing: StatusChip(b.status),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : s == null
              ? const EmptyState(
                  icon: Icons.error_outline,
                  message: 'Dashboard data is not available.')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                          DateFormat('EEEE, d MMMM yyyy')
                              .format(DateTime.now()),
                          style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _statCard('Active bookings', s.activeBookings,
                              Icons.bookmark, const [
                            Color(0xFF4FACFE),
                            Color(0xFF00C6FB)
                          ]),
                          _statCard('Check-ins today', s.checkInsToday,
                              Icons.login, const [
                            Color(0xFF43E97B),
                            Color(0xFF38C9A0)
                          ]),
                          _statCard('Check-outs today', s.checkOutsToday,
                              Icons.logout, const [
                            Color(0xFFFFB347),
                            Color(0xFFFF8A5C)
                          ]),
                          _statCard('Pending tasks', s.pendingTasks,
                              Icons.cleaning_services, const [
                            Color(0xFFFF6B6B),
                            Color(0xFFFF8E72)
                          ]),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _roomsCard(s),
                      const SizedBox(height: 16),
                      _upcomingCard(),
                    ],
                  ),
                ),
    );
  }
}

/// Draws the donut chart for room status.
class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  DonutPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final stroke = size.width * 0.16;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0x229E9E9E);
    canvas.drawArc(rect, 0, 2 * pi, false, base);
    if (total == 0) return;
    double start = -pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = values[i] / total * 2 * pi;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter oldDelegate) => true;
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'booking_detail_screen.dart';
import 'booking_form_screen.dart';
import 'widgets.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _fmt = DateFormat('d MMM');
  List<Booking> _bookings = [];
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await DatabaseHelper.instance.getBookings();
      if (!mounted) return;
      setState(() {
        _bookings = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, 'Could not load bookings: $e');
    }
  }

  Future<void> _openNew() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const BookingFormScreen()),
    );
    if (saved == true) _load();
  }

  Future<void> _openDetail(Booking b) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BookingDetailScreen(booking: b)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _filter == 'All'
        ? _bookings
        : _bookings.where((b) => b.status == _filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNew,
        icon: const Icon(Icons.add),
        label: const Text('New booking'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                FilterBar(
                  options: ['All', ...bookingStatuses],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.calendar_month,
                          message: _bookings.isEmpty
                              ? 'No bookings yet.\nAdd a room first, then tap "New booking".'
                              : 'No bookings with this status.')
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 88),
                          itemCount: shown.length,
                          itemBuilder: (context, i) {
                            final b = shown[i];
                            return AppCard(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              padding: EdgeInsets.zero,
                              onTap: () => _openDetail(b),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                        width: 5,
                                        color: statusColor(b.status)),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                      'Room ${b.roomNumber} · ${b.roomType ?? ''}',
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 16)),
                                                ),
                                                StatusChip(b.status),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(children: [
                                              const Icon(Icons.person,
                                                  size: 16,
                                                  color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                  child: Text(b.guestName)),
                                            ]),
                                            const SizedBox(height: 4),
                                            Row(children: [
                                              const Icon(Icons.event,
                                                  size: 16,
                                                  color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Text(
                                                  '${_fmt.format(b.checkIn)} → ${_fmt.format(b.checkOut)} · ${b.nights} night${b.nights == 1 ? '' : 's'}',
                                                  style: const TextStyle(
                                                      color: Colors.grey)),
                                            ]),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

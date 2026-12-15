import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'booking_form_screen.dart';
import 'widgets.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _fmt = DateFormat('d MMM yyyy');
  List<Booking> _bookings = [];
  bool _loading = true;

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

  Future<void> _openForm([Booking? booking]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BookingFormScreen(booking: booking)),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Booking b) async {
    final ok = await confirmDelete(context, 'the booking for ${b.guestName}');
    if (!ok || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteBooking(b.id!);
      _load();
    } catch (e) {
      if (mounted) showMessage(context, 'Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('New booking'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _bookings.isEmpty
              ? const EmptyState(
                  icon: Icons.event_available,
                  message:
                      'No bookings yet.\nAdd a room first, then tap "New booking".')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: _bookings.length,
                  itemBuilder: (context, i) {
                    final b = _bookings[i];
                    final nights = b.checkOut.difference(b.checkIn).inDays;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        onTap: () => _openForm(b),
                        isThreeLine: true,
                        leading: CircleAvatar(child: Text(b.roomNumber ?? '?')),
                        title: Text(b.guestName),
                        subtitle: Text(
                            '${_fmt.format(b.checkIn)} → ${_fmt.format(b.checkOut)} '
                            '($nights night${nights == 1 ? '' : 's'})\n${b.phone}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(b),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'booking_form_screen.dart';
import 'widgets.dart';

/// Reservation details with Check-in / Check-out actions.
class BookingDetailScreen extends StatefulWidget {
  final Booking booking;
  const BookingDetailScreen({super.key, required this.booking});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final _fmt = DateFormat('EEE, d MMM yyyy');
  bool _busy = false;

  Booking get _b => widget.booking;

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BookingFormScreen(booking: _b)),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final ok = await confirmDelete(context, 'the booking for ${_b.guestName}');
    if (!ok || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteBooking(_b.id!);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, 'Delete failed: $e');
    }
  }

  Future<void> _setStatus(String status) async {
    setState(() => _busy = true);
    try {
      await DatabaseHelper.instance.changeBookingStatus(_b, status);
      if (!mounted) return;
      showMessage(context, 'Booking marked as $status');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, 'Could not update booking: $e');
    }
  }

  Widget _info(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _bottomBar() {
    if (_b.status != 'Reserved' && _b.status != 'Checked in') return null;
    final checkingIn = _b.status == 'Reserved';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            if (checkingIn) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _setStatus('Cancelled'),
                  child: const Text('Cancel booking'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _busy
                    ? null
                    : () => _setStatus(checkingIn ? 'Checked in' : 'Checked out'),
                icon: Icon(checkingIn ? Icons.login : Icons.logout),
                label: Text(checkingIn ? 'Check in guest' : 'Check out guest'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nights = _b.nights;
    final price = _b.roomPrice ?? 0;
    final total = nights * price;
    final c = roomTypeColor(_b.roomType);
    return Scaffold(
      appBar: AppBar(
        title: Text('Reservation #${_b.id}'),
        actions: [
          IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: _edit),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: _delete),
        ],
      ),
      bottomNavigationBar: _bottomBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [c, c.withAlpha(150)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.hotel, color: Colors.white, size: 44),
                  const SizedBox(height: 6),
                  Text('Room ${_b.roomNumber}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                  Text('${_b.roomType ?? ''} room',
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Booking details',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    StatusChip(_b.status),
                  ],
                ),
                const Divider(height: 24),
                _info(Icons.login, 'Check-in', _fmt.format(_b.checkIn)),
                _info(Icons.logout, 'Check-out', _fmt.format(_b.checkOut)),
                _info(Icons.nights_stay, 'Stay',
                    '$nights night${nights == 1 ? '' : 's'} × \$${price.toStringAsFixed(2)}'),
                _info(Icons.payments, 'Total',
                    '\$${total.toStringAsFixed(2)}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Guest',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Divider(height: 24),
                _info(Icons.person, 'Name', _b.guestName),
                _info(Icons.phone, 'Phone', _b.phone),
                if (_b.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_b.note),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

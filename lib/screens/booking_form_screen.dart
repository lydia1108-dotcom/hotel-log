import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'widgets.dart';

class BookingFormScreen extends StatefulWidget {
  final Booking? booking;
  const BookingFormScreen({super.key, this.booking});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fmt = DateFormat('d MMM yyyy');
  late final TextEditingController _guest;
  late final TextEditingController _phone;
  late final TextEditingController _note;
  List<Room> _rooms = [];
  int? _roomId;
  DateTime? _checkIn;
  DateTime? _checkOut;
  String? _dateError;
  late String _status;
  bool _loading = true;
  bool _saving = false;

  bool get _isEdit => widget.booking != null;

  @override
  void initState() {
    super.initState();
    final b = widget.booking;
    _guest = TextEditingController(text: b?.guestName ?? '');
    _phone = TextEditingController(text: b?.phone ?? '');
    _note = TextEditingController(text: b?.note ?? '');
    _roomId = b?.roomId;
    _status = b?.status ?? bookingStatuses.first;
    _checkIn = b?.checkIn;
    _checkOut = b?.checkOut;
    _loadRooms();
  }

  @override
  void dispose() {
    _guest.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadRooms() async {
    try {
      final rooms = await DatabaseHelper.instance.getRooms();
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, 'Could not load rooms: $e');
    }
  }

  Future<void> _pickDate(bool isCheckIn) async {
    final now = DateTime.now();
    final initial = (isCheckIn ? _checkIn : _checkOut) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (isCheckIn) {
        _checkIn = picked;
      } else {
        _checkOut = picked;
      }
      _dateError = null;
    });
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    String? dateError;
    if (_checkIn == null || _checkOut == null) {
      dateError = 'Pick both check-in and check-out dates';
    } else if (!_checkOut!.isAfter(_checkIn!)) {
      dateError = 'Check-out must be after check-in';
    }
    setState(() => _dateError = dateError);
    if (!formOk || dateError != null) return;

    setState(() => _saving = true);
    try {
      final db = DatabaseHelper.instance;
      final clash = await db.hasOverlap(
          _roomId!, _checkIn!, _checkOut!, widget.booking?.id);
      if (clash) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _dateError = 'This room is already booked for those dates';
        });
        return;
      }
      final booking = Booking(
        id: widget.booking?.id,
        guestName: _guest.text.trim(),
        phone: _phone.text.trim(),
        roomId: _roomId!,
        checkIn: _checkIn!,
        checkOut: _checkOut!,
        status: _status,
        note: _note.text.trim(),
      );
      if (_isEdit) {
        await db.updateBooking(booking);
      } else {
        await db.insertBooking(booking);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Could not save booking: $e');
    }
  }

  Widget _dateTile(String label, DateTime? value, bool isCheckIn) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () => _pickDate(isCheckIn),
        icon: const Icon(Icons.calendar_month),
        label: Text(value == null ? label : _fmt.format(value)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(_isEdit ? 'Edit booking' : 'New booking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_rooms.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('New booking')),
        body: const EmptyState(
            icon: Icons.hotel,
            message: 'Add at least one room before creating a booking.'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit booking' : 'New booking')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _guest,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Guest name', border: OutlineInputBorder()),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'Guest name is required';
                if (t.length < 2) return 'Name is too short';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Phone', border: OutlineInputBorder()),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'Phone is required';
                if (!RegExp(r'^[0-9+\- ]{7,15}$').hasMatch(t)) {
                  return 'Enter a valid phone number (7-15 digits)';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _roomId,
              decoration: const InputDecoration(
                  labelText: 'Room', border: OutlineInputBorder()),
              items: _rooms
                  .map((r) => DropdownMenuItem(
                      value: r.id, child: Text('Room ${r.number} · ${r.type}')))
                  .toList(),
              onChanged: (v) => setState(() => _roomId = v),
              validator: (v) => v == null ? 'Select a room' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _dateTile('Check-in', _checkIn, true),
                const SizedBox(width: 12),
                _dateTile('Check-out', _checkOut, false),
              ],
            ),
            if (_dateError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_dateError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                  labelText: 'Status', border: OutlineInputBorder()),
              items: bookingStatuses
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Note (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isEdit ? 'Save changes' : 'Create booking'),
            ),
          ],
        ),
      ),
    );
  }
}

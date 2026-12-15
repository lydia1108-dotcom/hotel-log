import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'widgets.dart';

class RoomFormScreen extends StatefulWidget {
  final Room? room;
  const RoomFormScreen({super.key, this.room});

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _price;
  late String _type;
  late String _status;
  bool _saving = false;

  bool get _isEdit => widget.room != null;

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    _number = TextEditingController(text: r?.number ?? '');
    _price = TextEditingController(text: r?.price.toString() ?? '');
    _type = r?.type ?? roomTypes.first;
    _status = r?.status ?? roomStatuses.first;
  }

  @override
  void dispose() {
    _number.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final room = Room(
      id: widget.room?.id,
      number: _number.text.trim(),
      type: _type,
      price: double.parse(_price.text.trim()),
      status: _status,
    );
    try {
      if (_isEdit) {
        await DatabaseHelper.instance.updateRoom(room);
      } else {
        await DatabaseHelper.instance.insertRoom(room);
      }
      if (mounted) Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(
          context,
          e.isUniqueConstraintError()
              ? 'Room number ${room.number} already exists'
              : 'Database error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit room' : 'Add room')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _number,
              decoration: const InputDecoration(
                  labelText: 'Room number', border: OutlineInputBorder()),
              maxLength: 6,
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'Room number is required';
                if (!RegExp(r'^[A-Za-z0-9\-]+$').hasMatch(t)) {
                  return 'Use letters, digits or - only';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(
                  labelText: 'Room type', border: OutlineInputBorder()),
              items: roomTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Price per night (\$)',
                  border: OutlineInputBorder()),
              validator: (v) {
                final p = double.tryParse(v?.trim() ?? '');
                if (p == null) return 'Enter a valid price';
                if (p <= 0) return 'Price must be more than 0';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                  labelText: 'Status', border: OutlineInputBorder()),
              items: roomStatuses
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isEdit ? 'Save changes' : 'Add room'),
            ),
          ],
        ),
      ),
    );
  }
}

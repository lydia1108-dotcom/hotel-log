import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'widgets.dart';

class HousekeepingFormScreen extends StatefulWidget {
  final HousekeepingLog? log;
  const HousekeepingFormScreen({super.key, this.log});

  @override
  State<HousekeepingFormScreen> createState() => _HousekeepingFormScreenState();
}

class _HousekeepingFormScreenState extends State<HousekeepingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _staff;
  late final TextEditingController _note;
  List<Room> _rooms = [];
  int? _roomId;
  late String _task;
  late String _status;
  late String _priority;
  bool _loading = true;
  bool _saving = false;

  bool get _isEdit => widget.log != null;

  @override
  void initState() {
    super.initState();
    final l = widget.log;
    _staff = TextEditingController(text: l?.staff ?? '');
    _note = TextEditingController(text: l?.note ?? '');
    _roomId = l?.roomId;
    _task = l?.task ?? housekeepingTasks.first;
    _status = l?.status ?? housekeepingStatuses.first;
    _priority = l?.priority ?? 'Medium';
    _loadRooms();
  }

  @override
  void dispose() {
    _staff.dispose();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final log = HousekeepingLog(
      id: widget.log?.id,
      roomId: _roomId!,
      task: _task,
      staff: _staff.text.trim(),
      status: _status,
      priority: _priority,
      note: _note.text.trim(),
      loggedAt: widget.log?.loggedAt ?? DateTime.now(),
    );
    try {
      if (_isEdit) {
        await DatabaseHelper.instance.updateLog(log);
      } else {
        await DatabaseHelper.instance.insertLog(log);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Could not save log: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Edit log' : 'Add log';
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_rooms.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const EmptyState(
            icon: Icons.hotel,
            message: 'Add at least one room before logging housekeeping.'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
            DropdownButtonFormField<String>(
              value: _task,
              decoration: const InputDecoration(
                  labelText: 'Task', border: OutlineInputBorder()),
              items: housekeepingTasks
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _task = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _staff,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Staff name', border: OutlineInputBorder()),
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Staff name is required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                  labelText: 'Status', border: OutlineInputBorder()),
              items: housekeepingStatuses
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _priority,
              decoration: const InputDecoration(
                  labelText: 'Priority', border: OutlineInputBorder()),
              items: priorities
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) => setState(() => _priority = v!),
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
              label: Text(_isEdit ? 'Save changes' : 'Add log'),
            ),
          ],
        ),
      ),
    );
  }
}

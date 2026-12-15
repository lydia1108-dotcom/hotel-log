import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'housekeeping_form_screen.dart';
import 'widgets.dart';

class HousekeepingScreen extends StatefulWidget {
  const HousekeepingScreen({super.key});

  @override
  State<HousekeepingScreen> createState() => _HousekeepingScreenState();
}

class _HousekeepingScreenState extends State<HousekeepingScreen> {
  final _fmt = DateFormat('d MMM, HH:mm');
  List<HousekeepingLog> _logs = [];
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await DatabaseHelper.instance.getLogs();
      if (!mounted) return;
      setState(() {
        _logs = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, 'Could not load logs: $e');
    }
  }

  Future<void> _openForm([HousekeepingLog? log]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HousekeepingFormScreen(log: log)),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(HousekeepingLog l) async {
    final ok = await confirmDelete(
        context, 'the ${l.task.toLowerCase()} log for room ${l.roomNumber}');
    if (!ok || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteLog(l.id!);
      _load();
    } catch (e) {
      if (mounted) showMessage(context, 'Delete failed: $e');
    }
  }

  Future<void> _advance(HousekeepingLog l, String next) async {
    try {
      await DatabaseHelper.instance.updateLog(l.withStatus(next));
      _load();
    } catch (e) {
      if (mounted) showMessage(context, 'Could not update task: $e');
    }
  }

  Widget _priorityTag(String priority) {
    final c = statusColor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(priority,
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _actionButton(HousekeepingLog l) {
    final String? next = l.status == 'Pending'
        ? 'In progress'
        : l.status == 'In progress'
            ? 'Done'
            : null;
    final label = l.status == 'Pending'
        ? 'Start'
        : l.status == 'In progress'
            ? 'Complete'
            : 'Done';
    final c = statusColor(l.status);
    return InkWell(
      onTap: next == null ? null : () => _advance(l, next),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: c.withAlpha(30),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c),
        ),
        child: Text(label,
            style:
                TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _card(HousekeepingLog l) {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      onTap: () => _openForm(l),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoomBadge(number: l.roomNumber ?? '?', type: l.roomType),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(l.staff,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 6),
                    _priorityTag(l.priority),
                  ],
                ),
                const SizedBox(height: 4),
                Text(l.task,
                    style: TextStyle(
                        color: statusColor(l.status),
                        fontWeight: FontWeight.bold,
                        decoration: l.status == 'Done'
                            ? TextDecoration.lineThrough
                            : null)),
                if (l.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(l.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12)),
                  ),
                const SizedBox(height: 6),
                StatusChip(l.status),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_fmt.format(l.loggedAt),
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onSelected: (v) =>
                        v == 'edit' ? _openForm(l) : _delete(l),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              _actionButton(l),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _filter == 'All'
        ? _logs
        : _logs.where((l) => l.status == _filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Housekeeping')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                FilterBar(
                  options: ['All', ...housekeepingStatuses],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.cleaning_services,
                          message: _logs.isEmpty
                              ? 'No housekeeping tasks yet.\nAdd a room first, then tap "Add task".'
                              : 'No tasks with this status.')
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 88),
                          itemCount: shown.length,
                          itemBuilder: (context, i) => _card(shown[i]),
                        ),
                ),
              ],
            ),
    );
  }
}

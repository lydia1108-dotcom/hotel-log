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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Housekeeping log')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add log'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _logs.isEmpty
              ? const EmptyState(
                  icon: Icons.cleaning_services,
                  message:
                      'No housekeeping logs yet.\nAdd a room first, then tap "Add log".')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: _logs.length,
                  itemBuilder: (context, i) {
                    final l = _logs[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        onTap: () => _openForm(l),
                        isThreeLine: true,
                        leading: CircleAvatar(child: Text(l.roomNumber ?? '?')),
                        title: Text(l.task),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${l.staff} · ${_fmt.format(l.loggedAt)}'),
                              StatusChip(l.status),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(l),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

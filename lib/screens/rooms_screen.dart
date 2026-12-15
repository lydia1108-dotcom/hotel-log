import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'room_form_screen.dart';
import 'widgets.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<Room> _rooms = [];
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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

  Future<void> _openForm([Room? room]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RoomFormScreen(room: room)),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Room room) async {
    final ok = await confirmDelete(
        context, 'room ${room.number} (and its bookings and logs)');
    if (!ok || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteRoom(room.id!);
      _load();
    } catch (e) {
      if (mounted) showMessage(context, 'Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _filter == 'All'
        ? _rooms
        : _rooms.where((r) => r.status == _filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Rooms')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add room'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                FilterBar(
                  options: ['All', ...roomStatuses],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.hotel,
                          message: _rooms.isEmpty
                              ? 'No rooms yet.\nTap "Add room" to create one.'
                              : 'No rooms with this status.')
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 88),
                          itemCount: shown.length,
                          itemBuilder: (context, i) {
                            final r = shown[i];
                            return AppCard(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              onTap: () => _openForm(r),
                              child: Row(
                                children: [
                                  RoomBadge(number: r.number, type: r.type),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('${r.type} room',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16)),
                                        const SizedBox(height: 2),
                                        Text(
                                            '\$${r.price.toStringAsFixed(2)} / night',
                                            style: const TextStyle(
                                                color: Colors.grey)),
                                        const SizedBox(height: 6),
                                        StatusChip(r.status),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _delete(r),
                                  ),
                                ],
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

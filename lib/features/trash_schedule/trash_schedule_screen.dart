import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_feedback_service.dart';
import '../../core/theme/app_background.dart';

class TrashScheduleScreen extends StatefulWidget {
  const TrashScheduleScreen({super.key});

  @override
  State<TrashScheduleScreen> createState() => _TrashScheduleScreenState();
}

class _TrashScheduleScreenState extends State<TrashScheduleScreen> {
  static const _storageKey = 'trash_schedules_v2';
  static const _legacyStorageKey = 'trash_schedules_data';
  static const _lastWeekKey = 'trash_last_week_key';
  static const _membersKey = 'finance_members_data';

  static const Map<int, String> _weekdayNames = {
    DateTime.monday: 'Senin',
    DateTime.tuesday: 'Selasa',
    DateTime.wednesday: 'Rabu',
    DateTime.thursday: 'Kamis',
    DateTime.friday: 'Jumat',
    DateTime.saturday: 'Sabtu',
    DateTime.sunday: 'Minggu',
  };

  final List<Map<String, dynamic>> _defaultSchedules = [
    {
      'day': 'Senin',
      'weekday': DateTime.monday,
      'type': 'Organik (Sisa Dapur)',
      'pic': 'Kamu',
      'hour': 7,
      'minute': 0,
      'done': false,
      'notified': false,
    },
    {
      'day': 'Rabu',
      'weekday': DateTime.wednesday,
      'type': 'Anorganik (Plastik/Kertas)',
      'pic': 'Raka',
      'hour': 7,
      'minute': 0,
      'done': false,
      'notified': false,
    },
    {
      'day': 'Jumat',
      'weekday': DateTime.friday,
      'type': 'Organik & Residu',
      'pic': 'Kamu',
      'hour': 7,
      'minute': 0,
      'done': false,
      'notified': false,
    },
    {
      'day': 'Minggu',
      'weekday': DateTime.sunday,
      'type': 'Bersih-bersih Total',
      'pic': 'Bersama',
      'hour': 8,
      'minute': 0,
      'done': false,
      'notified': false,
    },
  ];

  final List<Map<String, dynamic>> _schedules = [];
  List<String> _members = ['Kamu', 'Raka'];
  Timer? _reminderTimer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrashSchedules();
    _reminderTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkScheduleReminders(),
    );
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }

  String _currentWeekKey() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
  }

  void _sortSchedules() {
    _schedules.sort((a, b) {
      final dayCompare = (a['weekday'] as int).compareTo(b['weekday'] as int);
      if (dayCompare != 0) return dayCompare;
      final aMinutes = (a['hour'] as int) * 60 + (a['minute'] as int);
      final bMinutes = (b['hour'] as int) * 60 + (b['minute'] as int);
      return aMinutes.compareTo(bMinutes);
    });
  }

  void _rotatePics() {
    if (_members.length < 2) return;
    for (final s in _schedules) {
      final currentPic = s['pic'] as String;
      final idx = _members.indexOf(currentPic);
      if (idx != -1) {
        s['pic'] = _members[(idx + 1) % _members.length];
      }
    }
  }

  Future<void> _loadTrashSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMembers = prefs.getStringList(_membersKey);
    if (savedMembers != null && savedMembers.isNotEmpty) {
      _members = savedMembers;
    }

    final savedV2 = prefs.getString(_storageKey);
    final savedLegacy = prefs.getString(_legacyStorageKey);
    final lastWeek = prefs.getString(_lastWeekKey);
    final currentWeek = _currentWeekKey();

    if (savedV2 != null && savedV2.isNotEmpty) {
      final List decoded = jsonDecode(savedV2) as List;
      _schedules
        ..clear()
        ..addAll(decoded.map((e) => Map<String, dynamic>.from(e as Map)));
    } else {
      _schedules
        ..clear()
        ..addAll(_defaultSchedules.map((e) => Map<String, dynamic>.from(e)));
      if (savedLegacy != null && savedLegacy.isNotEmpty) {
        final List decoded = jsonDecode(savedLegacy) as List;
        for (int i = 0; i < _schedules.length && i < decoded.length; i++) {
          _schedules[i]['done'] = decoded[i]['done'] as bool;
        }
      }
    }

    _sortSchedules();

    // Reset & rotasi PIC otomatis saat berganti minggu
    if (lastWeek != null && lastWeek != currentWeek) {
      for (final s in _schedules) {
        s['done'] = false;
        s['notified'] = false;
      }
      _rotatePics();
      await prefs.setString(_lastWeekKey, currentWeek);
      await _saveTrashSchedules();
    } else if (lastWeek == null) {
      await prefs.setString(_lastWeekKey, currentWeek);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTrashSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_schedules));
    await prefs.setString(_lastWeekKey, _currentWeekKey());
  }

  String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _checkScheduleReminders() {
    if (!mounted) return;
    final nowDate = DateTime.now();
    final nowTime = TimeOfDay.now();

    for (int i = 0; i < _schedules.length; i++) {
      final item = _schedules[i];
      final isDone = item['done'] as bool;
      final alreadyNotified = item['notified'] as bool;
      final weekday = item['weekday'] as int;
      final hour = item['hour'] as int;
      final minute = item['minute'] as int;

      if (!isDone &&
          !alreadyNotified &&
          nowDate.weekday == weekday &&
          hour == nowTime.hour &&
          minute == nowTime.minute) {
        setState(() {
          _schedules[i]['notified'] = true;
        });
        _saveTrashSchedules();
        _showTrashAlert(
          day: item['day'] as String,
          type: item['type'] as String,
          pic: item['pic'] as String,
          hour: hour,
          minute: minute,
        );
      }
    }
  }

  void _showTrashAlert({
    required String day,
    required String type,
    required String pic,
    required int hour,
    required int minute,
  }) {
    NotificationFeedbackService.trigger();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.notifications_active,
          color: Color(0xFFD97706),
          size: 40,
        ),
        title: Text('Waktunya Buang Sampah! ($day)'),
        content: Text(
          'Jenis: $type\nGiliran (PIC): $pic\nJadwal: ${_formatTime(hour, minute)}\n\nSegera keluarkan sampah sekarang.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Oke, Siap!'),
          ),
        ],
      ),
    );
  }

  void _showScheduleDialog({int? editIndex}) {
    final isEdit = editIndex != null;
    final existing = isEdit ? _schedules[editIndex] : null;

    int selectedWeekday =
        (existing?['weekday'] as int?) ?? DateTime.monday;
    final typeCtrl = TextEditingController(
      text: (existing?['type'] as String?) ?? '',
    );
    final picCtrl = TextEditingController(
      text: (existing?['pic'] as String?) ?? _members.first,
    );
    TimeOfDay selectedTime = TimeOfDay(
      hour: (existing?['hour'] as int?) ?? 7,
      minute: (existing?['minute'] as int?) ?? 0,
    );

    final picSuggestions = <String>{..._members, 'Bersama'}.toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Jadwal Sampah' : 'Tambah Jadwal Sampah'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedWeekday,
                  decoration: const InputDecoration(
                    labelText: 'Hari',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _weekdayNames.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedWeekday = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: typeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Jenis Sampah / Tugas',
                    hintText: 'Contoh: Organik (Sisa Dapur)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: picCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Penanggung Jawab (PIC)',
                    hintText: 'Contoh: Kamu / Raka / Bersama',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: picSuggestions.map((name) {
                    return ActionChip(
                      label: Text(name, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        setDialogState(() => picCtrl.text = name);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.alarm, color: Color(0xFF0F766E)),
                  title: const Text('Jam Pengingat'),
                  subtitle: Text(
                    _formatTime(selectedTime.hour, selectedTime.minute),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() => selectedTime = picked);
                      }
                    },
                    child: const Text('Pilih'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final type = typeCtrl.text.trim();
                final pic = picCtrl.text.trim().isEmpty
                    ? _members.first
                    : picCtrl.text.trim();
                if (type.isNotEmpty) {
                  setState(() {
                    final newData = {
                      'day': _weekdayNames[selectedWeekday] ?? 'Senin',
                      'weekday': selectedWeekday,
                      'type': type,
                      'pic': pic,
                      'hour': selectedTime.hour,
                      'minute': selectedTime.minute,
                      'done': isEdit ? (existing!['done'] as bool) : false,
                      'notified': false,
                    };
                    if (isEdit) {
                      _schedules[editIndex] = newData;
                    } else {
                      _schedules.add(newData);
                    }
                    _sortSchedules();
                  });
                  _saveTrashSchedules();
                  Navigator.pop(ctx);
                }
              },
              child: Text(isEdit ? 'Perbarui' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingToday = _schedules.where((s) => s['done'] == false).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sampah'),
        actions: [
          const WallpaperActionButton(),
          IconButton(
            tooltip: 'Putar Giliran PIC',
            icon: const Icon(Icons.sync),
            onPressed: _schedules.isEmpty
                ? null
                : () {
                    setState(() => _rotatePics());
                    _saveTrashSchedules();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Giliran PIC berhasil diputar!'),
                      ),
                    );
                  },
          ),
          IconButton(
            tooltip: 'Tes Notifikasi & Suara',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: _schedules.isEmpty
                ? null
                : () {
                    final sample = _schedules.firstWhere(
                      (s) => s['done'] == false,
                      orElse: () => _schedules.first,
                    );
                    _showTrashAlert(
                      day: sample['day'] as String,
                      type: sample['type'] as String,
                      pic: sample['pic'] as String,
                      hour: sample['hour'] as int,
                      minute: sample['minute'] as int,
                    );
                  },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showScheduleDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Jadwal'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: const Color(0xFFFEF3C7),
                  child: ListTile(
                    leading: const Icon(
                      Icons.notifications_active,
                      color: Color(0xFFD97706),
                    ),
                    title: const Text(
                      'Pengingat & Rotasi Mingguan Aktif',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '$pendingToday jadwal belum selesai • Reset & rotasi PIC tiap Senin.',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_schedules.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text('Belum ada jadwal. Tekan + Tambah Jadwal.'),
                    ),
                  )
                else
                  ..._schedules.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final s = entry.value;
                    final isDone = s['done'] as bool;
                    final hour = s['hour'] as int;
                    final minute = s['minute'] as int;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () => _showScheduleDialog(editIndex: idx),
                        leading: Checkbox(
                          value: isDone,
                          onChanged: (val) {
                            setState(() {
                              _schedules[idx]['done'] = val ?? false;
                            });
                            _saveTrashSchedules();
                          },
                        ),
                        title: Text(
                          '${s['day']} — ${s['type']}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          'PIC: ${s['pic']} • Jam: ${_formatTime(hour, minute)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit Jadwal',
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Color(0xFF0F766E),
                              ),
                              onPressed: () =>
                                  _showScheduleDialog(editIndex: idx),
                            ),
                            IconButton(
                              tooltip: 'Hapus Jadwal',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() => _schedules.removeAt(idx));
                                _saveTrashSchedules();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_feedback_service.dart';
import '../../core/theme/app_background.dart';

class BuddyScreen extends StatefulWidget {
  const BuddyScreen({super.key});

  @override
  State<BuddyScreen> createState() => _BuddyScreenState();
}

class _BuddyScreenState extends State<BuddyScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static final _habits = <Map<String, dynamic>>[];
  static const String _storageKey = 'buddy_habits_data';
  static const String _lastDateKey = 'buddy_last_date';

  Timer? _reminderTimer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHabits();
    _reminderTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkReminders(),
    );
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  // Ambil data tersimpan dari memori HP & lakukan reset harian otomatis
  Future<void> _loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedJson = prefs.getString(_storageKey);
    final String? lastDate = prefs.getString(_lastDateKey);
    final String today = _todayKey();

    if (savedJson != null && savedJson.isNotEmpty) {
      final List decoded = jsonDecode(savedJson) as List;
      _habits
        ..clear()
        ..addAll(decoded.map((item) {
          return {
            'title': item['title'] as String,
            'time': TimeOfDay(
              hour: item['hour'] as int,
              minute: item['minute'] as int,
            ),
            'streak': item['streak'] as int,
            'done': item['done'] as bool,
            'notified': item['notified'] as bool,
          };
        }));
    }

    if (lastDate != null && lastDate != today && _habits.isNotEmpty) {
      for (final habit in _habits) {
        if (habit['done'] != true) {
          habit['streak'] = 0;
        }
        habit['done'] = false;
        habit['notified'] = false;
      }
      await prefs.setString(_lastDateKey, today);
      await _saveHabits();
    } else if (lastDate == null) {
      await prefs.setString(_lastDateKey, today);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // Simpan perubahan ke memori HP
  Future<void> _saveHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_habits.map((h) {
      final time = h['time'] as TimeOfDay;
      return {
        'title': h['title'],
        'hour': time.hour,
        'minute': time.minute,
        'streak': h['streak'],
        'done': h['done'],
        'notified': h['notified'],
      };
    }).toList());

    await prefs.setString(_storageKey, encoded);
    await prefs.setString(_lastDateKey, _todayKey());
  }

  void _checkReminders() {
    if (!mounted) return;
    final now = TimeOfDay.now();

    for (int i = 0; i < _habits.length; i++) {
      final habit = _habits[i];
      final isDone = habit['done'] as bool;
      final alreadyNotified = habit['notified'] as bool;
      final time = habit['time'] as TimeOfDay;

      if (!isDone &&
          !alreadyNotified &&
          time.hour == now.hour &&
          time.minute == now.minute) {
        setState(() {
          _habits[i]['notified'] = true;
        });
        _saveHabits();
        _showReminderAlert(habit['title'] as String, time);
      }
    }
  }

  void _showReminderAlert(String title, TimeOfDay time) {
    NotificationFeedbackService.trigger();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.notifications_active,
          color: Colors.orange,
          size: 36,
        ),
        title: const Text('Pengingat Kebiasaan!'),
        content: Text(
          'Sudah waktunya (${_formatTime(time)}) untuk:\n"$title"',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Oke, Kerjakan!'),
          ),
        ],
      ),
    );
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _buddyMessage(double progress, int total) {
    if (total == 0) {
      return 'Hai! Aku Buddy. Tambahkan kebiasaan pertamamu agar harimu lebih teratur.';
    }
    if (progress == 0) {
      return 'Semangat! Mulai dari satu kebiasaan kecil hari ini ya.';
    }
    if (progress < 1.0) {
      return 'Keren! Progresmu sudah ${(progress * 100).toStringAsFixed(0)}%, lanjutkan!';
    }
    return 'Luar biasa! Semua kebiasaan hari ini sudah beres. Pertahankan streak-mu!';
  }

  void _showAddHabitDialog() {
    final titleCtrl = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah Jadwal Kebiasaan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kebiasaan',
                    hintText: 'Contoh: Siram tanaman / Matikan kompor',
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.alarm, color: Color(0xFF0F766E)),
                  title: const Text('Jam Pengingat'),
                  subtitle: Text(_formatTime(selectedTime)),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedTime = picked;
                        });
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
                final title = titleCtrl.text.trim();
                if (title.isNotEmpty) {
                  setState(() {
                    _habits.add({
                      'title': title,
                      'time': selectedTime,
                      'streak': 0,
                      'done': false,
                      'notified': false,
                    });
                  });
                  _saveHabits();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Jadwal "$title" tersimpan untuk pukul ${_formatTime(selectedTime)}',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final completed = _habits.where((h) => h['done'] == true).length;
    final progress = _habits.isEmpty ? 0.0 : completed / _habits.length;
    final pendingCount = _habits.length - completed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buddy Kebiasaan'),
        actions: [
          const WallpaperActionButton(),
          IconButton(
            tooltip: 'Tes Notifikasi & Getar',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {
              final sampleTitle = _habits.isNotEmpty
                  ? _habits.first['title'] as String
                  : 'Kebiasaan Harian';
              _showReminderAlert(sampleTitle, TimeOfDay.now());
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddHabitDialog,
        icon: const Icon(Icons.add_alarm),
        label: const Text('Tambah Jadwal'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Kartu Maskot Buddy
                Card(
                  color: const Color(0xFFF0FDFA),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0F766E),
                      child: Icon(
                        progress == 1.0 && _habits.isNotEmpty
                            ? Icons.emoji_events
                            : Icons.sentiment_satisfied_alt,
                        color: Colors.white,
                      ),
                    ),
                    title: const Text(
                      'Buddy',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(_buddyMessage(progress, _habits.length)),
                  ),
                ),

                if (pendingCount > 0)
                  Card(
                    color: const Color(0xFFFEF3C7),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const Icon(
                        Icons.notifications_active,
                        color: Color(0xFFD97706),
                      ),
                      title: Text(
                        'Masih ada $pendingCount jadwal belum selesai!',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Peringatan otomatis akan muncul sesuai jam yang diatur.',
                      ),
                    ),
                  ),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Progress Hari Ini',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '$completed / ${_habits.length} Selesai',
                              style: const TextStyle(
                                color: Color(0xFF0F766E),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            backgroundColor: Colors.grey.shade200,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Daftar Kebiasaan & Jadwal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                if (_habits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Belum ada jadwal. Tekan + Tambah Jadwal.'),
                    ),
                  )
                else
                  ..._habits.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final habit = entry.value;
                    final isDone = habit['done'] as bool;
                    final time = habit['time'] as TimeOfDay;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: CheckboxListTile(
                        value: isDone,
                        onChanged: (val) {
                          final nextDone = val ?? false;
                          setState(() {
                            final currentStreak = habit['streak'] as int;
                            if (nextDone && !isDone) {
                              _habits[idx]['streak'] = currentStreak + 1;
                            } else if (!nextDone && isDone && currentStreak > 0) {
                              _habits[idx]['streak'] = currentStreak - 1;
                            }
                            _habits[idx]['done'] = nextDone;
                          });
                          _saveHabits();
                        },
                        title: Text(
                          habit['title'] as String,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          'Jam: ${_formatTime(time)} • Streak: ${habit['streak']} hari',
                        ),
                        secondary: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            setState(() {
                              _habits.removeAt(idx);
                            });
                            _saveHabits();
                          },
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

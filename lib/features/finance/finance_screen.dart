import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_background.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  String _danaNumber = '089678348780';
  int _savingsTarget = 5000000;
  final _members = <String>['Kamu', 'Raka'];
  final _expenses = <Map<String, dynamic>>[];
  final _savings = <Map<String, dynamic>>[];

  bool _isLoading = true;

  static const _keyDana = 'finance_dana_number';
  static const _keySavingsTarget = 'finance_savings_target';
  static const _keyMembers = 'finance_members_data';
  static const _keyExpenses = 'finance_expenses_data';
  static const _keySavings = 'finance_savings_data';

  @override
  void initState() {
    super.initState();
    _loadFinanceData();
  }

  Future<void> _loadFinanceData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDana = prefs.getString(_keyDana);
    final savedTarget = prefs.getInt(_keySavingsTarget);
    final savedMembers = prefs.getStringList(_keyMembers);
    final savedExpenses = prefs.getString(_keyExpenses);
    final savedSavings = prefs.getString(_keySavings);

    if (savedDana != null && savedDana.isNotEmpty) {
      _danaNumber = savedDana;
    }

    if (savedTarget != null && savedTarget > 0) {
      _savingsTarget = savedTarget;
    }

    if (savedMembers != null && savedMembers.isNotEmpty) {
      _members
        ..clear()
        ..addAll(savedMembers);
    }

    if (savedExpenses != null && savedExpenses.isNotEmpty) {
      final List decoded = jsonDecode(savedExpenses) as List;
      _expenses
        ..clear()
        ..addAll(decoded.map((e) => Map<String, dynamic>.from(e as Map)));
    }

    if (savedSavings != null && savedSavings.isNotEmpty) {
      final List decoded = jsonDecode(savedSavings) as List;
      _savings
        ..clear()
        ..addAll(decoded.map((s) => Map<String, dynamic>.from(s as Map)));
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveFinanceData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDana, _danaNumber);
    await prefs.setInt(_keySavingsTarget, _savingsTarget);
    await prefs.setStringList(_keyMembers, _members);
    await prefs.setString(_keyExpenses, jsonEncode(_expenses));
    await prefs.setString(_keySavings, jsonEncode(_savings));
  }

  void _editDanaNumber() {
    final ctrl = TextEditingController(text: _danaNumber);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur Nomor DANA'),
        content: SingleChildScrollView(
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor DANA Kamu',
              hintText: 'Contoh: 089678348780',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final numText = ctrl.text.trim();
              if (numText.isNotEmpty) {
                setState(() => _danaNumber = numText);
                _saveFinanceData();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _editSavingsTarget() {
    final ctrl = TextEditingController(text: _savingsTarget.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur Target Tabungan'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Target Nominal (Rp)',
            hintText: 'Contoh: 2000000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? 0;
              if (val > 0) {
                setState(() => _savingsTarget = val);
                _saveFinanceData();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _manageMembersDialog() {
    final memberCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Anggota Split Bill'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: memberCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Anggota',
                          hintText: 'Contoh: Budi',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        final name = memberCtrl.text.trim();
                        if (name.isNotEmpty && !_members.contains(name)) {
                          setState(() => _members.add(name));
                          setDialogState(() {});
                          memberCtrl.clear();
                          _saveFinanceData();
                        }
                      },
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _members.map((m) {
                    return Chip(
                      label: Text(m),
                      onDeleted: _members.length > 1
                          ? () {
                              setState(() => _members.remove(m));
                              setDialogState(() {});
                              _saveFinanceData();
                            }
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }

  void _copyDanaNumber() {
    Clipboard.setData(ClipboardData(text: _danaNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Nomor DANA $_danaNumber disalin! Silakan transfer di aplikasi DANA.',
        ),
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
  }

  void _showAddDialog({required bool isSaving}) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    bool isSplit = !isSaving && _members.length > 1;
    String selectedPayer = _members.isNotEmpty ? _members.first : 'Kamu';
    final selectedParticipants = Set<String>.from(_members);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            isSaving ? 'Catat Tabungan ke DANA' : 'Tambah Pengeluaran',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSaving)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet,
                          color: Color(0xFF0284C7),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tujuan DANA: $_danaNumber',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18),
                          onPressed: _copyDanaNumber,
                          tooltip: 'Salin Nomor',
                        ),
                      ],
                    ),
                  ),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText:
                        isSaving ? 'Keterangan Tabungan' : 'Nama Pengeluaran',
                    hintText: isSaving
                        ? 'Contoh: Nabung Mingguan'
                        : 'Contoh: Air Galon / Listrik',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rp)',
                    hintText: 'Contoh: 50000',
                  ),
                ),
                if (!isSaving) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Bagi Tagihan (Split Bill)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Hitung patungan otomatis per orang',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: isSplit,
                    onChanged: (val) => setDialogState(() => isSplit = val),
                  ),
                  if (isSplit) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPayer,
                      decoration: const InputDecoration(
                        labelText: 'Dibayar duluan oleh',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: _members
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedPayer = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Peserta patungan:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: _members.map((m) {
                        final selected = selectedParticipants.contains(m);
                        return FilterChip(
                          label: Text(m),
                          selected: selected,
                          onSelected: (val) {
                            setDialogState(() {
                              if (val) {
                                selectedParticipants.add(m);
                              } else if (selectedParticipants.length > 1) {
                                selectedParticipants.remove(m);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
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
                final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                if (title.isNotEmpty && amount > 0) {
                  setState(() {
                    if (isSaving) {
                      _savings.insert(0, {
                        'title': title,
                        'payer': 'DANA ($_danaNumber)',
                        'amount': amount,
                        'date': _todayLabel(),
                      });
                    } else {
                      final participants = isSplit
                          ? selectedParticipants.toList()
                          : <String>[selectedPayer];
                      final paidStatus = <String, bool>{
                        for (final p in participants) p: p == selectedPayer,
                      };
                      _expenses.insert(0, {
                        'title': title,
                        'payer': selectedPayer,
                        'amount': amount,
                        'date': _todayLabel(),
                        'isSplit': isSplit && participants.length > 1,
                        'participants': participants,
                        'paidStatus': paidStatus,
                      });
                    }
                  });
                  _saveFinanceData();
                  Navigator.pop(ctx);
                  if (isSaving) {
                    _copyDanaNumber();
                  }
                }
              },
              child: Text(isSaving ? 'Simpan & Salin No. DANA' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSplitDetailDialog(int expenseIndex) {
    final item = _expenses[expenseIndex];
    final amount = item['amount'] as int;
    final payer = (item['payer'] as String?) ?? 'Kamu';
    final participants =
        List<String>.from(item['participants'] as List? ?? [payer]);
    final paidStatus = Map<String, bool>.from(
      (item['paidStatus'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v as bool),
          ) ??
          {for (final p in participants) p: p == payer},
    );
    final perPerson =
        participants.isEmpty ? amount : (amount / participants.length).ceil();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Split Bill: ${item['title']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${_formatRupiah(amount)} • Dibayar oleh $payer',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Patungan per orang: ${_formatRupiah(perPerson)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F766E),
                  ),
                ),
                const Divider(height: 20),
                ...participants.map((person) {
                  final isPaid = paidStatus[person] ?? false;
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isPaid,
                    title: Text(person),
                    subtitle: Text(
                      person == payer
                          ? 'Pembayar utama'
                          : (isPaid ? 'Sudah bayar' : 'Belum bayar'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isPaid
                            ? const Color(0xFF15803D)
                            : const Color(0xFFD97706),
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        paidStatus[person] = val ?? false;
                        _expenses[expenseIndex]['paidStatus'] = paidStatus;
                      });
                      setDialogState(() {});
                      _saveFinanceData();
                    },
                  );
                }),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, int> _calculateUnpaidSummary() {
    final owed = <String, int>{};
    for (final item in _expenses) {
      if (item['isSplit'] != true) continue;
      final amount = item['amount'] as int;
      final participants = List<String>.from(item['participants'] as List? ?? []);
      if (participants.length <= 1) continue;
      final perPerson = (amount / participants.length).ceil();
      final paidStatus = Map<String, bool>.from(
        (item['paidStatus'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v as bool),
            ) ??
            {},
      );
      for (final person in participants) {
        if (paidStatus[person] != true) {
          owed[person] = (owed[person] ?? 0) + perPerson;
        }
      }
    }
    return owed;
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final reverseIndex = str.length - i;
      buffer.write(str[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp $buffer';
  }

  @override
  Widget build(BuildContext context) {
    final totalExpense =
        _expenses.fold<int>(0, (sum, e) => sum + (e['amount'] as int));
    final totalSaving =
        _savings.fold<int>(0, (sum, s) => sum + (s['amount'] as int));
    final savingProgress = (_savingsTarget > 0)
        ? (totalSaving / _savingsTarget).clamp(0.0, 1.0)
        : 0.0;
    final unpaidSummary = _calculateUnpaidSummary();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keuangan & Split Bill'),
        actions: [
          const WallpaperActionButton(),
          IconButton(
            tooltip: 'Kelola Anggota Split Bill',
            icon: const Icon(Icons.group_outlined),
            onPressed: _manageMembersDialog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(isSaving: false),
        icon: const Icon(Icons.add),
        label: const Text('Pengeluaran'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Kartu Tabungan DANA
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Row(
                                children: [
                                  Icon(Icons.savings, color: Color(0xFF0F766E)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Tabungan Rumah (DANA)',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _showAddDialog(isSaving: true),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Nabung'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'No. DANA: $_danaNumber',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: _editDanaNumber,
                              child: const Icon(
                                Icons.edit,
                                size: 16,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: _copyDanaNumber,
                              child: const Icon(
                                Icons.copy,
                                size: 16,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _formatRupiah(totalSaving),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: savingProgress,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade200,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Target: ${_formatRupiah(_savingsTarget)} (${(savingProgress * 100).toStringAsFixed(0)}%)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: _editSavingsTarget,
                              child: const Text(
                                'Ubah Target',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Kartu Total Pengeluaran
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Pengeluaran Rumah',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatRupiah(totalExpense),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                if (unpaidSummary.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: const Color(0xFFFEF3C7),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.receipt_long,
                                color: Color(0xFFD97706),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Tagihan Split Bill Belum Lunas',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...unpaidSummary.entries.map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(e.key),
                                  Text(
                                    _formatRupiah(e.value),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Daftar Riwayat Tabungan
                if (_savings.isNotEmpty) ...[
                  const Text(
                    'Riwayat Tabungan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ..._savings.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFDCFCE7),
                          child: Icon(
                            Icons.savings_outlined,
                            color: Color(0xFF15803D),
                          ),
                        ),
                        title: Text(
                          item['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${item['payer']} • ${item['date']}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '+ ${_formatRupiah(item['amount'] as int)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF15803D),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() => _savings.removeAt(idx));
                                _saveFinanceData();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],

                // Daftar Pengeluaran
                if (_expenses.isNotEmpty) ...[
                  const Text(
                    'Daftar Pengeluaran',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ..._expenses.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final isSplit = item['isSplit'] == true;
                    final participants = List<String>.from(
                      item['participants'] as List? ?? [],
                    );
                    final perPerson = participants.isNotEmpty
                        ? ((item['amount'] as int) / participants.length).ceil()
                        : (item['amount'] as int);
                    final paidStatus = Map<String, bool>.from(
                      (item['paidStatus'] as Map?)?.map(
                            (k, v) => MapEntry(k.toString(), v as bool),
                          ) ??
                          {},
                    );
                    final unpaidCount = participants
                        .where((p) => paidStatus[p] != true)
                        .length;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: isSplit ? () => _showSplitDetailDialog(idx) : null,
                        leading: CircleAvatar(
                          backgroundColor: isSplit
                              ? const Color(0xFFE0F2FE)
                              : const Color(0xFFCCFBF1),
                          child: Icon(
                            isSplit ? Icons.call_split : Icons.receipt_long,
                            color: isSplit
                                ? const Color(0xFF0284C7)
                                : const Color(0xFF0F766E),
                          ),
                        ),
                        title: Text(
                          item['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          isSplit
                              ? '${item['date']} • ${_formatRupiah(perPerson)}/org • ${unpaidCount == 0 ? "Lunas" : "$unpaidCount belum bayar"}'
                              : '${item['date']} • Dibayar ${item['payer'] ?? 'Kamu'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatRupiah(item['amount'] as int),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() => _expenses.removeAt(idx));
                                _saveFinanceData();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}

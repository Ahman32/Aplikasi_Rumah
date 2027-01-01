import 'package:flutter/material.dart';

class HomeMonitorScreen extends StatefulWidget {
  const HomeMonitorScreen({super.key});

  @override
  State<HomeMonitorScreen> createState() => _HomeMonitorScreenState();
}

class _HomeMonitorScreenState extends State<HomeMonitorScreen> {
  final List<Map<String, dynamic>> _devices = [
    {'name': 'Lampu Teras', 'room': 'Luar', 'icon': Icons.lightbulb, 'isOn': true},
    {'name': 'AC Kamar Utama', 'room': 'Kamar', 'icon': Icons.ac_unit, 'isOn': false},
    {'name': 'Kunci Pintu Depan', 'room': 'Utama', 'icon': Icons.lock, 'isOn': true},
    {'name': 'Pompa Air', 'room': 'Belakang', 'icon': Icons.water_drop, 'isOn': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pemantau Rumah')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        itemCount: _devices.length,
        itemBuilder: (context, index) {
          final device = _devices[index];
          final isOn = device['isOn'] as bool;

          return Card(
            color: isOn ? const Color(0xFFF0FDFA) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        device['icon'] as IconData,
                        size: 30,
                        color: isOn ? const Color(0xFF0F766E) : Colors.grey,
                      ),
                      Switch(
                        value: isOn,
                        onChanged: (val) {
                          setState(() {
                            _devices[index]['isOn'] = val;
                          });
                        },
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${device['room']} • ${isOn ? "Aktif" : "Mati"}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

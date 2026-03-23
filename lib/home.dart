import 'dart:async';
import 'package:dr_mattress/pages/receiving_parts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  // 🔹 Channels
  static const EventChannel _rfidEventChannel = EventChannel(
    'hy820_rfid/event',
  );
  static const MethodChannel _controlChannel = MethodChannel(
    'hy820_rfid/control',
  );
  static const MethodChannel batteryChannel = MethodChannel(
    'millbakers.com/battery',
  );

  // 🔹 State variables
  String batteryLevel = 'Listening...';
  int _selectedIndex = 0;
  bool _isScanning = false;

  final Set<String> _uniqueTags = {};
  final List<String> _allTags = [];
  final Map<String, DateTime> _lastScanTimes = {};
  final Duration _duplicateDelay = const Duration(seconds: 3);

  StreamSubscription? _rfidSubscription;

  // ---------------------------------------------------------
  // 🔹 Lifecycle
  @override
  void initState() {
    super.initState();
    _listenBattery();

    _controlChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case "startReader":
          if (!_isScanning) await _startScan();
          break;
        case "stopReader":
          if (_isScanning) await _stopScan();
          break;
      }
    });
  }

  @override
  void dispose() {
    _stopScan();
    super.dispose();
  }

  // ---------------------------------------------------------
  // 🔹 Battery
  void _listenBattery() {
    batteryChannel.setMethodCallHandler((call) async {
      if (call.method == 'reportBatteryLevel') {
        final int level = call.arguments;
        if (mounted) {
          setState(() => batteryLevel = '$level%');
        }
      }
    });
  }

  void _clearTags() {
    setState(() {
      _allTags.clear();
      _uniqueTags.clear();
      _lastScanTimes.clear();
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Tags cleared")));
  }

  // ---------------------------------------------------------
  // 🔹 RFID Scanning
  Future<void> _startScan() async {
    try {
      await _controlChannel.invokeMethod('startReader');
      _rfidSubscription = _rfidEventChannel.receiveBroadcastStream().listen(
        (event) {
          if (mounted && event is String) {
            setState(() {
              final now = DateTime.now();

              if (!_lastScanTimes.containsKey(event) ||
                  now.difference(_lastScanTimes[event]!) > _duplicateDelay) {
                _lastScanTimes[event] = now;
                if (_uniqueTags.add(event)) {
                  _allTags.add(event);
                }
              }
            });
          }
        },
        onError: (error) {
          debugPrint('RFID error: $error');
        },
      );
      setState(() => _isScanning = true);
    } on PlatformException catch (e) {
      debugPrint('Error starting scan: $e');
    }
  }

  Future<void> _stopScan() async {
    try {
      await _controlChannel.invokeMethod('stopReader');
      await _rfidSubscription?.cancel();
      _rfidSubscription = null;
      setState(() => _isScanning = false);
    } on PlatformException catch (e) {
      debugPrint('Error stopping scan: $e');
    }
  }

  // ---------------------------------------------------------
  // 🔹 Build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'RFID Scan'
              : _selectedIndex == 1
              ? 'Tags'
              : 'Reports',
        ),
        backgroundColor: const Color(0xFF063052),
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              onPressed: () {
                if (_allTags.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("No tags to register")),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReceivingPartsPage(
                      scannedTags: List<String>.from(_allTags),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.save, color: Colors.white),
              tooltip: "Register Tags",
            ),
        ],
      ),

      // ✅ NEW BODY ADDED
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 🔹 Scan indicator
            if (_isScanning)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(strokeWidth: 2),
                    SizedBox(width: 10),
                    Text("Scanning..."),
                  ],
                ),
              ),

            // 🔹 Info row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Tags: ${_allTags.length}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text("Battery: $batteryLevel"),
              ],
            ),

            const SizedBox(height: 10),

            // 🔹 Tag list
            Expanded(
              child: _allTags.isEmpty
                  ? const Center(child: Text("No tags scanned yet"))
                  : ListView.builder(
                      itemCount: _allTags.length,
                      itemBuilder: (context, index) {
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.label),
                            title: Text(_allTags[index]),
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 10),

            // 🔹 Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isScanning ? _stopScan : _startScan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isScanning ? Colors.red : Colors.green,
                    ),
                    child: Text(_isScanning ? "Stop Scan" : "Start Scan"),
                  ),
                ),
                const SizedBox(width: 8),

                Expanded(
                  child: ElevatedButton(
                    onPressed: _clearTags,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                    ),
                    child: const Text("Clear"),
                  ),
                ),
                const SizedBox(width: 8),

                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_allTags.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("No tags to save")),
                        );
                        return;
                      }

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReceivingPartsPage(
                            scannedTags: List<String>.from(_allTags),
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF063052),
                    ),
                    child: const Text("Register"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

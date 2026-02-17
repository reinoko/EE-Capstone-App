import 'dart:async';
import 'package:flutter/material.dart';
import '../ble_controller.dart'; // new controller

class AlertsView extends StatefulWidget {
    const AlertsView({super.key});

    @override
        State<AlertsView> createState() => _AlertsViewState();
}

class _AlertsViewState extends State<AlertsView> {
    final BleController _bleController = BleController();
    StreamSubscription? _subscription;

    @override
        void initState() {
            super.initState();
            _bleController.init(); 
            // Listen for updates from the controller to rebuild UI
            _subscription = _bleController.updateStream.listen((_) {
                    if (mounted) setState(() {});
                    });
        }

    @override
        void dispose() {
            _subscription?.cancel(); // Stop listening to UI updates, but DON'T stop BLE
            super.dispose();
        }

  @override
  Widget build(BuildContext context) {
    
    bool isPushed = _bleController.characteristicValues['0000fe42-8e22-4541-9d4c-21edae82ed19'] == '0101';

    return Scaffold(
      appBar: AppBar(
        title: const Text("BLE Control Center"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _bleController.manualRescan(),
          ),
          IconButton(
            icon: const Icon(Icons.bluetooth_disabled, color: Colors.redAccent),
            onPressed: () => _showDisconnectDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: 
Row(
  mainAxisAlignment: MainAxisAlignment.spaceAround,
  children: [
    Text(
  _bleController.isButtonVisualActive ? "Button Pushed" : "Button NOT Pushed",
  style: TextStyle(
    color: _bleController.isButtonVisualActive ? Colors.green : Colors.grey,
    fontWeight: FontWeight.bold,
  ),
),
    
    // LED Toggle Button
    GestureDetector(
      onTap: () => _bleController.toggleLED(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: _bleController.ledState ? Colors.green : Colors.red,
            width: 4,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text("LED IS ${_bleController.ledState ? 'ON' : 'OFF'}"),
      ),
    ),
  ],
),
          ),
          const Divider(),
          // Section 1: Data
          Expanded(
            flex: 2,
            child: ListView(
              children: _bleController.characteristicValues.entries.map((e) => Card(
                child: ListTile(
                  title: Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(e.key),
                  trailing: const Icon(Icons.bolt, color: Colors.green),
                ),
              )).toList(),
            ),
          ),
          // Section 2: Logs
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.black,
              width: double.infinity,
              child: ListView.builder(
                itemCount: _bleController.logs.length,
                itemBuilder: (context, index) => Text(
                  _bleController.logs[index],
                  style: const TextStyle(color: Colors.lightGreenAccent, fontFamily: 'monospace'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

        void _showDisconnectDialog(BuildContext context) {
        showDialog(
                context: context,
                builder: (context) => AlertDialog(
                    title: const Text("Disconnect Bluetooth?"),
                    content: const Text("This will stop live tracking and clear the current session data."),
                    actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
                    TextButton(
                        onPressed: () {
                        _bleController.disconnectAll();
                        Navigator.pop(context);
                        }, 
child: const Text("DISCONNECT", style: TextStyle(color: Colors.red))
),
                    ],
                    ),
                );
    }
}

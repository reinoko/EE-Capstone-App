import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleController {
  static final BleController _instance = BleController._internal();
  factory BleController() => _instance;
  BleController._internal();

  Map<String, ScanResult> bleDevices = {};
  Map<String, String> characteristicValues = {};
  final List<String> logs = [];
  
  // Track subscriptions to prevent duplicate logging
  final Map<String, StreamSubscription> _notificationSubscriptions = {};
  
  bool isButtonVisualActive = false;
  BluetoothCharacteristic? _writeCharacteristic;
  bool ledState = false;

  final StreamController<bool> _updateStream = StreamController<bool>.broadcast();
  Stream<bool> get updateStream => _updateStream.stream;

  bool _isInitialized = false;

  void init() {
    if (_isInitialized) return;
    _isInitialized = true;
    _startListeningToState();
  }

  void _log(String message) {
    final timestamp = DateTime.now().toString().split(' ').last.substring(0, 8);
    logs.insert(0, "[$timestamp] $message");
    _updateStream.add(true);
  }

  void _startListeningToState() {
    FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.on) {
        _startScan();
      }
    });
  }

  void _startScan() async {
    _log("Scanning...");
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));

    FlutterBluePlus.onScanResults.listen((results) {
      for (ScanResult r in results) {
        bleDevices[r.device.remoteId.str] = r;
        if (r.device.platformName == 'EYEFAL1' && !r.device.isConnected) {
          _connectToDevice(r.device);
        }
      }
      _updateStream.add(true);
    });
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(license: License.free);
      _log("Connected to ${device.platformName}");

      if (Platform.isAndroid) {
        await device.requestMtu(512);
      }

      List<BluetoothService> services = await device.discoverServices();
      for (var service in services) {
        for (var char in service.characteristics) {
          
          if (char.properties.write || char.properties.writeWithoutResponse) {
            _writeCharacteristic = char;
          }

          if (char.properties.notify || char.properties.indicate) {
            String charUuid = char.uuid.toString().toLowerCase();

            // Cancel any old subscription to prevent duplicate logs
            await _notificationSubscriptions[charUuid]?.cancel();

            _notificationSubscriptions[charUuid] = char.onValueReceived.listen((value) {
              if (value.isEmpty) return;

              // Signed Int16, Little Endian 
              Uint8List bytes = Uint8List.fromList(value);
              ByteData byteData = ByteData.sublistView(bytes);
              List<int> signedInt16List = [];

              for (int i = 0; i + 1 < bytes.length; i += 2) {
                signedInt16List.add(byteData.getInt16(i, Endian.little));
              }

              String numbersLog = signedInt16List.join(', ');
              _log("RX: [$numbersLog]");

              if (signedInt16List.length >= 7 && signedInt16List[6] == 6769) {
                  _handleSpecialTrigger(signedInt16List);
              }

              characteristicValues[charUuid] = numbersLog;

              // the specific UUID
              if (charUuid == '0000fe42-8e22-4541-9d4c-21edae82ed19') {
                isButtonVisualActive = true;
                _updateStream.add(true);

                Timer(const Duration(milliseconds: 300), () {
                  isButtonVisualActive = false;
                  _updateStream.add(true);
                });
              } else {
                _updateStream.add(true);
              }
            });

            await char.setNotifyValue(true);
            _log("Listening to ${charUuid.substring(charUuid.length - 4)}");
          }
        }
      }
    } catch (e) {
      _log("Connection Error: $e");
    }
  }

void _handleSpecialTrigger(List<int> data) {
  // Accessing specific data from the passed array
  int valueAtSeven = data[6];
  if (data[7]==49) _log("✨ SYSTEM: $valueAtSeven detected! Data packet is ${data.length} long. TODO, build a csv out of this and then send it to webserver... ");
}
  Future<void> toggleLED() async {
    if (_writeCharacteristic == null) return;
    
    ledState = !ledState;
    List<int> bytes = ledState ? [0x01, 0x01] : [0x01, 0x00];
    
    try {
      await _writeCharacteristic!.write(bytes, withoutResponse: true);
      _log("TX -> [0x01, ${ledState ? '0x01' : '0x00'}]");
      _updateStream.add(true);
    } catch (e) {
      _log("Write Error: $e");
    }
  }

  Future<void> disconnectAll() async {
    for (var sub in _notificationSubscriptions.values) {
      await sub.cancel();
    }
    _notificationSubscriptions.clear();

    for (var device in FlutterBluePlus.connectedDevices) {
      await device.disconnect();
    }
    
    _writeCharacteristic = null;
    characteristicValues.clear();
    bleDevices.clear();
    _log("Disconnected & Listeners Cleared.");
    _updateStream.add(true);
  }

  Future<void> manualRescan() async {
    await FlutterBluePlus.stopScan();
    bleDevices.clear();
    _startScan();
  }

  void clearLogs() {
    logs.clear();
    _updateStream.add(true);
  }
}

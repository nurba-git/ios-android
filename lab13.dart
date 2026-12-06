import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const DiaryApp());

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Narxoz Photo Journal',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorSchemeSeed: const Color(0xFFAC1934),
    ),
    home: const DiaryPage(),
  );
}

class Entry {
  final String photo, caption;
  final DateTime timestamp, locationTime;
  final double latitude, longitude, altitude, accuracy;
  Entry({
    required this.photo,
    required this.caption,
    required this.timestamp,
    required this.locationTime,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
  });
  Map<String, dynamic> toJson() => {
    'photo': photo,
    'caption': caption,
    'timestamp': timestamp.toIso8601String(),
    'locationTime': locationTime.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'accuracy': accuracy,
  };
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
    photo: j['photo'] as String,
    caption: j['caption'] as String,
    timestamp: DateTime.parse(j['timestamp'] as String),
    locationTime: DateTime.parse(j['locationTime'] as String),
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    altitude: (j['altitude'] as num).toDouble(),
    accuracy: (j['accuracy'] as num).toDouble(),
  );
}

String formatTime(DateTime value) =>
    value.toLocal().toString().split('.').first;
String coordinates(double lat, double lon) =>
    '${lat.abs().toStringAsFixed(6)}° ${lat < 0 ? 'S' : 'N'}, '
    '${lon.abs().toStringAsFixed(6)}° ${lon < 0 ? 'W' : 'E'}';

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});
  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  List<Entry> _entries = [];
  Directory? _directory;
  File? _photo;
  DateTime? _photoTime;
  Position? _position;
  bool _loading = true, _picking = false, _locating = false, _saving = false;
  bool get _busy => _loading || _picking || _locating || _saving;
  File get _index => File('${_directory!.path}/diary.json');

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _message(String text, {String? action, VoidCallback? onAction}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: action == null
            ? null
            : SnackBarAction(label: action, onPressed: onAction!),
      ),
    );
  }

  Future<void> _initialize() async {
    try {
      final root = await getApplicationDocumentsDirectory();
      _directory = await Directory('${root.path}/photo_diary')
          .create(recursive: true);
      // Recover an interrupted atomic index replacement.
      final backup = File('${_index.path}.bak');
      if (!await _index.exists() && await backup.exists()) {
        await backup.copy(_index.path);
      }
      if (await _index.exists()) {
        final data = jsonDecode(await _index.readAsString()) as List;
        _entries = data
            .map((e) => Entry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (e) {
      // Do not overwrite an unreadable diary with an empty one.
      _directory = null;
      _message('Cannot read diary. Restart after checking device storage.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (Platform.isAndroid && _directory != null) {
      try {
        final recovered = await _picker.retrieveLostData();
        if (!mounted) return;
        if (recovered.files?.isNotEmpty ?? false) {
          setState(() {
            _photo = File(recovered.files!.first.path);
            _photoTime = DateTime.now();
            _position = null;
          });
          _message('Recovered photo. Fetch GPS before saving.');
        } else if (recovered.exception != null) {
          _message('The interrupted photo selection could not be recovered.');
        }
      } catch (_) {
        _message('Could not recover interrupted photo selection.');
      }
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _picking = true);
    try {
      if (source == ImageSource.camera) {
        final permission = await Permission.camera.request();
        if (!mounted) return;
        if (!permission.isGranted) {
          _message(
            'Camera permission is required to take a photo.',
            action: permission.isPermanentlyDenied ? 'Settings' : null,
            onAction: () {
              openAppSettings();
            },
          );
          return;
        }
      }
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (image == null || !mounted) return;
      setState(() {
        _photo = File(image.path);
        _photoTime = DateTime.now();
        _position = null;
      });
    } on PlatformException catch (_) {
      _message(
        'Could not open camera or gallery. Check permissions in Settings.',
        action: 'Settings',
        onAction: () {
          openAppSettings();
        },
      );
    } catch (_) {
      _message('Could not select the photo. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _fetchGps() async {
    if (_busy) return;
    setState(() {
      _locating = true;
      _position = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message(
          'Enable device GPS, then tap Fetch GPS again.',
          action: 'Enable GPS',
          onAction: () {
            Geolocator.openLocationSettings();
          },
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _message(
          'Location permission is blocked. Enable it in app settings.',
          action: 'Settings',
          onAction: () {
            Geolocator.openAppSettings();
          },
        );
        return;
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        _message('Location permission denied. You can try again.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      if (mounted) setState(() => _position = position);
    } on TimeoutException {
      _message('GPS timed out. Try again outdoors.');
    } catch (_) {
      _message('Unable to get GPS. Check location services and try again.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_directory == null) {
      _message('Storage unavailable. Restart the app.');
      return;
    }
    if (_photo == null || _position == null || _caption.text.trim().isEmpty) {
      _message('Select a photo, fetch GPS and enter a caption first.');
      return;
    }
    setState(() => _saving = true);
    File? permanent;
    bool committed = false;
    try {
      final position = _position!;
      final name = _photo!.path.split(RegExp(r'[/\\]')).last;
      permanent = await _photo!.copy(
        '${_directory!.path}/${DateTime.now().microsecondsSinceEpoch}_$name',
      );
      final entry = Entry(
        photo: permanent.path,
        caption: _caption.text.trim(),
        timestamp: _photoTime!,
        locationTime: position.timestamp,
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        accuracy: position.accuracy,
      );
      final next = [entry, ..._entries];
      final temporary = File('${_index.path}.tmp');
      final backup = File('${_index.path}.bak');
      await temporary.writeAsString(
        jsonEncode(next.map((e) => e.toJson()).toList()),
        flush: true,
      );
      if (await _index.exists()) await _index.copy(backup.path);
      if (await _index.exists()) await _index.delete();
      try {
        await temporary.rename(_index.path);
      } catch (_) {
        if (await backup.exists()) await backup.copy(_index.path);
        rethrow;
      }
      committed = true;
      if (!mounted) return;
      setState(() {
        _entries = next;
        _photo = null;
        _photoTime = null;
        _position = null;
        _caption.clear();
      });
      _message('Entry saved offline.');
    } catch (_) {
      if (!committed && permanent != null) {
        try {
          if (await permanent.exists()) await permanent.delete();
        } catch (_) {}
      }
      _message(
        'Save failed. Your draft is still available. Check storage and retry.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _image(String path, {double? width, double? height}) => Image.file(
    File(path),
    width: width,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, error, stack) => SizedBox(
      width: width,
      height: height,
      child: const Center(child: Icon(Icons.broken_image_outlined, size: 40)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = _position;
    return Scaffold(
      appBar: AppBar(title: const Text('Narxoz Photo Journal')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Capture a moment. Remember the place.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 230,
                    child: _photo == null
                        ? ColoredBox(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: const Center(
                              child: Icon(Icons.add_a_photo_outlined, size: 64),
                            ),
                          )
                        : _image(
                            _photo!.path,
                            width: double.infinity,
                            height: 230,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _pick(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Take Photo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pick Gallery'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Latitude: ${p?.latitude.toStringAsFixed(6) ?? '—'}',
                        ),
                        Text(
                          'Longitude: ${p?.longitude.toStringAsFixed(6) ?? '—'}',
                        ),
                        Text(
                          'Altitude: ${p == null ? '—' : '${p.altitude.toStringAsFixed(1)} m'}',
                        ),
                        Text(
                          'Accuracy: ${p == null ? '—' : '± ${p.accuracy.toStringAsFixed(1)} m'}',
                        ),
                        Text(
                          'Photo / selection time: ${_photoTime == null ? '—' : formatTime(_photoTime!)}',
                        ),
                        if (p != null)
                          Text('GPS time: ${formatTime(p.timestamp)}'),
                        const SizedBox(height: 8),
                        const Text(
                          'GPS describes your current position, including for gallery photos.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _fetchGps,
                  icon: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(
                    _locating ? 'Finding GPS…' : 'Fetch Current GPS Location',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _caption,
                  enabled: !_busy,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Caption',
                    hintText: 'Campus quad at Narxoz',
                    border: OutlineInputBorder(),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _busy || _directory == null ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving…' : 'Save Entry to Diary'),
                ),
                if (_picking)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: LinearProgressIndicator(),
                  ),
                const SizedBox(height: 24),
                Text(
                  'Diary Entries (${_entries.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (_entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('Your saved moments will appear here.'),
                  ),
                ..._entries.map(
                  (entry) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: _image(entry.photo, width: 76, height: 86),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.caption,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  coordinates(entry.latitude, entry.longitude),
                                ),
                                Text(
                                  '± ${entry.accuracy.toStringAsFixed(1)} m · Alt ${entry.altitude.toStringAsFixed(1)} m',
                                ),
                                Text(formatTime(entry.timestamp)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

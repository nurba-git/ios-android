import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const themeKey = 'app_theme_dark_mode';
const nameKey = 'user_display_name';
const notesKey = 'offline_notes_json';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final darkMode = preferences.getBool(themeKey) ?? false;
  final displayName = preferences.getString(nameKey) ?? 'Guest User';
  final storedNotes = preferences.getString(notesKey) ?? '[]';
  var notes = <NoteItem>[];
  String? loadError;
  try {
    notes = (jsonDecode(storedNotes) as List<dynamic>)
        .map((entry) => NoteItem.fromJson(entry as Map<String, dynamic>))
        .toList();
  } on Object catch (error) {
    if (error is! FormatException && error is! TypeError) rethrow;
    loadError = 'Saved notes could not be read. The original data was kept.';
  }
  runApp(NotesVault(preferences, darkMode, displayName, notes, loadError));
}

class NotesVault extends StatefulWidget {
  const NotesVault(
    this.preferences,
    this.darkMode,
    this.displayName,
    this.notes,
    this.loadError, {
    super.key,
  });

  final SharedPreferences preferences;
  final bool darkMode;
  final String displayName;
  final List<NoteItem> notes;
  final String? loadError;

  @override
  State<NotesVault> createState() => _NotesVaultState();
}

class _NotesVaultState extends State<NotesVault> {
  late bool _darkMode = widget.darkMode;
  late String _displayName = widget.displayName;
  late List<NoteItem> _notes = widget.notes;
  late final _nameInput = TextEditingController(text: widget.displayName);
  final _noteInput = TextEditingController();
  final _messages = GlobalKey<ScaffoldMessengerState>();
  bool _saving = false;

  @override
  void dispose() {
    _nameInput.dispose();
    _noteInput.dispose();
    super.dispose();
  }

  Future<void> _save(Future<bool> Function() write, VoidCallback apply) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (!await write()) throw StateError('Preference write failed');
      if (mounted) setState(apply);
    } on Exception {
      _showSaveError();
    } on StateError {
      _showSaveError();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSaveError() {
    _messages.currentState?.showSnackBar(
      const SnackBar(content: Text('Could not save. Please try again.')),
    );
  }

  void _saveName() {
    final name = _nameInput.text.trim();
    if (name.isEmpty) {
      _messages.currentState?.showSnackBar(
        const SnackBar(content: Text('Enter a display name first.')),
      );
      return;
    }
    _save(() => widget.preferences.setString(nameKey, name), () {
      _displayName = name;
      if (_nameInput.text.trim() == name) _nameInput.text = name;
    });
  }

  void _saveNotes(List<NoteItem> next, {String? submittedTitle}) {
    if (widget.loadError != null) return;
    _save(
      () => widget.preferences.setString(
        notesKey,
        jsonEncode(next.map((note) => note.toJson()).toList()),
      ),
      () {
        _notes = next;
        if (submittedTitle != null && _noteInput.text == submittedTitle) {
          _noteInput.clear();
        }
      },
    );
  }

  void _addNote(BuildContext context) {
    final input = _noteInput.text;
    final title = input.trim();
    if (title.isEmpty) return;
    final now = DateTime.now();
    var id = now.microsecondsSinceEpoch;
    while (_notes.any((note) => note.id == id.toString())) {
      id++;
    }
    final note = NoteItem(
      id: id.toString(),
      title: title,
      dateText: MaterialLocalizations.of(context).formatMediumDate(now),
    );
    _saveNotes([note, ..._notes], submittedTitle: input);
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF426A5A);
    return MaterialApp(
      title: 'Notes Vault',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messages,
      theme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.light),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('Notes Vault')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Builder(builder: _buildContent),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final notesEnabled = !_saving && widget.loadError == null;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          sliver: SliverList.list(
            children: [
              Text(
                'Hello, $_displayName',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Dark mode'),
                      value: _darkMode,
                      onChanged: _saving
                          ? null
                          : (value) => _save(
                              () => widget.preferences.setBool(themeKey, value),
                              () => _darkMode = value,
                            ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: _inputWithButton(
                        controller: _nameInput,
                        label: 'Display name',
                        action: 'Save',
                        onSubmit: _saving ? null : _saveName,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text('Notes', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              _inputWithButton(
                controller: _noteInput,
                label: 'Note title',
                action: 'Add note',
                onSubmit: notesEnabled ? () => _addNote(context) : null,
                enabled: widget.loadError == null,
              ),
              const SizedBox(height: 12),
              if (_notes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(widget.loadError ?? 'No notes yet.'),
                ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          sliver: SliverList.builder(
            itemCount: _notes.length,
            itemBuilder: (context, index) {
              final note = _notes[index];
              return Card(
                key: ValueKey(note.id),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Checkbox(
                    semanticLabel: 'Complete ${note.title}',
                    value: note.isCompleted,
                    onChanged: notesEnabled
                        ? (value) {
                            _saveNotes([
                              for (final item in _notes)
                                item.id == note.id
                                    ? item.withCompletion(value!)
                                    : item,
                            ]);
                          }
                        : null,
                  ),
                  title: Text(
                    note.title,
                    style: note.isCompleted
                        ? const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          )
                        : null,
                  ),
                  subtitle: Text(note.dateText),
                  trailing: IconButton(
                    tooltip: 'Delete ${note.title}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: notesEnabled
                        ? () => _saveNotes([
                            for (final item in _notes)
                              if (item.id != note.id) item,
                          ])
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _inputWithButton({
    required TextEditingController controller,
    required String label,
    required String action,
    required VoidCallback? onSubmit,
    bool enabled = true,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final field = TextField(
          controller: controller,
          enabled: enabled,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        );
        final button = FilledButton(onPressed: onSubmit, child: Text(action));
        if (constraints.maxWidth < 360 ||
            MediaQuery.textScalerOf(context).scale(14) > 20) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [field, const SizedBox(height: 8), button],
          );
        }
        return Row(
          children: [
            Expanded(child: field),
            const SizedBox(width: 12),
            button,
          ],
        );
      },
    );
  }
}

class NoteItem {
  const NoteItem({
    required this.id,
    required this.title,
    required this.dateText,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String dateText;
  final bool isCompleted;

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    return NoteItem(
      id: json['id'] as String,
      title: json['title'] as String,
      dateText: json['dateText'] as String,
      isCompleted: json['isCompleted'] as bool,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateText': dateText,
    'isCompleted': isCompleted,
  };

  NoteItem withCompletion(bool value) =>
      NoteItem(id: id, title: title, dateText: dateText, isCompleted: value);
}

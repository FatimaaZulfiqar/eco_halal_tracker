import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/admin_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.service, required this.uid});

  final AdminService service;
  final String uid;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final _access = widget.service.watchAccess(widget.uid);
  Future<AdminStatistics>? _statistics;
  int _section = 0;
  bool _saving = false;

  AdminService get _service => widget.service;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin dashboard')),
      body: StreamBuilder<bool>(
        stream: _access,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data != true || snapshot.hasError) {
            return const Center(child: Text('Admin access is unavailable.'));
          }
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final (index, label)
                        in ['Overview', 'Users', 'Settings'].indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: _section == index,
                          onSelected: _saving
                              ? null
                              : (_) {
                                  setState(() => _section = index);
                                },
                        ),
                      ),
                  ],
                ),
              ),
              if (_saving) const LinearProgressIndicator(),
              Expanded(
                child: switch (_section) {
                  1 => _UserDirectory(
                      collection: _service.profiles,
                      onEdit: _saving ? null : _editUser,
                      onDelete: _saving ? null : _deleteUser,
                      canDelete: (doc) => doc.id != widget.uid,
                    ),
                  2 => _settings(),
                  _ => _overview(),
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _overview() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => setState(() {
              _statistics = _service.loadStatistics();
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh statistics'),
          ),
        ),
        FutureBuilder<AdminStatistics>(
          future: _statistics ??= _service.loadStatistics(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return const Text('Could not load statistics. Please refresh.');
            }
            final stats = snapshot.requireData;
            final carbon = stats.averageFootprint;
            final rate = stats.halalRate;
            return Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Total active profiles'),
                    trailing: Text('${stats.users}'),
                  ),
                  ListTile(
                    title: const Text('Consumption entries'),
                    trailing: Text('${stats.records}'),
                  ),
                  ListTile(
                    title: const Text('Average estimated footprint'),
                    subtitle: const Text('Per measured consumption entry'),
                    trailing: Text(
                      carbon == null
                          ? 'No data'
                          : '${carbon.toStringAsFixed(2)} kg CO₂e',
                    ),
                  ),
                  ListTile(
                    title: const Text('Halal compliance'),
                    subtitle: const Text('Halal share of assessed entries'),
                    trailing: Text(
                      rate == null
                          ? 'No data'
                          : '${(rate * 100).toStringAsFixed(1)}%',
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _settings() {
    return StreamBuilder<AppDocument>(
      stream: _service.settings.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load settings.'));
        }
        final settings = snapshot.data;
        if (settings == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Dashboard announcement'),
                    subtitle: Text(
                        settings.getText('announcement', 'No announcement')),
                  ),
                  ListTile(
                    title: const Text('Suggestion templates'),
                    subtitle:
                        Text(settings.getText('suggestions', 'No suggestions')),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: _saving ? null : () => _editSettings(settings),
              child: const Text('Edit settings'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editSettings(AppDocument settings) async {
    final fields = await _edit('App settings', [
      _Field('Dashboard announcement', settings.getText('announcement'), 300,
          optional: true),
      _Field(
          'Suggestions (one per line)', settings.getText('suggestions'), 1500,
          optional: true, lines: 5),
    ]);
    if (fields == null) return;
    await _write(() => settings.reference.set({
          'announcement': fields[0],
          'suggestions': fields[1],
        }));
  }

  Future<void> _editUser(AppDocument doc) async {
    final result = await _edit('Edit user profile', [
      _Field('Display name', doc.getText('name'), 100),
    ]);
    if (result != null) {
      await _write(() => _service.renameProfile(doc, result.single));
    }
  }

  Future<void> _deleteUser(AppDocument doc) async {
    if (await _confirm(
      'Remove user profile?',
      'This removes profile details and blocks access to the app. '
          'The Firebase sign-in account and historical records are retained.',
    )) {
      await _write(() => _service.removeProfile(doc));
    }
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Confirm')),
            ],
          ),
        ) ??
        false;
  }

  Future<List<String>?> _edit(String title, List<_Field> fields) =>
      showDialog<List<String>>(
        context: context,
        builder: (_) => _EditDialog(title: title, fields: fields),
      );
  Future<void> _write(Future<void> Function() action) async {
    if (!mounted || _saving) return;
    setState(() => _saving = true);
    var message = 'Changes saved.';
    try {
      await action();
      _statistics = null;
    } on FirebaseException catch (error) {
      message = error.code == 'permission-denied'
          ? 'Your account does not have permission for this change.'
          : 'Could not save changes. Please try again.';
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }
}

extension DocumentText on AppDocument {
  String getText(String key, [String fallback = '']) {
    final value = data()?[key];
    return value is String && value.trim().isNotEmpty ? value : fallback;
  }
}

class _UserDirectory extends StatefulWidget {
  const _UserDirectory({
    required this.collection,
    this.onEdit,
    this.onDelete,
    this.canDelete,
  });

  final CollectionReference<Map<String, dynamic>> collection;
  final ValueChanged<AppDocument>? onEdit;
  final ValueChanged<AppDocument>? onDelete;
  final bool Function(AppDocument)? canDelete;

  @override
  State<_UserDirectory> createState() => _UserDirectoryState();
}

class _UserDirectoryState extends State<_UserDirectory> {
  late final _documents = widget.collection.snapshots();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
                labelText: 'Search', prefixIcon: Icon(Icons.search)),
            onChanged: (text) =>
                setState(() => _query = text.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _documents,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Could not load entries.'));
              }
              final data = snapshot.data;
              if (data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final matches = data.docs
                  .where((doc) =>
                      doc.data()['removed'] != true &&
                      (_query.isEmpty ||
                          const ['name', 'email'].any(
                            (key) =>
                                doc.getText(key).toLowerCase().contains(_query),
                          )))
                  .toList()
                ..sort((a, b) => a
                    .getText('name')
                    .toLowerCase()
                    .compareTo(b.getText('name').toLowerCase()));
              if (matches.isEmpty) {
                return const Center(child: Text('No matching entries.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final doc = matches[index];
                  return Card(
                    child: ListTile(
                      title: Text(doc.getText('name', 'Unnamed user')),
                      subtitle: Text(doc.getText('email', doc.id)),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: widget.onEdit == null
                                ? null
                                : () => widget.onEdit!(doc),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          if (widget.canDelete?.call(doc) != false)
                            IconButton(
                              tooltip: 'Remove',
                              onPressed: widget.onDelete == null
                                  ? null
                                  : () => widget.onDelete!(doc),
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Field {
  const _Field(this.label, this.initial, this.maxLength,
      {this.optional = false, this.lines = 1});

  final String label;
  final String initial;
  final int maxLength;
  final bool optional;
  final int lines;
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.title, required this.fields});

  final String title;
  final List<_Field> fields;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, field) in widget.fields.indexed)
              TextFormField(
                controller: _controllers[index],
                maxLength: field.maxLength,
                maxLines: field.lines,
                decoration: InputDecoration(labelText: field.label),
                validator: (value) =>
                    !field.optional && (value == null || value.trim().isEmpty)
                        ? 'Enter ${field.label.toLowerCase()}.'
                        : null,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(
                context,
                _controllers
                    .map((controller) => controller.text.trim())
                    .toList());
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

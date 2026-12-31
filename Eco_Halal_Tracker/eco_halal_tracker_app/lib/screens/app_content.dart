import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import 'admin_screen.dart';

class AccountTools extends StatefulWidget {
  const AccountTools({super.key, required this.uid});

  final String uid;

  @override
  State<AccountTools> createState() => _AccountToolsState();
}

class _AccountToolsState extends State<AccountTools> {
  final _service = AdminService();
  late Stream<bool> _access = _service.watchAccess(widget.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _access,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: const Text('Could not verify admin access'),
              trailing: TextButton(
                onPressed: () => setState(() {
                  _access = _service.watchAccess(widget.uid);
                }),
                child: const Text('Retry'),
              ),
            ),
          );
        }
        if (snapshot.data != true) return const SizedBox.shrink();
        return Card(
          child: ListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: const Text('Admin dashboard'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => AdminScreen(service: _service, uid: widget.uid),
              ),
            ),
          ),
        );
      },
    );
  }
}

class DashboardMessages extends StatefulWidget {
  const DashboardMessages({super.key});

  @override
  State<DashboardMessages> createState() => _DashboardMessagesState();
}

class _DashboardMessagesState extends State<DashboardMessages> {
  late final _settings = AdminService().settings.snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppDocument>(
      stream: _settings,
      builder: (context, snapshot) {
        final doc = snapshot.data;
        if (doc == null || snapshot.hasError) return const SizedBox.shrink();
        final announcement = doc.getText('announcement');
        final suggestions = doc
            .getText('suggestions')
            .split('\n')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList();
        if (announcement.isEmpty && suggestions.isEmpty) {
          return const SizedBox.shrink();
        }
        final day = DateTime.now().millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay;
        return Column(
          children: [
            if (announcement.isNotEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: Text(announcement),
                ),
              ),
            if (suggestions.isNotEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.lightbulb_outline),
                  title: const Text('Daily suggestion'),
                  subtitle: Text(suggestions[day % suggestions.length]),
                ),
              ),
          ],
        );
      },
    );
  }
}

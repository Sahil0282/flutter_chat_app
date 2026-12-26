import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';

/// Find someone by username. Pops with their uid.
class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _ticket = 0;
  List<AppUser>? _results;
  bool _searching = false;
  bool _failed = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().replaceAll('@', '').isEmpty) {
      setState(() {
        _results = null;
        _searching = false;
        _failed = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_search(value)),
    );
  }

  Future<void> _search(String value) async {
    final ticket = ++_ticket;
    final me = context.read<AppUser>().uid;
    try {
      final results = await context.read<ProfileRepository>().searchByUsername(
        value,
        excludeUid: me,
      );
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _results = results;
        _searching = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _searching = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AppUser>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('New chat'),
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _query,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: 'Search by username',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(child: _body(context, me, theme)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppUser me, ThemeData theme) {
    if (_failed) {
      return const EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Search didn’t work',
        body: 'Check your connection and try again.',
      );
    }
    final results = _results;
    if (results == null) {
      return EmptyState(
        title: 'Who do you want to talk to?',
        body:
            'Type the start of their username. Your own is ${me.handle}; '
            'share it so friends can find you.',
        action: OutlinedButton.icon(
          onPressed: () {
            unawaited(Clipboard.setData(ClipboardData(text: me.handle)));
            showMessage(context, 'Copied ${me.handle}');
          },
          icon: const Icon(Icons.content_copy_rounded, size: 18),
          label: Text('Copy ${me.handle}'),
        ),
      );
    }
    if (results.isEmpty) {
      return EmptyState(
        title: 'No one by that name',
        body:
            'Nobody’s username starts with “${_query.text.trim()}”. '
            'Check the spelling with your friend.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final u = results[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          leading: Avatar(user: u, size: 44, showOnline: true),
          title: Text(u.name, style: theme.textTheme.titleMedium),
          subtitle: Text(u.handle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).pop(u.uid),
        );
      },
    );
  }
}

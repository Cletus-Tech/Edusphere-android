import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _navy = Color(0xFF17233D);
const _muted = Color(0xFF7B8292);

class LinkoraShell extends StatefulWidget {
  const LinkoraShell({super.key});

  @override
  State<LinkoraShell> createState() => _LinkoraShellState();
}

class _LinkoraShellState extends State<LinkoraShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    _Destination(label: 'Chats', icon: Icons.chat_bubble_outline),
    _Destination(label: 'Updates', icon: Icons.circle_outlined),
    _Destination(label: 'Communities', icon: Icons.groups_outlined),
    _Destination(label: 'Calls', icon: Icons.call_outlined),
    _Destination(label: 'Profile', icon: Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final page = switch (_selectedIndex) {
      0 => const _ChatsPage(),
      1 => const _UpdatesPage(),
      2 => const _CommunitiesPage(),
      3 => const _CallsPage(),
      _ => const _ProfilePage(),
    };

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (value) =>
                    setState(() => _selectedIndex = value),
                labelType: NavigationRailLabelType.all,
                destinations: _destinations
                    .map((item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          label: Text(item.label),
                        ))
                    .toList(),
              ),
            Expanded(child: page),
          ],
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (value) =>
                  setState(() => _selectedIndex = value),
              destinations: _destinations
                  .map((item) => NavigationDestination(
                        icon: Icon(item.icon),
                        label: item.label,
                      ))
                  .toList(),
            ),
    );
  }
}

class _Destination {
  const _Destination({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

class _ChatsPage extends StatefulWidget {
  const _ChatsPage();

  @override
  State<_ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<_ChatsPage> {
  final _client = Supabase.instance.client;
  final _filterController = TextEditingController();
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    try {
      final result = await _client.rpc('list_direct_conversations');
      if (!mounted) return;
      setState(() {
        _conversations = (result as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load conversations. Pull down to try again.';
      });
    }
  }

  Future<void> _startConversation() async {
    final user = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _FindUserDialog(),
    );
    if (user == null || !mounted) return;
    try {
      final conversationId = await _client.rpc(
        'create_direct_conversation',
        params: {'target_user_id': user['id']},
      );
      if (!mounted) return;
      await _loadConversations();
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _ChatScreen(
          conversationId: conversationId.toString(),
          title: (user['full_name'] ?? user['username']).toString(),
          username: user['username'].toString(),
        ),
      ));
      _loadConversations();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start chat: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _filterController.text.trim().toLowerCase();
    final filtered = _conversations.where((item) {
      final name = (item['full_name'] ?? '').toString().toLowerCase();
      final username = (item['username'] ?? '').toString().toLowerCase();
      return name.contains(query) || username.contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.forum_rounded,
                    color: Colors.white, size: 21),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text('Linkora', style: TextStyle(
                  color: _navy, fontSize: 25, fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                )),
              ),
              IconButton(
                tooltip: 'Find a Linkora user',
                onPressed: _startConversation,
                icon: const Icon(Icons.edit_square),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
          child: TextField(
            controller: _filterController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search conversations',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Text('MESSAGES', style: TextStyle(
            color: Color(0xFF8A91A0), fontSize: 10,
            fontWeight: FontWeight.w800, letterSpacing: 1.5,
          )),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadConversations,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ListView(children: [
                        const SizedBox(height: 100),
                        Center(child: Text(_error!, style: const TextStyle(color: _muted))),
                      ])
                    : filtered.isEmpty
                        ? ListView(children: [
                            const SizedBox(height: 90),
                            Icon(query.isEmpty ? Icons.forum_outlined : Icons.search_off,
                                size: 54, color: const Color(0xFF9AA2B2)),
                            const SizedBox(height: 16),
                            Center(child: Text(
                              query.isEmpty ? 'Your conversations start here' : 'No matching conversations',
                              style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.w700),
                            )),
                            const SizedBox(height: 8),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 36),
                              child: Text(
                                'Find someone on Linkora to start a private conversation.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _muted, height: 1.45),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Center(child: OutlinedButton.icon(
                              onPressed: _startConversation,
                              icon: const Icon(Icons.person_search_outlined),
                              label: const Text('Find people'),
                            )),
                          ])
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final name = (item['full_name'] ?? item['username']).toString();
                              final last = (item['last_message'] ?? 'Start a conversation').toString();
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
                                leading: CircleAvatar(
                                  radius: 24,
                                  backgroundColor: const Color(0xFFE8ECF4),
                                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                                    style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, color: _navy)),
                                subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis),
                                onTap: () async {
                                  await Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => _ChatScreen(
                                      conversationId: item['conversation_id'].toString(),
                                      title: name,
                                      username: item['username'].toString(),
                                    ),
                                  ));
                                  _loadConversations();
                                },
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}

class _FindUserDialog extends StatefulWidget {
  const _FindUserDialog();

  @override
  State<_FindUserDialog> createState() => _FindUserDialogState();
}

class _FindUserDialogState extends State<_FindUserDialog> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _users = [];
  bool _loading = false;
  String? _error;

  Future<void> _search(String value) async {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() { _users = []; _loading = false; _error = null; });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      setState(() { _loading = true; _error = null; });
      try {
        final result = await Supabase.instance.client.rpc(
          'search_linkora_users',
          params: {'search_term': value.trim()},
        );
        if (!mounted) return;
        setState(() {
          _users = (result as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          _loading = false;
        });
      } catch (error) {
        if (!mounted) return;
        setState(() { _loading = false; _error = 'Search is temporarily unavailable.'; });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New conversation'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              onChanged: _search,
              decoration: const InputDecoration(
                hintText: 'Search name or username',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
            if (!_loading && _controller.text.trim().length >= 2 && _users.isEmpty && _error == null)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('No Linkora users found.'),
              ),
            if (_users.isNotEmpty)
              SizedBox(
                height: 240,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                      title: Text(user['full_name'].toString()),
                      subtitle: Text('@${user['username']}'),
                      onTap: () => Navigator.pop(context, user),
                    );
                  },
                ),
              ),
            if (_controller.text.trim().length < 2)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Enter at least two characters to search.'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}

class _ChatScreen extends StatefulWidget {
  const _ChatScreen({
    required this.conversationId,
    required this.title,
    required this.username,
  });

  final String conversationId;
  final String title;
  final String username;

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final _client = Supabase.instance.client;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _channel = _client.channel('linkora-chat-${widget.conversationId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: widget.conversationId,
        ),
        callback: (_) => _loadMessages(),
      )
      .subscribe();
  }

  @override
  void dispose() {
    _client.removeChannel(_channel!);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final result = await _client.from('messages')
        .select('id, sender_id, body, created_at')
        .eq('conversation_id', widget.conversationId)
        .isFilter('deleted_at', null)
        .order('created_at');
      if (!mounted) return;
      setState(() {
        _messages = (result as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
        _loading = false;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Unable to load messages.'; });
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    final userId = _client.auth.currentUser?.id;
    if (body.isEmpty || userId == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': userId,
        'body': body,
      });
      _messageController.clear();
      await _loadMessages();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message could not be sent: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = _client.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text('@${widget.username}', style: const TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                ? Center(child: Text(_error!))
                : _messages.isEmpty
                  ? const Center(child: Text('Say hello and start the conversation.', style: TextStyle(color: _muted)))
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final mine = message['sender_id'] == myId;
                        final time = DateTime.tryParse(message['created_at'].toString())?.toLocal();
                        final timeText = time == null ? '' :
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.fromLTRB(13, 9, 11, 7),
                            decoration: BoxDecoration(
                              color: mine ? const Color(0xFFE5ECF8) : Colors.white,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(message['body'].toString(), style: const TextStyle(color: _navy, height: 1.35)),
                                ),
                                const SizedBox(height: 3),
                                Text(timeText, style: const TextStyle(fontSize: 10, color: _muted)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: 'Message',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendMessage,
                    icon: _sending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Kept as a reusable screen scaffold for the remaining wireframe destinations.
// ignore: unused_element
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: const Color(0xFF9AA2B2)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w800, color: _navy)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

class _UpdatesPage extends StatelessWidget {
  const _UpdatesPage();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text('Updates', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.add)),
            title: const Text('My status'),
            subtitle: const Text('Tap to add a status update'),
            trailing: Wrap(spacing: 2, children: [
              IconButton(tooltip: 'Create text status', onPressed: () => _showNotReady(context, 'Text status'), icon: const Icon(Icons.edit_outlined)),
              IconButton(tooltip: 'Create photo or video status', onPressed: () => _showNotReady(context, 'Photo and video status'), icon: const Icon(Icons.camera_alt_outlined)),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        const Text('RECENT UPDATES', style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        const SizedBox(height: 10),
        const _EmptySectionState(icon: Icons.circle_outlined, title: 'No updates yet', message: 'Status updates from your contacts will appear here.'),
      ],
    ),
  );
}

class _CommunitiesPage extends StatelessWidget {
  const _CommunitiesPage();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Communities', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => _showNotReady(context, 'Create community'),
          icon: const Icon(Icons.add),
          label: const Text('Create community'),
        ),
        const SizedBox(height: 22),
        const _EmptySectionState(icon: Icons.groups_outlined, title: 'Your communities will appear here', message: 'Create a community to bring related groups and people together.'),
      ],
    ),
  );
}

class _CallsPage extends StatelessWidget {
  const _CallsPage();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Calls', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.call_outlined)),
          title: const Text('Start a voice call'),
          subtitle: const Text('Call a Linkora contact'),
          onTap: () => _showNotReady(context, 'Voice calling'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.videocam_outlined)),
          title: const Text('Start a video call'),
          subtitle: const Text('See and speak with a contact'),
          onTap: () => _showNotReady(context, 'Video calling'),
        ),
        const Divider(),
        const _EmptySectionState(icon: Icons.call_outlined, title: 'No calls yet', message: 'Your incoming, outgoing and missed calls will appear here.'),
      ],
    ),
  );
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? 'Signed-in account';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Profile', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          Card(child: ListTile(
            leading: const CircleAvatar(radius: 26, child: Icon(Icons.person_outline)),
            title: Text(user?.userMetadata?['full_name']?.toString() ?? email),
            subtitle: Text(email),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showNotReady(context, 'Edit profile'),
          )),
          const SizedBox(height: 14),
          _ProfileSettingTile(icon: Icons.manage_accounts_outlined, title: 'Account settings', onTap: () => _showNotReady(context, 'Account settings')),
          _ProfileSettingTile(icon: Icons.lock_outline, title: 'Privacy and security', onTap: () => _showNotReady(context, 'Privacy and security')),
          _ProfileSettingTile(icon: Icons.notifications_none, title: 'Notifications', onTap: () => _showNotReady(context, 'Notification settings')),
          _ProfileSettingTile(icon: Icons.chat_bubble_outline, title: 'Chat settings', onTap: () => _showNotReady(context, 'Chat settings')),
          _ProfileSettingTile(icon: Icons.palette_outlined, title: 'Appearance', onTap: () => _showNotReady(context, 'Appearance settings')),
          _ProfileSettingTile(icon: Icons.storage_outlined, title: 'Storage and data', onTap: () => _showNotReady(context, 'Storage and data')),
          _ProfileSettingTile(icon: Icons.devices_outlined, title: 'Linked devices', onTap: () => _showNotReady(context, 'Linked devices')),
          _ProfileSettingTile(icon: Icons.help_outline, title: 'Help and support', onTap: () => _showNotReady(context, 'Help and support')),
          _ProfileSettingTile(icon: Icons.info_outline, title: 'About Linkora', onTap: () => _showNotReady(context, 'About Linkora')),
          const Divider(height: 28),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text('Sign out'),
            onTap: () async {
              final confirm = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
                title: const Text('Sign out?'),
                content: const Text('You can sign in again to access your Linkora account.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sign out')),
                ],
              ));
              if (confirm != true) return;
              try {
                await Supabase.instance.client.auth.signOut();
              } on AuthException catch (error) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileSettingTile extends StatelessWidget {
  const _ProfileSettingTile({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: _muted),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right, size: 19),
    onTap: onTap,
  );
}

class _EmptySectionState extends StatelessWidget {
  const _EmptySectionState({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 18),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 48, color: const Color(0xFF9AA2B2)),
      const SizedBox(height: 14),
      Text(title, textAlign: TextAlign.center, style: const TextStyle(color: _navy, fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted, height: 1.5)),
    ]),
  );
}

void _showNotReady(BuildContext context, String feature) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$feature is planned but is not connected yet.')),
  );
}

// Kept as a reusable settings screen scaffold while the settings flow is built.
// ignore: unused_element
class _SettingsPage extends StatelessWidget {
  const _SettingsPage();

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? 'Signed-in account';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Settings', style: TextStyle(
            color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Your Linkora account', style: TextStyle(color: _muted)),
          const SizedBox(height: 24),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(email),
            subtitle: const Text('Signed in'),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.logout_rounded),
            title: const Text('Sign out'),
            subtitle: const Text('End this session on this device'),
            onTap: () async {
              try {
                await Supabase.instance.client.auth.signOut();
              } on AuthException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error.message)),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

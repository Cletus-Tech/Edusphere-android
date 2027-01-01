import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';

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
  RealtimeChannel? _conversationChannel;
  Timer? _refreshDebounce;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _conversationChannel = _client
        .channel('linkora-conversation-list-${_client.auth.currentUser?.id ?? 'guest'}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) {
            _refreshDebounce?.cancel();
            _refreshDebounce = Timer(
              const Duration(milliseconds: 350),
              () {
                if (mounted) _loadConversations();
              },
            );
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    if (_conversationChannel != null) {
      _client.removeChannel(_conversationChannel!);
    }
    _filterController.dispose();
    super.dispose();
  }

  String _conversationTime(dynamic value) {
    if (value == null) return '';
    final timestamp = DateTime.tryParse(value.toString())?.toLocal();
    if (timestamp == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(timestamp.year, timestamp.month, timestamp.day);
    if (day == today) {
      final hour = timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12;
      final minute = timestamp.minute.toString().padLeft(2, '0');
      return '$hour:$minute ${timestamp.hour < 12 ? 'AM' : 'PM'}';
    }
    if (today.difference(day).inDays == 1) return 'Yesterday';
    if (today.difference(day).inDays < 7) {
      return const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][timestamp.weekday - 1];
    }
    return '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.year}';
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
                              final unread = (item['unread_count'] as num?)?.toInt() ?? 0;
                              final time = _conversationTime(item['last_message_at']);
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
                                leading: CircleAvatar(
                                  radius: 24,
                                  backgroundColor: const Color(0xFFE8ECF4),
                                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                                    style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                                ),
                                title: Text(name, style: TextStyle(
                                  fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w700,
                                  color: _navy,
                                )),
                                subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: unread > 0 ? _navy : _muted,
                                    fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400,
                                  )),
                                trailing: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (time.isNotEmpty)
                                      Text(time, style: TextStyle(
                                        color: unread > 0 ? const Color(0xFF17233D) : _muted,
                                        fontSize: 11,
                                        fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400,
                                      )),
                                    if (unread > 0) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF17233D),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          unread > 99 ? '99+' : unread.toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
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
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  bool _searching = false;
  List<Map<String, dynamic>> _messages = [];
  Map<String, List<Map<String, dynamic>>> _reactions = {};
  bool _loading = true;
  bool _sending = false;
  bool _uploadingAttachment = false;
  Map<String, String> _attachmentUrls = {};
  Map<String, dynamic>? _replyTo;
  String? _error;
  DateTime? _otherReadAt;
  RealtimeChannel? _channel;
  Timer? _readReceiptTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _readReceiptTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _refreshReadReceipt(),
    );
    _channel = _client.channel('linkora-chat-${widget.conversationId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: widget.conversationId,
        ),
        callback: (_) => _loadMessages(),
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'message_reactions',
        callback: (_) => _loadMessages(),
      )
      .subscribe();
  }

  @override
  void dispose() {
    _readReceiptTimer?.cancel();
    _client.removeChannel(_channel!);
    _messageController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final result = await _client.from('messages')
        .select('id, sender_id, body, created_at, edited_at, reply_to_message_id, attachment_path, attachment_type, attachment_name, attachment_size')
        .eq('conversation_id', widget.conversationId)
        .isFilter('deleted_at', null)
        .order('created_at');
      final messageRows = (result as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      Map<String, List<Map<String, dynamic>>> reactionGroups = {};
      if (messageRows.isNotEmpty) {
        try {
          final reactionRows = await _client.from('message_reactions')
              .select('message_id, user_id, emoji')
              .inFilter('message_id', messageRows.map((m) => m['id'].toString()).toList());
          for (final row in reactionRows as List) {
            final reaction = Map<String, dynamic>.from(row);
            reactionGroups.putIfAbsent(reaction['message_id'].toString(), () => []).add(reaction);
          }
        } catch (_) {
          // Messages remain readable while the optional reactions migration is pending.
        }
      }
      final attachmentUrls = <String, String>{};
      for (final message in messageRows) {
        final attachmentPath = message['attachment_path']?.toString();
        if (attachmentPath == null || attachmentPath.isEmpty) continue;
        try {
          attachmentUrls[message['id'].toString()] = await _client.storage
              .from('chat-media').createSignedUrl(attachmentPath, 3600);
        } catch (_) {
          // A missing or expired attachment URL must not hide the message history.
        }
      }
      if (!mounted) return;
      DateTime? otherReadAt;
      try {
        final readValue = await _client.rpc(
          'get_direct_conversation_read_at',
          params: {'p_conversation_id': widget.conversationId},
        );
        if (readValue != null) otherReadAt = DateTime.tryParse(readValue.toString())?.toLocal();
      } catch (_) {
        // A read receipt is optional; message loading must remain available.
      }
      if (!mounted) return;
      setState(() {
        _messages = messageRows;
        _attachmentUrls = attachmentUrls;
        _reactions = reactionGroups;
        _otherReadAt = otherReadAt;
        _loading = false;
        _error = null;
      });
      await _markConversationRead();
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

  Future<void> _refreshReadReceipt() async {
    try {
      final value = await _client.rpc(
        'get_direct_conversation_read_at',
        params: {'p_conversation_id': widget.conversationId},
      );
      final next = value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
      if (!mounted || next == _otherReadAt) return;
      setState(() => _otherReadAt = next);
    } catch (_) {
      // Read receipts are best-effort and never block chat use.
    }
  }

  Future<void> _editMessage(Map<String, dynamic> message) async {
    final controller = TextEditingController(text: message['body'].toString());
    final replacement = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(controller: controller, autofocus: true, minLines: 1, maxLines: 5, maxLength: 10000),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || replacement == null || replacement.isEmpty || replacement == message['body'].toString()) return;
    try {
      await _client.from('messages').update({'body': replacement, 'edited_at': DateTime.now().toUtc().toIso8601String()}).eq('id', message['id'].toString()).eq('sender_id', _client.auth.currentUser!.id);
      await _loadMessages();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message could not be edited: $error')));
    }
  }

  Future<void> _deleteMessage(Map<String, dynamic> message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('This message will be removed from the conversation.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _client.from('messages').update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', message['id'].toString()).eq('sender_id', _client.auth.currentUser!.id);
      await _loadMessages();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message could not be deleted: $error')));
    }
  }

  Future<void> _manageMessage(Map<String, dynamic> message, {required bool mine}) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.add_reaction_outlined), title: const Text('React to message'), onTap: () => Navigator.pop(sheetContext, 'react')),
        ListTile(leading: const Icon(Icons.copy_outlined), title: const Text('Copy message'), onTap: () => Navigator.pop(sheetContext, 'copy')),
        ListTile(leading: const Icon(Icons.reply_outlined), title: const Text('Reply'), onTap: () => Navigator.pop(sheetContext, 'reply')),
        ListTile(leading: const Icon(Icons.forward_outlined), title: const Text('Forward message'), onTap: () => Navigator.pop(sheetContext, 'forward')),
        if (mine) ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit message'), onTap: () => Navigator.pop(sheetContext, 'edit')),
        if (mine) ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('Delete message', style: TextStyle(color: Colors.red)), onTap: () => Navigator.pop(sheetContext, 'delete')),
      ])),
    );
    if (!mounted || action == null) return;
    if (action == 'react') await _chooseReaction(message);
    if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: message['body'].toString()));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message copied.')));
    }
    if (action == 'edit') await _editMessage(message);
    if (action == 'delete') await _deleteMessage(message);
    if (action == 'forward') await _forwardMessage(message);
    if (action == 'reply' && mounted) setState(() => _replyTo = message);
  }

  Future<void> _forwardMessage(Map<String, dynamic> message) async {
    try {
      final result = await _client.rpc('list_direct_conversations');
      final conversations = (result as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .where((item) => item['conversation_id'].toString() != widget.conversationId)
          .toList();
      if (!mounted) return;
      if (conversations.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Start another conversation before forwarding.')),
        );
        return;
      }
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
                  child: Text('Forward to', style: TextStyle(
                    color: _navy, fontSize: 18, fontWeight: FontWeight.w800,
                  )),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: conversations.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = conversations[index];
                      final name = (item['full_name'] ?? item['username'] ?? 'Linkora user').toString();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE8ECF4),
                          child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                        ),
                        title: Text(name),
                        subtitle: Text('@${item['username'] ?? ''}'),
                        onTap: () => Navigator.pop(sheetContext, item),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      await _client.from('messages').insert({
        'conversation_id': selected['conversation_id'].toString(),
        'sender_id': _client.auth.currentUser!.id,
        'body': 'Forwarded: ${message['body']}',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message forwarded.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message could not be forwarded: $error')),
        );
      }
    }
  }

  Future<void> _chooseReaction(Map<String, dynamic> message) async {
    const emojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
    final emoji = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: emojis.map((value) => IconButton(
              tooltip: value,
              iconSize: 28,
              onPressed: () => Navigator.pop(sheetContext, value),
              icon: Text(value, style: const TextStyle(fontSize: 25)),
            )).toList(),
          ),
        ),
      ),
    );
    if (emoji != null) await _toggleReaction(message, emoji);
  }

  Future<void> _toggleReaction(Map<String, dynamic> message, String emoji) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final existing = (_reactions[message['id'].toString()] ?? []).any(
        (r) => r['user_id'] == userId && r['emoji'] == emoji,
      );
      if (existing) {
        await _client.from('message_reactions').delete()
            .eq('message_id', message['id'].toString())
            .eq('user_id', userId).eq('emoji', emoji);
      } else {
        await _client.from('message_reactions').insert({
          'message_id': message['id'].toString(),
          'user_id': userId,
          'emoji': emoji,
        });
      }
      await _loadMessages();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reaction could not be saved: $error')),
        );
      }
    }
  }

  Future<void> _markConversationRead() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await _client.from('conversation_members').update({
        'last_read_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('conversation_id', widget.conversationId).eq('user_id', userId);
    } catch (_) {
      // Read tracking must never block opening or reading a conversation.
    }
  }

  Future<void> _chooseAttachment() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Wrap(children: [
        ListTile(
          leading: const Icon(Icons.image_outlined),
          title: const Text('Choose image'),
          onTap: () => Navigator.pop(sheetContext, 'image'),
        ),
        ListTile(
          leading: const Icon(Icons.videocam_outlined),
          title: const Text('Choose video'),
          onTap: () => Navigator.pop(sheetContext, 'video'),
        ),
        ListTile(
          leading: const Icon(Icons.insert_drive_file_outlined),
          title: const Text('Choose document'),
          onTap: () => Navigator.pop(sheetContext, 'document'),
        ),
      ])),
    );
    if (choice == null || !mounted) return;
    if (choice == 'document') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv', 'zip'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final selected = result.files.single;
      final bytes = selected.bytes;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read that document. Please choose it again.')),
        );
        return;
      }
      await _uploadChatAttachment(
        bytes: bytes,
        name: selected.name,
        type: 'document',
        mimeType: _documentMimeType(selected.extension),
      );
      return;
    }
    final picker = ImagePicker();
    final file = choice == 'image'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 88)
        : await picker.pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    await _uploadChatAttachment(
      bytes: await file.readAsBytes(),
      name: file.name,
      type: choice,
      mimeType: file.mimeType,
    );
  }

  String _documentMimeType(String? extension) {
    switch ((extension ?? '').toLowerCase()) {
      case 'pdf': return 'application/pdf';
      case 'doc': return 'application/msword';
      case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls': return 'application/vnd.ms-excel';
      case 'xlsx': return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt': return 'application/vnd.ms-powerpoint';
      case 'pptx': return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt': return 'text/plain';
      case 'csv': return 'text/csv';
      case 'zip': return 'application/zip';
      default: return 'application/octet-stream';
    }
  }

  Future<void> _uploadChatAttachment({
    required Uint8List bytes,
    required String name,
    required String type,
    String? mimeType,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || _uploadingAttachment || _sending) return;
    setState(() => _uploadingAttachment = true);
    String? uploadedPath;
    try {
      if (bytes.isEmpty || bytes.length > 40 * 1024 * 1024) {
        throw Exception('Choose a file smaller than 40 MB.');
      }
      final originalName = name.trim().isEmpty ? 'attachment' : name.trim();
      final safeName = originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final extension = safeName.contains('.') ? safeName.split('.').last.toLowerCase() : '';
      final resolvedMimeType = mimeType ??
          (type == 'image'
              ? (extension == 'png' ? 'image/png' : 'image/jpeg')
              : (type == 'video' ? (extension == 'mov' ? 'video/quicktime' : 'video/mp4') : 'application/octet-stream'));
      final objectName = '${DateTime.now().microsecondsSinceEpoch}_$safeName';
      uploadedPath = '${widget.conversationId}/$userId/$objectName';
      await _client.storage.from('chat-media').uploadBinary(
        uploadedPath,
        bytes,
        fileOptions: FileOptions(contentType: resolvedMimeType, upsert: false),
      );
      await _client.from('messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': userId,
        'body': '',
        'attachment_path': uploadedPath,
        'attachment_type': type,
        'attachment_name': originalName,
        'attachment_size': bytes.length,
      });
      if (!mounted) return;
      await _loadMessages();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${type == 'image' ? 'Image' : type == 'video' ? 'Video' : 'Document'} sent.')),
      );
    } catch (error) {
      if (uploadedPath != null) {
        try { await _client.storage.from('chat-media').remove([uploadedPath]); } catch (_) {}
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment could not be sent: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAttachment = false);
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
        if (_replyTo != null) 'reply_to_message_id': _replyTo!['id'],
      });
      _messageController.clear();
      if (mounted) setState(() => _replyTo = null);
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
    final query = _searchController.text.trim().toLowerCase();
    final visibleMessages = query.isEmpty
        ? _messages
        : _messages.where((message) => message['body'].toString().toLowerCase().contains(query)).toList();
    final lastOwnMessage = _messages.lastWhere(
      (message) => message['sender_id'] == myId,
      orElse: () => <String, dynamic>{},
    );
    final lastOwnMessageId = lastOwnMessage['id'];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_searching ? 'Search messages' : widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (!_searching) Text('@${widget.username}', style: const TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
        actions: [
          if (widget.username.startsWith('Group'))
            IconButton(
              tooltip: 'Group information',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _GroupInfoScreen(
                  conversationId: widget.conversationId,
                  groupTitle: widget.title,
                ),
              )),
              icon: const Icon(Icons.info_outline),
            ),
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search messages',
            onPressed: () {
              setState(() {
                _searching = !_searching;
                _searchController.clear();
              });
            },
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search in this conversation',
                  prefixIcon: const Icon(Icons.search),
                  suffixText: '${visibleMessages.length} found',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
            ),
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                ? Center(child: Text(_error!))
                : _messages.isEmpty
                  ? const Center(child: Text('Say hello and start the conversation.', style: TextStyle(color: _muted)))
                  : visibleMessages.isEmpty
                    ? const Center(child: Text('No matching messages found.', style: TextStyle(color: _muted)))
                    : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
                      itemCount: visibleMessages.length,
                      itemBuilder: (context, index) {
                        final message = visibleMessages[index];
                        final mine = message['sender_id'] == myId;
                        final time = DateTime.tryParse(message['created_at'].toString())?.toLocal();
                        final timeText = time == null ? '' :
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                        final reactionRows = _reactions[message['id'].toString()] ?? [];
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: GestureDetector(
                            onLongPress: () => _manageMessage(message, mine: mine),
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
                                if (message['reply_to_message_id'] != null)
                                  Builder(builder: (context) {
                                    final original = _messages.where(
                                      (item) => item['id'].toString() == message['reply_to_message_id'].toString(),
                                    ).firstOrNull;
                                    return Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 6),
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.045),
                                        borderRadius: BorderRadius.circular(9),
                                        border: const Border(left: BorderSide(color: _navy, width: 2)),
                                      ),
                                      child: Text(
                                        original?['body']?.toString() ?? 'Original message',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: _muted, fontSize: 11),
                                      ),
                                    );
                                  }),
                                if (message['attachment_path'] != null) ...[
                                  if (message['attachment_type'] == 'image' && _attachmentUrls[message['id'].toString()] != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => _ImageAttachmentScreen(
                                              url: _attachmentUrls[message['id'].toString()]!,
                                              fileName: message['attachment_name']?.toString() ?? 'Image',
                                            ),
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.network(
                                            _attachmentUrls[message['id'].toString()]!,
                                            width: 220,
                                            fit: BoxFit.cover,
                                            loadingBuilder: (context, child, progress) =>
                                              progress == null ? child : const SizedBox(
                                                width: 220, height: 150,
                                                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                              ),
                                            errorBuilder: (_, __, ___) => const SizedBox(
                                              width: 220, height: 90,
                                              child: Center(child: Text('Image unavailable', style: TextStyle(color: _muted))),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: _attachmentUrls[message['id'].toString()] == null
                                          ? null
                                          : message['attachment_type'] == 'video'
                                              ? () => Navigator.of(context).push(MaterialPageRoute(
                                                    builder: (_) => _VideoAttachmentScreen(
                                                      url: _attachmentUrls[message['id'].toString()]!,
                                                      fileName: message['attachment_name']?.toString() ?? 'Video',
                                                    ),
                                                  ))
                                              : message['attachment_type'] == 'document'
                                                  ? () async {
                                                      final uri = Uri.tryParse(_attachmentUrls[message['id'].toString()]!);
                                                      if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                                                        if (mounted) {
                                                          ScaffoldMessenger.of(context).showSnackBar(
                                                            const SnackBar(content: Text('Could not open this document.')),
                                                          );
                                                        }
                                                      }
                                                    }
                                                  : null,
                                      child: Container(
                                        width: 220,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(10)),
                                        child: Row(children: [
                                          Icon(
                                            message['attachment_type'] == 'video'
                                              ? Icons.play_circle_outline
                                              : Icons.insert_drive_file_outlined,
                                            color: _navy,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  message['attachment_name']?.toString() ?? 'Attachment',
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600),
                                                ),
                                                if (message['attachment_size'] != null)
                                                  Text(
                                                    _formatAttachmentSize(message['attachment_size']),
                                                    style: const TextStyle(color: _muted, fontSize: 10),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ]),
                                      ),
                                    ),
                                ],
                                if (message['body']?.toString().isNotEmpty == true)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(message['body'].toString(), style: const TextStyle(color: _navy, height: 1.35)),
                                  ),
                                if (reactionRows.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    alignment: mine ? WrapAlignment.end : WrapAlignment.start,
                                    spacing: 4,
                                    runSpacing: 3,
                                    children: () {
                                      final counts = <String, int>{};
                                      for (final reaction in reactionRows) {
                                        final emoji = reaction['emoji'].toString();
                                        counts[emoji] = (counts[emoji] ?? 0) + 1;
                                      }
                                      return counts.entries.map((entry) => InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () => _toggleReaction(message, entry.key),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF2F4F8),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Text('${entry.key} ${entry.value}', style: const TextStyle(fontSize: 11)),
                                        ),
                                      )).toList();
                                    }(),
                                  ),
                                ],
                                const SizedBox(height: 3),
                                Text(
                                  message['id'] == lastOwnMessageId &&
                                          _otherReadAt != null &&
                                          time != null &&
                                          !time.isAfter(_otherReadAt!)
                                      ? '$timeText · Seen'
                                      : timeText,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: message['id'] == lastOwnMessageId &&
                                            _otherReadAt != null &&
                                            time != null &&
                                            !time.isAfter(_otherReadAt!)
                                        ? const Color(0xFF3977C3)
                                        : _muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            ),
                          ),
                        );
                      },
                    ),
          ),
          if (_replyTo != null)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF2F7),
                borderRadius: BorderRadius.circular(12),
                border: const Border(left: BorderSide(color: _navy, width: 3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Replying to message', style: TextStyle(
                          color: _navy, fontSize: 11, fontWeight: FontWeight.w800,
                        )),
                        Text(
                          _replyTo!['body'].toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cancel reply',
                    onPressed: () => setState(() => _replyTo = null),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Attach image or video',
                    onPressed: _sending || _uploadingAttachment ? null : _chooseAttachment,
                    icon: _uploadingAttachment
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.attach_file, color: _navy),
                  ),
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

class _UpdatesPage extends StatefulWidget {
  const _UpdatesPage();
  @override
  State<_UpdatesPage> createState() => _UpdatesPageState();
}

class _UpdatesPageState extends State<_UpdatesPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _myStatuses = [];
  SupabaseClient get _client => Supabase.instance.client;

  @override
  void initState() { super.initState(); _loadStatuses(); }

  Future<void> _loadStatuses() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() { _loading = false; _error = 'Sign in to view your updates.'; });
      return;
    }
    try {
      final rows = await _client.from('status_updates')
          .select('id, content, status_type, media_path, caption, created_at, expires_at')
          .eq('user_id', user.id)
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() { _myStatuses = List<Map<String, dynamic>>.from(rows); _loading = false; _error = null; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Could not load your statuses. Check your connection and try again.'; });
    }
  }

  Future<void> _createTextStatus() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _CreateTextStatusPage()),
    );
    if (published == true) _loadStatuses();
  }

  String _timeLabel(String value) {
    final created = DateTime.tryParse(value)?.toLocal();
    if (created == null) return 'Recently';
    final difference = DateTime.now().difference(created);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return 'Today';
  }

  @override
  Widget build(BuildContext context) {
    final latest = _myStatuses.isEmpty ? null : _myStatuses.first;
    return SafeArea(child: RefreshIndicator(
      onRefresh: _loadStatuses,
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 28), children: [
        Row(children: [
          const Expanded(child: Text('Updates', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800))),
          IconButton(tooltip: 'Search updates', onPressed: () => _showNotReady(context, 'Search updates'), icon: const Icon(Icons.search)),
          IconButton(tooltip: 'More options', onPressed: () => _showNotReady(context, 'Updates options'), icon: const Icon(Icons.more_vert)),
        ]),
        const SizedBox(height: 14),
        Card(clipBehavior: Clip.antiAlias, child: InkWell(
          onTap: () {
            if (latest == null) {
              _createTextStatus();
            } else {
              Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => _StatusViewerPage(statuses: _myStatuses, initialIndex: 0)),
              ).then((deleted) { if (deleted == true) _loadStatuses(); });
            }
          },
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), child: Row(children: [
            Stack(children: [
              if (latest == null)
                CircleAvatar(
                  radius: 25,
                  backgroundColor: _navy.withValues(alpha: .10),
                  child: const Icon(Icons.person_outline, color: _navy),
                )
              else
                _StatusListPreview(status: latest),
              Positioned(right: 0, bottom: 0, child: Container(
                decoration: const BoxDecoration(color: _navy, shape: BoxShape.circle),
                padding: const EdgeInsets.all(3), child: const Icon(Icons.add, size: 13, color: Colors.white),
              )),
            ]),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('My Status', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(latest == null ? 'Tap to add a status update' : 'Tap to view your latest update', style: const TextStyle(color: _muted, fontSize: 12)),
            ])),
            IconButton(tooltip: 'Create text status', onPressed: _createTextStatus, icon: const Icon(Icons.edit_outlined, color: _navy)),
            IconButton(tooltip: 'Create photo or video status', onPressed: () async {
              final published = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const _CreateMediaStatusPage()),
              );
              if (published == true) _loadStatuses();
            }, icon: const Icon(Icons.camera_alt_outlined, color: _navy)),
          ])),
        )),
        if (latest != null) ...[
          const SizedBox(height: 8),
          ..._myStatuses.map((status) => Card(child: ListTile(
            leading: _StatusListPreview(status: status),
            title: Text(status['content']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(_timeLabel(status['created_at']?.toString() ?? '')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final deleted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => _StatusViewerPage(statuses: _myStatuses, initialIndex: _myStatuses.indexOf(status))),
              );
              if (deleted == true) _loadStatuses();
            },
          ))),
        ],
        const SizedBox(height: 22),
        const _StatusSectionHeading('RECENT UPDATES'),
        const SizedBox(height: 8),
        if (_loading)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          _StatusMessage(icon: Icons.cloud_off_outlined, title: 'Unable to load updates', message: _error!, action: TextButton(onPressed: _loadStatuses, child: const Text('Retry')))
        else
          const _StatusMessage(icon: Icons.circle_outlined, title: 'No recent updates', message: 'Updates shared by your contacts will appear here once contact sharing is available.'),
        const SizedBox(height: 18),
        const _StatusSectionHeading('VIEWED UPDATES'),
        const SizedBox(height: 8),
        const _StatusMessage(icon: Icons.visibility_outlined, title: 'Nothing viewed yet', message: 'Statuses you have viewed will be listed here.'),
        const SizedBox(height: 18),
        ExpansionTile(tilePadding: EdgeInsets.zero,
          title: const Text('MUTED UPDATES', style: TextStyle(fontSize: 11, color: _muted, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          children: const [Padding(padding: EdgeInsets.only(bottom: 12), child: Text('You have no muted updates.', style: TextStyle(color: _muted)))],
        ),
      ]),
    ));
  }
}

class _StatusListPreview extends StatefulWidget {
  const _StatusListPreview({required this.status});
  final Map<String, dynamic> status;

  @override
  State<_StatusListPreview> createState() => _StatusListPreviewState();
}

class _StatusListPreviewState extends State<_StatusListPreview> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    final type = widget.status['status_type']?.toString();
    final path = widget.status['media_path']?.toString();
    if (type != 'image' || path == null || path.isEmpty) return;
    try {
      final url = await Supabase.instance.client.storage
          .from('status-media').createSignedUrl(path, 3600);
      if (mounted) setState(() => _url = url);
    } catch (_) {
      // Keep the neutral image icon when a private preview cannot be loaded.
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.status['status_type']?.toString() ?? 'text';
    final fallbackIcon = type == 'video'
        ? Icons.play_circle_outline
        : type == 'image'
            ? Icons.image_outlined
            : Icons.text_fields;
    return CircleAvatar(
      radius: 25,
      backgroundColor: _navy.withValues(alpha: .10),
      backgroundImage: type == 'image' && _url != null ? NetworkImage(_url!) : null,
      child: type == 'image' && _url != null
          ? null
          : Icon(fallbackIcon, color: _navy),
    );
  }
}

class _StatusViewerPage extends StatefulWidget {
  const _StatusViewerPage({
    required this.statuses,
    required this.initialIndex,
  });

  final List<Map<String, dynamic>> statuses;
  final int initialIndex;

  @override
  State<_StatusViewerPage> createState() => _StatusViewerPageState();
}

class _StatusViewerPageState extends State<_StatusViewerPage> {
  late int _index;
  VideoPlayerController? _video;
  String? _mediaUrl;
  String? _error;
  bool _loading = true;
  bool _deleting = false;

  Map<String, dynamic> get _status => widget.statuses[_index];
  String get _type => (_status['status_type'] ?? 'text').toString();
  String? get _path => _status['media_path']?.toString();

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.statuses.length - 1);
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    final type = _type;
    final path = _path;
    if (type == 'text' || path == null || path.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    VideoPlayerController? pendingVideo;
    try {
      final url = await Supabase.instance.client.storage
          .from('status-media').createSignedUrl(path, 3600);
      if (type == 'video') {
        pendingVideo = VideoPlayerController.networkUrl(Uri.parse(url));
        await pendingVideo.initialize();
        await pendingVideo.setLooping(true);
        if (!mounted) {
          await pendingVideo.dispose();
          pendingVideo = null;
          return;
        }
        _video = pendingVideo;
        setState(() {
          _mediaUrl = url;
          _loading = false;
        });
        await pendingVideo.play();
        pendingVideo = null;
      } else if (mounted) {
        setState(() {
          _mediaUrl = url;
          _loading = false;
        });
      }
    } catch (_) {
      await pendingVideo?.dispose();
      if (mounted) setState(() {
        _loading = false;
        _error = 'This status media could not be loaded.';
      });
    }
  }

  Future<void> _showAdjacent(int direction) async {
    final next = _index + direction;
    if (next < 0 || next >= widget.statuses.length || _deleting) return;
    final previousVideo = _video;
    setState(() {
      _index = next;
      _video = null;
      _mediaUrl = null;
      _error = null;
      _loading = true;
    });
    await previousVideo?.dispose();
    if (mounted) await _loadMedia();
  }

  Future<void> _deleteStatus() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete status?'),
        content: const Text('This status will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      final client = Supabase.instance.client;
      final path = _path;
      await client.from('status_updates').delete().eq('id', _status['id']);
      if (path != null && path.isNotEmpty) {
        try {
          await client.storage.from('status-media').remove([path]);
        } catch (_) {
          // Storage cleanup is best-effort after the database row is deleted.
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete this status. Please try again.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caption = (_status['caption'] ?? _status['content'] ?? '').toString();
    final isText = _type == 'text';
    final player = _video;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('My status  ${_index + 1}/${widget.statuses.length}'),
        actions: [
          IconButton(
            tooltip: 'Delete status',
            onPressed: _deleting ? null : _deleteStatus,
            icon: _deleting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: GestureDetector(
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -150) _showAdjacent(1);
            if (velocity > 150) _showAdjacent(-1);
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: Center(
                  child: _loading
                      ? const CircularProgressIndicator()
                      : _error != null
                          ? Text(_error!, style: const TextStyle(color: Colors.white))
                          : isText
                              ? Padding(
                                  padding: const EdgeInsets.all(28),
                                  child: Text(
                                    _status['content']?.toString() ?? '',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w600),
                                  ),
                                )
                              : _type == 'video' && player != null
                                  ? GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          player.value.isPlaying ? player.pause() : player.play();
                                        });
                                      },
                                      child: AspectRatio(
                                        aspectRatio: player.value.aspectRatio,
                                        child: VideoPlayer(player),
                                      ),
                                    )
                                  : _mediaUrl != null
                                      ? InteractiveViewer(
                                          child: Image.network(
                                            _mediaUrl!,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) => const Text('Image unavailable', style: TextStyle(color: Colors.white)),
                                          ),
                                        )
                                      : const Text('Status unavailable', style: TextStyle(color: Colors.white)),
                ),
              ),
              if (caption.isNotEmpty && !isText)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 24,
                  child: Text(caption, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 16, shadows: [Shadow(blurRadius: 8, color: Colors.black)])),
                ),
              if (_type == 'video' && player != null && !_loading)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: caption.isNotEmpty ? 72 : 16,
                  child: Center(
                    child: IconButton.filledTonal(
                      onPressed: () {
                        setState(() {
                          player.value.isPlaying ? player.pause() : player.play();
                        });
                      },
                      icon: Icon(player.value.isPlaying ? Icons.pause : Icons.play_arrow),
                    ),
                  ),
                ),
              if (widget.statuses.length > 1) ...[
                if (_index > 0)
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        tooltip: 'Previous status',
                        onPressed: () => _showAdjacent(-1),
                        icon: const Icon(Icons.chevron_left, color: Colors.white, size: 34),
                      ),
                    ),
                  ),
                if (_index < widget.statuses.length - 1)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        tooltip: 'Next status',
                        onPressed: () => _showAdjacent(1),
                        icon: const Icon(Icons.chevron_right, color: Colors.white, size: 34),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateTextStatusPage extends StatefulWidget {
  const _CreateTextStatusPage();
  @override
  State<_CreateTextStatusPage> createState() => _CreateTextStatusPageState();
}

class _CreateTextStatusPageState extends State<_CreateTextStatusPage> {
  final _controller = TextEditingController();
  int _style = 0;
  bool _publishing = false;
  static const _backgrounds = [Color(0xFFF3F5F8), Color(0xFFE8EDF5), Color(0xFFDDE5F1), Color(0xFFF1E8E8), Color(0xFFE9EFEA)];
  static const _foregrounds = [Color(0xFF17233D), Color(0xFF243B60), Color(0xFF334B70), Color(0xFF5B343D), Color(0xFF315444)];

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _publish() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _publishing) return;
    setState(() => _publishing = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw const AuthException('Please sign in again to publish a status.');
      await Supabase.instance.client.from('status_updates').insert({'user_id': user.id, 'content': content});
      if (mounted) Navigator.of(context).pop(true);
    } on PostgrestException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } on AuthException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not publish status. Please try again.')));
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context, false)),
      title: const Text('Text status'),
      actions: [
        PopupMenuButton<int>(tooltip: 'Background style', icon: const Icon(Icons.palette_outlined),
          onSelected: (value) => setState(() => _style = value),
          itemBuilder: (_) => List.generate(_backgrounds.length, (index) => PopupMenuItem(value: index, child: Text('Style ${index + 1}')))),
        TextButton(onPressed: _controller.text.trim().isEmpty || _publishing ? null : _publish, child: const Text('Publish')),
      ],
    ),
    body: Column(children: [
      Expanded(child: Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(color: _backgrounds[_style], borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.all(22),
        child: Center(child: TextField(controller: _controller, autofocus: true, maxLength: 250, textAlign: TextAlign.center, maxLines: null,
          style: TextStyle(color: _foregrounds[_style], fontSize: 25, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(border: InputBorder.none, counterText: '', hintText: 'Type a status update...\\n(e.g. What’s on your mind?)', hintStyle: TextStyle(color: _muted, fontSize: 21, fontWeight: FontWeight.w400)),
          onChanged: (_) => setState(() {}),
        )),
      )),
      Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.lock_outline, size: 16, color: _muted), const SizedBox(width: 6),
          const Expanded(child: Text('Audience: Only me (private)', style: TextStyle(color: _muted, fontSize: 12))),
          Text('${_controller.text.length}/250', style: const TextStyle(color: _muted, fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        FilledButton(onPressed: _controller.text.trim().isEmpty || _publishing ? null : _publish,
          child: _publishing ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('PUBLISH STATUS')),
      ])),
    ]),
  );
}


class _CreateMediaStatusPage extends StatefulWidget {
  const _CreateMediaStatusPage();
  @override
  State<_CreateMediaStatusPage> createState() => _CreateMediaStatusPageState();
}

class _CreateMediaStatusPageState extends State<_CreateMediaStatusPage> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  XFile? _file;
  VideoPlayerController? _previewController;
  bool _isVideo = false;
  bool _previewLoading = false;
  bool _uploading = false;

  @override
  void dispose() {
    _previewController?.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _choose(bool video, ImageSource source) async {
    try {
      final picked = video
          ? await _picker.pickVideo(source: source, maxDuration: const Duration(seconds: 30))
          : await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 1920);
      if (picked == null || !mounted) return;
      final previous = _previewController;
      setState(() {
        _file = picked;
        _isVideo = video;
        _previewController = null;
        _previewLoading = video;
      });
      await previous?.dispose();
      if (!video) return;

      final uri = Uri.tryParse(picked.path);
      final controller = VideoPlayerController.networkUrl(
        uri != null && uri.hasScheme ? uri : Uri.file(picked.path),
      );
      try {
        await controller.initialize();
        await controller.setLooping(true);
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() {
          _previewController = controller;
          _previewLoading = false;
        });
        await controller.play();
      } catch (_) {
        await controller.dispose();
        if (mounted) setState(() => _previewLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video preview is unavailable. You can still try publishing the selected video.')),
          );
        }
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that media. Check permissions and try again.')),
      );
    }
  }

  Future<void> _clearSelection() async {
    final player = _previewController;
    setState(() {
      _file = null;
      _previewController = null;
      _previewLoading = false;
    });
    await player?.dispose();
  }

  Future<void> _publish() async {
    final file = _file;
    final user = Supabase.instance.client.auth.currentUser;
    if (file == null || user == null || _uploading) return;
    setState(() => _uploading = true);
    final client = Supabase.instance.client;
    final extension = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : (_isVideo ? 'mp4' : 'jpg');
    final path = '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
    try {
      final fileSize = await file.length();
      if (fileSize > 50 * 1024 * 1024) {
        throw const FormatException('Media must be 50 MB or smaller.');
      }
      if (fileSize == 0) {
        throw const FormatException('The selected media file is empty.');
      }
      final bytes = await file.readAsBytes();
      await client.storage.from('status-media').uploadBinary(
        path, bytes,
        fileOptions: FileOptions(contentType: file.mimeType ?? (_isVideo ? 'video/mp4' : 'image/jpeg'), upsert: false),
      );
      await client.from('status_updates').insert({
        'user_id': user.id,
        'status_type': _isVideo ? 'video' : 'image',
        'media_path': path,
        'caption': _caption.text.trim().isEmpty ? null : _caption.text.trim(),
        'content': _caption.text.trim().isEmpty ? (_isVideo ? 'Video status' : 'Image status') : _caption.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } on FormatException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } on StorageException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } on PostgrestException catch (error) {
      try { await client.storage.from('status-media').remove([path]); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      try { await client.storage.from('status-media').remove([path]); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload failed. Check your connection and try again.')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create media status')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Choose a photo or video', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _navy)),
      const SizedBox(height: 6),
      const Text('Share a moment with a caption. Videos are limited to 30 seconds.', style: TextStyle(color: _muted)),
      const SizedBox(height: 18),
      if (_file == null) ...[
        _MediaChoiceTile(icon: Icons.photo_library_outlined, title: 'Choose photo', subtitle: 'Select an image from your gallery', onTap: () => _choose(false, ImageSource.gallery)),
        _MediaChoiceTile(icon: Icons.videocam_outlined, title: 'Choose video', subtitle: 'Select a video up to 30 seconds', onTap: () => _choose(true, ImageSource.gallery)),
        _MediaChoiceTile(icon: Icons.camera_alt_outlined, title: 'Take photo', subtitle: 'Open your camera', onTap: () => _choose(false, ImageSource.camera)),
        _MediaChoiceTile(icon: Icons.video_camera_back_outlined, title: 'Record video', subtitle: 'Record a short video', onTap: () => _choose(true, ImageSource.camera)),
      ] else ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 360,
            color: _navy.withValues(alpha: .06),
            alignment: Alignment.center,
            child: _isVideo
                ? _previewLoading
                    ? const CircularProgressIndicator()
                    : _previewController != null && _previewController!.value.isInitialized
                        ? AspectRatio(
                            aspectRatio: _previewController!.value.aspectRatio,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                VideoPlayer(_previewController!),
                                IconButton.filledTonal(
                                  onPressed: () {
                                    final player = _previewController!;
                                    setState(() {
                                      player.value.isPlaying ? player.pause() : player.play();
                                    });
                                  },
                                  icon: Icon(_previewController!.value.isPlaying ? Icons.pause : Icons.play_arrow),
                                ),
                              ],
                            ),
                          )
                        : const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.movie_outlined, size: 56, color: _navy),
                              SizedBox(height: 8),
                              Text('Video selected', style: TextStyle(color: _navy, fontWeight: FontWeight.w600)),
                            ],
                          )
                : FutureBuilder(
                    future: _file!.readAsBytes(),
                    builder: (context, snapshot) => snapshot.hasData
                        ? Image.memory(snapshot.data!, fit: BoxFit.contain)
                        : const CircularProgressIndicator(),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(controller: _caption, maxLength: 250, maxLines: 3, decoration: const InputDecoration(labelText: 'Add a caption', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _uploading ? null : _publish,
          icon: _uploading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.publish),
          label: Text(_uploading ? 'UPLOADING' : 'PUBLISH STATUS'),
        ),
        TextButton(onPressed: _uploading ? null : _clearSelection, child: const Text('Choose another file')),
      ],
    ]),
  );
}

class _MediaChoiceTile extends StatelessWidget {
  const _MediaChoiceTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: Icon(icon, color: _navy, size: 28),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  ));
}

class _StatusSectionHeading extends StatelessWidget {
  const _StatusSectionHeading(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(label, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1));
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Row(children: [
    Icon(icon, color: _muted, size: 28), const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w600)), const SizedBox(height: 3),
      Text(message, style: const TextStyle(color: _muted, fontSize: 12)),
    ])),
    if (action != null) action!,
  ]));
}

class _CommunitiesPage extends StatefulWidget {
  const _CommunitiesPage();

  @override
  State<_CommunitiesPage> createState() => _CommunitiesPageState();
}

class _CommunitiesPageState extends State<_CommunitiesPage> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _groups = [];
  bool _loading = true;
  bool _creating = false;
  String? _error;
  RealtimeChannel? _groupChannel;
  Timer? _refreshDebounce;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _groupChannel = _client
        .channel('linkora-group-list-${_client.auth.currentUser?.id ?? 'guest'}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) {
            _refreshDebounce?.cancel();
            _refreshDebounce = Timer(const Duration(milliseconds: 400), () {
              if (mounted) _loadGroups();
            });
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    if (_groupChannel != null) _client.removeChannel(_groupChannel!);
    super.dispose();
  }

  Future<void> _loadGroups() async {
    try {
      final result = await _client.rpc('list_group_conversations');
      if (!mounted) return;
      setState(() {
        _groups = (result as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Groups are not available yet. Please try again shortly.';
      });
    }
  }

  Future<void> _createGroup() async {
    final draft = await showDialog<_GroupDraft>(
      context: context,
      builder: (_) => const _CreateGroupDialog(),
    );
    if (draft == null || !mounted || _creating) return;
    setState(() => _creating = true);
    try {
      final id = await _client.rpc(
        'create_group_conversation',
        params: {
          'p_title': draft.title,
          'p_member_ids': draft.memberIds,
        },
      );
      await _loadGroups();
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _ChatScreen(
          conversationId: id.toString(),
          title: draft.title,
          username: 'Group conversation',
        ),
      ));
      if (mounted) await _loadGroups();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the group. Check your connection and try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: RefreshIndicator(
      onRefresh: _loadGroups,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Communities', style: TextStyle(
            color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Bring people together in group conversations.',
            style: TextStyle(color: _muted)),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _creating ? null : _createGroup,
            icon: _creating
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.group_add_outlined),
            label: Text(_creating ? 'Creating group…' : 'Create group'),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(42),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Icon(Icons.cloud_off_outlined, size: 42, color: _muted),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted)),
                TextButton(onPressed: _loadGroups, child: const Text('Retry')),
              ]),
            )
          else if (_groups.isEmpty)
            const _EmptySectionState(
              icon: Icons.groups_outlined,
              title: 'Start your first group',
              message: 'Create a group, choose people and start sharing messages together.',
            )
          else
            ..._groups.map((group) {
              final title = (group['title'] ?? 'Group').toString();
              final count = (group['member_count'] as num?)?.toInt() ?? 0;
              final preview = (group['last_message'] ?? 'No messages yet').toString();
              final time = _groupListTime(group['last_message_at']);
              return Card(
                elevation: 0,
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8ECF4),
                    child: Icon(Icons.groups_rounded, color: _navy),
                  ),
                  title: Text(title, style: const TextStyle(
                    color: _navy, fontWeight: FontWeight.w700)),
                  subtitle: Text('$count members · $preview',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted)),
                  trailing: time.isEmpty ? const Icon(Icons.chevron_right) :
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(time, style: const TextStyle(color: _muted, fontSize: 10)),
                      const Icon(Icons.chevron_right, size: 18),
                    ]),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => _ChatScreen(
                      conversationId: group['conversation_id'].toString(),
                      title: title,
                      username: 'Group · $count members',
                    ),
                  )).then((_) => _loadGroups()),
                ),
              );
            }),
        ],
      ),
    ),
  );
}

String _groupListTime(dynamic value) {
  if (value == null) return '';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return '';
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
}

class _GroupDraft {
  const _GroupDraft({required this.title, required this.memberIds});
  final String title;
  final List<String> memberIds;
}

class _CreateGroupDialog extends StatefulWidget {
  const _CreateGroupDialog();

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final _title = TextEditingController();
  final _search = TextEditingController();
  final Set<String> _selected = {};
  List<Map<String, dynamic>> _results = [];
  Timer? _debounce;
  bool _searching = false;
  String? _error;

  Future<void> _findPeople(String value) async {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() { _results = []; _searching = false; _error = null; });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      setState(() { _searching = true; _error = null; });
      try {
        final result = await Supabase.instance.client.rpc(
          'search_linkora_users',
          params: {'search_term': value.trim()},
        );
        if (!mounted) return;
        setState(() {
          _results = (result as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          _searching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() { _searching = false; _error = 'People search is unavailable.'; });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create a group'),
    content: SizedBox(
      width: 440,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _title,
          onChanged: (_) => setState(() {}),
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Group name',
            hintText: 'e.g. Project team',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _search,
          onChanged: _findPeople,
          decoration: const InputDecoration(
            labelText: 'Add people',
            hintText: 'Search name or username',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        if (_searching) const LinearProgressIndicator(),
        if (_error != null) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_error!, style: const TextStyle(color: Colors.red)),
        ),
        if (_selected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('${_selected.length} people selected',
                style: const TextStyle(color: _navy, fontWeight: FontWeight.w600)),
            ),
          ),
        if (_results.isNotEmpty)
          SizedBox(
            height: 220,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final user = _results[index];
                final id = user['id'].toString();
                final selected = _selected.contains(id);
                return CheckboxListTile(
                  value: selected,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(user['full_name'].toString()),
                  subtitle: Text('@${user['username']}'),
                  onChanged: (value) => setState(() {
                    if (value == true) {
                      if (_selected.length < 255) _selected.add(id);
                    } else {
                      _selected.remove(id);
                    }
                  }),
                );
              },
            ),
          ),
        if (_search.text.trim().length < 2)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Search and select at least one person.'),
          ),
      ]),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context),
        child: const Text('Cancel')),
      FilledButton(
        onPressed: _title.text.trim().length < 2 || _selected.isEmpty
          ? null
          : () => Navigator.pop(context, _GroupDraft(
              title: _title.text.trim(),
              memberIds: _selected.toList(),
            )),
        child: const Text('Create group'),
      ),
    ],
  );
}



String _formatAttachmentSize(dynamic value) {
  final bytes = (value as num?)?.toInt() ?? 0;
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class _ImageAttachmentScreen extends StatelessWidget {
  const _ImageAttachmentScreen({required this.url, required this.fileName});
  final String url;
  final String fileName;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    body: Center(
      child: InteractiveViewer(
        minScale: 0.8,
        maxScale: 5,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) =>
            progress == null ? child : const CircularProgressIndicator(color: Colors.white),
          errorBuilder: (_, __, ___) => const Text(
            'This image could not be opened.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

class _VideoAttachmentScreen extends StatefulWidget {
  const _VideoAttachmentScreen({required this.url, required this.fileName});
  final String url;
  final String fileName;

  @override
  State<_VideoAttachmentScreen> createState() => _VideoAttachmentScreenState();
}

class _VideoAttachmentScreenState extends State<_VideoAttachmentScreen> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        _controller.play();
      }).catchError((_) {
        if (mounted) setState(() => _error = 'This video could not be played.');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(widget.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    body: Center(
      child: _error != null
          ? Text(_error!, style: const TextStyle(color: Colors.white))
          : !_ready
              ? const CircularProgressIndicator(color: Colors.white)
              : AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: Stack(alignment: Alignment.bottomCenter, children: [
                    VideoPlayer(_controller),
                    VideoProgressIndicator(_controller, allowScrubbing: true),
                    Align(
                      alignment: Alignment.center,
                      child: IconButton.filled(
                        iconSize: 42,
                        onPressed: () => setState(() {
                          _controller.value.isPlaying ? _controller.pause() : _controller.play();
                        }),
                        icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
                      ),
                    ),
                  ]),
                ),
    ),
  );
}

class _GroupInfoScreen extends StatefulWidget {
  const _GroupInfoScreen({
    required this.conversationId,
    required this.groupTitle,
  });

  final String conversationId;
  final String groupTitle;

  @override
  State<_GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<_GroupInfoScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _details;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final result = await Supabase.instance.client.rpc(
        'get_group_conversation_details',
        params: {'p_conversation_id': widget.conversationId},
      );
      if (!mounted) return;
      final rows = result as List;
      setState(() {
        _details = rows.isEmpty
          ? null
          : Map<String, dynamic>.from(rows.first as Map);
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load group information.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = (_details?['members'] as List? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Group information'),
        backgroundColor: Colors.white,
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
          ? Center(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, style: const TextStyle(color: _muted)),
                TextButton(onPressed: _loadDetails, child: const Text('Retry')),
              ],
            ))
          : _details == null
            ? const Center(child: Text('This group is no longer available.'))
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const CircleAvatar(
                    radius: 36,
                    backgroundColor: Color(0xFFE8ECF4),
                    child: Icon(Icons.groups_rounded, size: 34, color: _navy),
                  ),
                  const SizedBox(height: 14),
                  Text(widget.groupTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navy, fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('${members.length} members',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted)),
                  const SizedBox(height: 24),
                  Text('MEMBERS',
                    style: const TextStyle(
                      color: _muted, fontSize: 11,
                      fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  ...members.map((member) {
                    final name = (member['full_name'] ?? member['username']).toString();
                    final admin = member['role'] == 'admin';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFE8ECF4),
                        child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                          style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                      ),
                      title: Text(name, style: const TextStyle(
                        color: _navy, fontWeight: FontWeight.w600)),
                      subtitle: Text('@${member['username']}'),
                      trailing: admin
                        ? const Chip(label: Text('Admin'), visualDensity: VisualDensity.compact)
                        : null,
                    );
                  }),
                ],
              ),
    );
  }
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

class _ProfilePage extends StatefulWidget {
  const _ProfilePage();

  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  final _client = Supabase.instance.client;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() { _loading = false; _loadError = 'No signed-in account.'; });
      return;
    }
    try {
      final result = await _client.from('profiles')
          .select('username, full_name, phone_number')
          .eq('id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _profile = result ?? {};
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _loadError = 'Could not load your profile.'; });
    }
  }

  Future<void> _editProfile() async {
    final user = _client.auth.currentUser;
    if (user == null || _saving) return;
    final nameController = TextEditingController(
      text: (_profile['full_name'] ?? user.userMetadata?['full_name'] ?? '').toString(),
    );
    final usernameController = TextEditingController(text: (_profile['username'] ?? '').toString());
    final phoneController = TextEditingController(text: (_profile['phone_number'] ?? '').toString());
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, maxLength: 80, decoration: const InputDecoration(labelText: 'Full name')),
              TextField(controller: usernameController, maxLength: 24, decoration: const InputDecoration(labelText: 'Username', prefixText: '@')),
              TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number (optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, [
              nameController.text.trim(),
              usernameController.text.trim().replaceFirst(RegExp(r'^@'), ''),
              phoneController.text.trim(),
            ]),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameController.dispose();
    usernameController.dispose();
    phoneController.dispose();
    if (!mounted || values == null) return;
    final fullName = values[0];
    final username = values[1];
    final phone = values[2];
    if (fullName.length < 2 || fullName.length > 80 ||
        !RegExp(r'^[a-zA-Z0-9_.]{3,24}$').hasMatch(username)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a name (2–80 characters) and a username (3–24 letters, numbers, dots or underscores).')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _client.from('profiles').upsert({
        'id': user.id,
        'full_name': fullName,
        'username': username,
        'phone_number': phone.isEmpty ? null : phone,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile could not be saved. Check that the username is available.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign in again to access your Linkora account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _client.auth.currentUser;
    final email = user?.email ?? 'Signed-in account';
    final fullName = (_profile['full_name'] ?? user?.userMetadata?['full_name'] ?? email).toString();
    final username = (_profile['username'] ?? '').toString();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Profile', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          Card(child: ListTile(
            leading: const CircleAvatar(radius: 26, child: Icon(Icons.person_outline)),
            title: Text(_loading ? 'Loading profile…' : fullName),
            subtitle: Text(username.isEmpty ? email : '@$username  •  $email'),
            trailing: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.edit_outlined),
            onTap: _loading || _saving ? null : _editProfile,
          )),
          if (_loadError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_loadError!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          _ProfileSettingTile(icon: Icons.manage_accounts_outlined, title: 'Account settings', onTap: _editProfile),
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
            onTap: _signOut,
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

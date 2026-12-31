import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    _Destination(label: 'Calls', icon: Icons.call_outlined),
    _Destination(label: 'Settings', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final page = switch (_selectedIndex) {
      0 => const _ChatsPage(),
      1 => const _PlaceholderPage(
          title: 'Updates',
          subtitle: 'Status updates from people you connect with will appear here.',
          icon: Icons.circle_outlined,
        ),
      2 => const _PlaceholderPage(
          title: 'Calls',
          subtitle: 'Your voice and video call history will appear here.',
          icon: Icons.call_outlined,
        ),
      _ => const _SettingsPage(),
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

class _ChatsPage extends StatelessWidget {
  const _ChatsPage();

  @override
  Widget build(BuildContext context) {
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
                  color: const Color(0xFF17233D),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.forum_rounded,
                    color: Colors.white, size: 21),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Linkora',
                  style: TextStyle(
                    color: Color(0xFF17233D),
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Search',
                onPressed: () {},
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: 'New conversation (coming soon)',
                onPressed: () {},
                icon: const Icon(Icons.edit_square),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
          child: TextField(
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
          child: Text(
            'MESSAGES',
            style: TextStyle(
              color: Color(0xFF8A91A0),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
        const Expanded(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.forum_outlined,
                      size: 54, color: Color(0xFF9AA2B2)),
                  SizedBox(height: 16),
                  Text(
                    'Your conversations start here',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF17233D),
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'Private chats, groups and shared moments will live in one place.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF7B8292),
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Messaging is not connected yet',
                    style: TextStyle(
                      color: Color(0xFF9A5368),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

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
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF17233D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7B8292),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
            color: Color(0xFF17233D), fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Your Linkora account', style: TextStyle(color: Color(0xFF7B8292))),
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

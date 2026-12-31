import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _navy = Color(0xFF17233D);
const _muted = Color(0xFF7B8292);

class IdentityWelcomeScreen extends StatelessWidget {
  const IdentityWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Center(child: _BrandMark(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'A better way to\nstay connected.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 32,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Bring your conversations, groups and moments together in one thoughtful space.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, height: 1.55, fontSize: 14),
          ),
          const SizedBox(height: 34),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CreateAccountScreen(),
              ),
            ),
            style: _primaryButtonStyle,
            child: const Text('Create an account'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SignInScreen(),
              ),
            ),
            style: _secondaryButtonStyle,
            child: const Text('Sign in'),
          ),
          const SizedBox(height: 22),
          const Text(
            'Private conversations. Meaningful connections.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 11),
          ),
          const Spacer(),
          const Text(
            'LINKORA  ·  BY CLETUS TECH',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: _identityController.text.trim(),
        password: _passwordController.text,
      );
      if (response.user != null) await _ensureLinkoraProfile(response.user!);
    } on AuthException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } catch (_) {
      if (mounted) _showAuthMessage(context, 'Unable to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 30),
            const _BrandMark(size: 54),
            const SizedBox(height: 30),
            const Text(
              'Welcome back',
              style: TextStyle(
                color: _navy,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign in to continue to your conversations.',
              style: TextStyle(color: _muted, height: 1.5),
            ),
            const SizedBox(height: 28),
            const _FieldLabel('Email address'),
            TextFormField(
              key: const Key('signin-identity'),
              controller: _identityController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter your email address',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signin-password'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Enter your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _submit,
              style: _primaryButtonStyle,
              child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sign in'),
            ),
            const SizedBox(height: 22),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(color: _muted),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const CreateAccountScreen(),
                      ),
                    ),
                    child: const Text('Create one'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _PrototypeNote(),
          ],
        ),
      ),
    );
  }
}

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _nameController.text.trim(),
          'username': _usernameController.text.trim(),
        },
      );
      if (response.session != null && response.user != null) {
        await _ensureLinkoraProfile(response.user!);
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Check your email'),
          content: const Text('Your Linkora account request has been received. If email confirmation is enabled, open the verification email before signing in.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Continue to sign in'),
            ),
          ],
        ),
      );
    } on AuthException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } catch (_) {
      if (mounted) _showAuthMessage(context, 'Unable to create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const _BrandMark(size: 54),
            const SizedBox(height: 24),
            const Text(
              'Create your account',
              style: TextStyle(
                color: _navy,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your Linkora identity starts with a few details.',
              style: TextStyle(color: _muted, height: 1.5),
            ),
            const SizedBox(height: 22),
            const _FieldLabel('Full name'),
            TextFormField(
              key: const Key('signup-name'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter your full name',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Enter your name'
                  : null,
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Username'),
            TextFormField(
              key: const Key('signup-username'),
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Choose a username',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (value) {
                final username = value?.trim() ?? '';
                if (username.length < 3) return 'Use at least 3 characters';
                if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(username)) {
                  return 'Use letters, numbers, . or _';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Email or phone number'),
            TextFormField(
              key: const Key('signup-contact'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter your email address',
                prefixIcon: Icon(Icons.contact_mail_outlined),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signup-password'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Create a password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _isLoading ? null : _submit,
              style: _primaryButtonStyle,
              child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Continue'),
            ),
            const SizedBox(height: 16),
            const _PrototypeNote(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.child,
    this.showBackButton = false,
    super.key,
  });

  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showBackButton)
                Positioned(
                  top: 4,
                  left: 12,
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(size * 0.29),
      ),
      child: Icon(
        Icons.forum_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: _navy,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrototypeNote extends StatelessWidget {
  const _PrototypeNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Linkora account services are connected. Email and password registration are available; phone verification will follow when SMS delivery is configured.',
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
    );
  }
}

const _primaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  backgroundColor: WidgetStatePropertyAll(_navy),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

const _secondaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  foregroundColor: WidgetStatePropertyAll(_navy),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0xFFD9DFE9))),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

Future<void> _ensureLinkoraProfile(User user) async {
  final client = Supabase.instance.client;
  final existing = await client.from('profiles').select('id').eq('id', user.id).maybeSingle();
  if (existing != null) return;
  final metadata = user.userMetadata ?? <String, dynamic>{};
  final emailName = (user.email ?? 'member').split('@').first;
  await client.from('profiles').insert({
    'id': user.id,
    'username': metadata['username'] ?? 'user_${user.id.substring(0, 8)}',
    'full_name': metadata['full_name'] ?? emailName,
  });
}

void _showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Preview only — account services are not connected yet.'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
).hasMatch(email)
                    ? null
                    : 'Enter a valid email address';
              },
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signin-password'),
              obscureText: _obscurePassword,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Enter your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submit,
              style: _primaryButtonStyle,
              child: const Text('Sign in'),
            ),
            const SizedBox(height: 22),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(color: _muted),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const CreateAccountScreen(),
                      ),
                    ),
                    child: const Text('Create one'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _PrototypeNote(),
          ],
        ),
      ),
    );
  }
}

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _nameController.text.trim(),
          'username': _usernameController.text.trim(),
        },
      );
      if (response.session != null && response.user != null) {
        await _ensureLinkoraProfile(response.user!);
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Check your email'),
          content: const Text('Your Linkora account request has been received. If email confirmation is enabled, open the verification email before signing in.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Continue to sign in'),
            ),
          ],
        ),
      );
    } on AuthException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } catch (_) {
      if (mounted) _showAuthMessage(context, 'Unable to create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const _BrandMark(size: 54),
            const SizedBox(height: 24),
            const Text(
              'Create your account',
              style: TextStyle(
                color: _navy,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your Linkora identity starts with a few details.',
              style: TextStyle(color: _muted, height: 1.5),
            ),
            const SizedBox(height: 22),
            const _FieldLabel('Full name'),
            TextFormField(
              key: const Key('signup-name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter your full name',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Enter your name'
                  : null,
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Username'),
            TextFormField(
              key: const Key('signup-username'),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Choose a username',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (value) {
                final username = value?.trim() ?? '';
                if (username.length < 3) return 'Use at least 3 characters';
                if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(username)) {
                  return 'Use letters, numbers, . or _';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Email or phone number'),
            TextFormField(
              key: const Key('signup-contact'),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter email or phone number',
                prefixIcon: Icon(Icons.contact_mail_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter an email or phone number'
                  : null,
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signup-password'),
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Create a password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _submit,
              style: _primaryButtonStyle,
              child: const Text('Continue'),
            ),
            const SizedBox(height: 16),
            const _PrototypeNote(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.child,
    this.showBackButton = false,
    super.key,
  });

  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showBackButton)
                Positioned(
                  top: 4,
                  left: 12,
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(size * 0.29),
      ),
      child: Icon(
        Icons.forum_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: _navy,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrototypeNote extends StatelessWidget {
  const _PrototypeNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Account services will be connected in the next implementation step. Your details are not sent or stored by this preview.',
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
    );
  }
}

const _primaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  backgroundColor: WidgetStatePropertyAll(_navy),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

const _secondaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  foregroundColor: WidgetStatePropertyAll(_navy),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0xFFD9DFE9))),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

Future<void> _ensureLinkoraProfile(User user) async {
  final client = Supabase.instance.client;
  final existing = await client
      .from('profiles')
      .select('id')
      .eq('id', user.id)
      .maybeSingle();
  if (existing != null) return;

  final metadata = user.userMetadata ?? <String, dynamic>{};
  final emailName = (user.email ?? 'member').split('@').first;
  await client.from('profiles').insert({
    'id': user.id,
    'username': metadata['username'] ?? 'user_${user.id.substring(0, 8)}',
    'full_name': metadata['full_name'] ?? emailName,
  });
}

void _showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
).hasMatch(email)
                    ? null
                    : 'Enter a valid email address';
              },
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signup-password'),
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Create a password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _submit,
              style: _primaryButtonStyle,
              child: const Text('Continue'),
            ),
            const SizedBox(height: 16),
            const _PrototypeNote(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.child,
    this.showBackButton = false,
    super.key,
  });

  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showBackButton)
                Positioned(
                  top: 4,
                  left: 12,
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(size * 0.29),
      ),
      child: Icon(
        Icons.forum_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: _navy,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrototypeNote extends StatelessWidget {
  const _PrototypeNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Account services will be connected in the next implementation step. Your details are not sent or stored by this preview.',
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
    );
  }
}

const _primaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  backgroundColor: WidgetStatePropertyAll(_navy),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

const _secondaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  foregroundColor: WidgetStatePropertyAll(_navy),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0xFFD9DFE9))),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

void _showPrototypeMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Preview only — account services are not connected yet.'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
).hasMatch(email)
                    ? null
                    : 'Enter a valid email address';
              },
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signin-password'),
              obscureText: _obscurePassword,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Enter your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submit,
              style: _primaryButtonStyle,
              child: const Text('Sign in'),
            ),
            const SizedBox(height: 22),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(color: _muted),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const CreateAccountScreen(),
                      ),
                    ),
                    child: const Text('Create one'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _PrototypeNote(),
          ],
        ),
      ),
    );
  }
}

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _nameController.text.trim(),
          'username': _usernameController.text.trim(),
        },
      );
      if (response.session != null && response.user != null) {
        await _ensureLinkoraProfile(response.user!);
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Check your email'),
          content: const Text('Your Linkora account request has been received. If email confirmation is enabled, open the verification email before signing in.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Continue to sign in'),
            ),
          ],
        ),
      );
    } on AuthException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } catch (_) {
      if (mounted) _showAuthMessage(context, 'Unable to create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const _BrandMark(size: 54),
            const SizedBox(height: 24),
            const Text(
              'Create your account',
              style: TextStyle(
                color: _navy,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your Linkora identity starts with a few details.',
              style: TextStyle(color: _muted, height: 1.5),
            ),
            const SizedBox(height: 22),
            const _FieldLabel('Full name'),
            TextFormField(
              key: const Key('signup-name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter your full name',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Enter your name'
                  : null,
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Username'),
            TextFormField(
              key: const Key('signup-username'),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Choose a username',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (value) {
                final username = value?.trim() ?? '';
                if (username.length < 3) return 'Use at least 3 characters';
                if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(username)) {
                  return 'Use letters, numbers, . or _';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Email or phone number'),
            TextFormField(
              key: const Key('signup-contact'),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Enter email or phone number',
                prefixIcon: Icon(Icons.contact_mail_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter an email or phone number'
                  : null,
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Password'),
            TextFormField(
              key: const Key('signup-password'),
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Create a password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _submit,
              style: _primaryButtonStyle,
              child: const Text('Continue'),
            ),
            const SizedBox(height: 16),
            const _PrototypeNote(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.child,
    this.showBackButton = false,
    super.key,
  });

  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showBackButton)
                Positioned(
                  top: 4,
                  left: 12,
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(size * 0.29),
      ),
      child: Icon(
        Icons.forum_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: _navy,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrototypeNote extends StatelessWidget {
  const _PrototypeNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Account services will be connected in the next implementation step. Your details are not sent or stored by this preview.',
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
    );
  }
}

const _primaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  backgroundColor: WidgetStatePropertyAll(_navy),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

const _secondaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  foregroundColor: WidgetStatePropertyAll(_navy),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0xFFD9DFE9))),
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
  ),
);

void _showPrototypeMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Preview only — account services are not connected yet.'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _navy = Color(0xFF17233D);
const _muted = Color(0xFF7B8292);
const _authRedirect = 'https://cletus-tech.github.io/Edusphere-android/';

class IdentityWelcomeScreen extends StatelessWidget {
  const IdentityWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        const Center(child: _BrandMark(size: 76)),
        const SizedBox(height: 24),
        const Text('A better way to\nstay connected.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _navy, fontSize: 32, height: 1.12,
            fontWeight: FontWeight.w800, letterSpacing: -1.1)),
        const SizedBox(height: 14),
        const Text('Bring your conversations, groups and moments together in one thoughtful space.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, height: 1.55, fontSize: 14)),
        const SizedBox(height: 34),
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const CreateAccountScreen())),
          style: _primaryButtonStyle,
          child: const Text('Create an account')),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SignInScreen())),
          style: _secondaryButtonStyle,
          child: const Text('Sign in')),
        const SizedBox(height: 22),
        const Text('Private conversations. Meaningful connections.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11)),
        const Spacer(),
        const Text('LINKORA  ·  BY CLETUS TECH', textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 10,
            fontWeight: FontWeight.w700, letterSpacing: 1.3)),
        const SizedBox(height: 12),
      ],
    ),
  );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() => _loading = true);
    try {
      final result = await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(), password: _password.text);
      if (result.user != null) await _ensureLinkoraProfile(result.user!);
    } on AuthException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } catch (_) {
      if (mounted) _showMessage(context, 'Unable to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AuthFrame(
    showBackButton: true,
    child: Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 30),
        const _BrandMark(size: 54),
        const SizedBox(height: 30),
        const Text('Welcome back', style: TextStyle(color: _navy,
          fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
        const SizedBox(height: 8),
        const Text('Sign in to continue to your conversations.',
          style: TextStyle(color: _muted, height: 1.5)),
        const SizedBox(height: 28),
        const _FieldLabel('Email address'),
        TextFormField(
          key: const Key('signin-identity'), controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          decoration: const InputDecoration(hintText: 'Enter your email address',
            prefixIcon: Icon(Icons.mail_outline_rounded)),
          validator: _validateEmail),
        const SizedBox(height: 18),
        const _FieldLabel('Password'),
        TextFormField(
          key: const Key('signin-password'), controller: _password,
          obscureText: _hidePassword,
          autofillHints: const [AutofillHints.password],
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(hintText: 'Enter your password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: _hidePassword ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
          validator: (v) => v == null || v.isEmpty ? 'Enter your password' : null),
        Align(alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('forgot-password'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen())),
            child: const Text('Forgot password?'))),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _loading ? null : _submit,
          style: _primaryButtonStyle,
          child: _loading
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Sign in')),
        const SizedBox(height: 22),
        Center(child: Wrap(alignment: WrapAlignment.center, children: [
          const Text("Don't have an account? ", style: TextStyle(color: _muted)),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const CreateAccountScreen())),
            child: const Text('Create one')),
        ])),
        const SizedBox(height: 18),
      ]),
    ),
  );
}

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() => _loading = true);
    try {
      final phone = _normalisePhone(_phone.text);
      final result = await Supabase.instance.client.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        emailRedirectTo: _authRedirect,
        data: {
          'full_name': _name.text.trim(),
          'username': _username.text.trim(),
          if (phone != null) 'phone_number': phone,
        },
      );
      if (result.session != null && result.user != null) {
        await _ensureLinkoraProfile(result.user!, phone: phone);
      }
      if (!mounted) return;
      final hasSession = result.session != null;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(hasSession ? 'Account created' : 'Check your email'),
          content: Text(hasSession
            ? 'Your Linkora account is ready. You can start using the app.'
            : 'Your account request was received. Open the verification link sent to your email, then return to Linkora and sign in.'),
          actions: [TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (!hasSession && mounted) Navigator.of(context).pop();
            },
            child: Text(hasSession ? 'Continue' : 'Back to sign in'))],
        ),
      );
    } on AuthException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } catch (_) {
      if (mounted) _showMessage(context, 'Unable to create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose(); _username.dispose(); _email.dispose(); _phone.dispose();
    _password.dispose(); _confirmPassword.dispose(); super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
    showBackButton: true,
    child: Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 24),
        const _BrandMark(size: 54),
        const SizedBox(height: 24),
        const Text('Create your account', style: TextStyle(color: _navy,
          fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
        const SizedBox(height: 8),
        const Text('Set up your Linkora identity to connect with people.',
          style: TextStyle(color: _muted, height: 1.5)),
        const SizedBox(height: 22),
        const _FieldLabel('Full name'),
        TextFormField(key: const Key('signup-name'), controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: 'Enter your full name',
            prefixIcon: Icon(Icons.badge_outlined)),
          validator: (v) => v == null || v.trim().length < 2 ? 'Enter your name' : null),
        const SizedBox(height: 14),
        const _FieldLabel('Username'),
        TextFormField(key: const Key('signup-username'), controller: _username,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: 'Choose a username',
            prefixIcon: Icon(Icons.alternate_email_rounded)),
          validator: (v) {
            final name = v?.trim() ?? '';
            if (name.length < 3 || name.length > 24) return 'Use 3 to 24 characters';
            if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(name)) return 'Use letters, numbers, . or _';
            return null;
          }),
        const SizedBox(height: 14),
        const _FieldLabel('Email address'),
        TextFormField(key: const Key('signup-contact'), controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(hintText: 'Enter your email address',
            prefixIcon: Icon(Icons.mail_outline_rounded)),
          validator: _validateEmail),
        const SizedBox(height: 14),
        const _FieldLabel('Phone number (optional)'),
        TextFormField(key: const Key('signup-phone'), controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: '+234 800 000 0000',
            helperText: 'Your WhatsApp number, including country code (optional).',
            prefixIcon: Icon(Icons.phone_outlined)),
          validator: _validatePhone),
        const SizedBox(height: 14),
        const _FieldLabel('Password'),
        TextFormField(key: const Key('signup-password'), controller: _password,
          obscureText: _hidePassword,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(hintText: 'Create a password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: _hidePassword ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
          validator: _validatePassword),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('At least 8 characters, with a letter and a number.',
            style: TextStyle(color: _muted, fontSize: 11)),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Confirm password'),
        TextFormField(key: const Key('signup-confirm-password'),
          controller: _confirmPassword, obscureText: _hideConfirm,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(hintText: 'Enter your password again',
            prefixIcon: const Icon(Icons.lock_reset_rounded),
            suffixIcon: IconButton(
              tooltip: _hideConfirm ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
              icon: Icon(_hideConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
          validator: (v) => _validateConfirmPassword(v, _password.text)),
        const SizedBox(height: 22),
        FilledButton(onPressed: _loading ? null : _submit, style: _primaryButtonStyle,
          child: _loading
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Create account')),
        const SizedBox(height: 14),
        const Text('By creating an account, you agree to use Linkora responsibly.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
        const SizedBox(height: 24),
      ]),
    ),
  );
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  Future<void> _send() async {
    if (_validateEmail(_email.text) != null || _loading) {
      _showMessage(context, 'Enter a valid email address.');
      return;
    }
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        _email.text.trim(), redirectTo: _authRedirect);
      if (mounted) setState(() => _sent = true);
    } on AuthException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } catch (_) {
      if (mounted) _showMessage(context, 'Unable to send the reset email. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _email.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AuthFrame(
    showBackButton: true,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 34),
      const _BrandMark(size: 54),
      const SizedBox(height: 28),
      const Text('Reset your password', style: TextStyle(color: _navy,
        fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Text(_sent
        ? 'If an account exists for this email, a password reset link has been sent. Check your inbox and spam folder.'
        : 'Enter the email address linked to your Linkora account. We will send you a secure reset link.',
        style: const TextStyle(color: _muted, height: 1.5)),
      if (!_sent) ...[
        const SizedBox(height: 26),
        const _FieldLabel('Email address'),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'Enter your email address',
            prefixIcon: Icon(Icons.mail_outline_rounded))),
        const SizedBox(height: 20),
        FilledButton(onPressed: _loading ? null : _send, style: _primaryButtonStyle,
          child: _loading
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Send reset link')),
      ] else ...[
        const SizedBox(height: 22),
        OutlinedButton(onPressed: () => setState(() => _sent = false),
          style: _secondaryButtonStyle, child: const Text('Try another email')),
      ],
    ]),
  );
}

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key});
  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _hide = true;

  Future<void> _save() async {
    if (_password.text.length < 8) {
      _showMessage(context, 'Use at least 8 characters.'); return;
    }
    if (_password.text != _confirm.text) {
      _showMessage(context, 'Passwords do not match.'); return;
    }
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _password.text));
      if (mounted) _showMessage(context, 'Password updated successfully.');
    } on AuthException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } catch (_) {
      if (mounted) _showMessage(context, 'Unable to update your password. Request a new reset link.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _password.dispose(); _confirm.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AuthFrame(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 34),
      const _BrandMark(size: 54),
      const SizedBox(height: 28),
      const Text('Choose a new password', style: TextStyle(color: _navy,
        fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      const Text('Create a new password for your Linkora account.',
        style: TextStyle(color: _muted, height: 1.5)),
      const SizedBox(height: 24),
      const _FieldLabel('New password'),
      TextField(controller: _password, obscureText: _hide,
        decoration: InputDecoration(hintText: 'At least 8 characters',
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(onPressed: () => setState(() => _hide = !_hide),
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
      const SizedBox(height: 14),
      const _FieldLabel('Confirm new password'),
      TextField(controller: _confirm, obscureText: _hide,
        decoration: const InputDecoration(hintText: 'Enter the new password again',
          prefixIcon: Icon(Icons.lock_reset_rounded))),
      const SizedBox(height: 22),
      FilledButton(onPressed: _loading ? null : _save, style: _primaryButtonStyle,
        child: _loading
          ? const SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Text('Update password')),
    ]),
  );
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({required this.child, this.showBackButton = false, super.key});
  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(builder: (context, constraints) => Stack(children: [
        Align(alignment: Alignment.topCenter,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26), child: child)))))),
        if (showBackButton) Positioned(top: 4, left: 12,
          child: IconButton(tooltip: 'Back', onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy))),
      ])),
    ),
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(width: size, height: size,
    decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(size * .29)),
    child: Icon(Icons.forum_rounded, color: Colors.white, size: size * .48));
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: const TextStyle(color: _navy,
      fontSize: 12, fontWeight: FontWeight.w700)));
}

const _primaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  backgroundColor: WidgetStatePropertyAll(_navy),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
  shape: WidgetStatePropertyAll(RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)))),
);
const _secondaryButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(52)),
  foregroundColor: WidgetStatePropertyAll(_navy),
  side: WidgetStatePropertyAll(BorderSide(color: Color(0xFFD9DFE9))),
  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
  shape: WidgetStatePropertyAll(RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)))),
);

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
    ? null : 'Enter a valid email address';
}

String? _validatePassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) return 'Use at least 8 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
      !RegExp(r'[0-9]').hasMatch(password)) {
    return 'Include at least one letter and one number';
  }
  return null;
}

String? _validateConfirmPassword(String? value, String password) {
  if (value == null || value.isEmpty) return 'Confirm your password';
  if (value != password) return 'Passwords do not match';
  return null;
}

String? _validatePhone(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) return null;
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length < 10 || digits.length > 15) return 'Enter a valid phone number with country code';
  return null;
}

String? _normalisePhone(String value) {
  final raw = value.trim();
  if (raw.isEmpty) return null;
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (raw.startsWith('+')) return '+$digits';
  if (digits.startsWith('0') && digits.length == 11) return '+234${digits.substring(1)}';
  if (digits.startsWith('234')) return '+$digits';
  return '+$digits';
}

Future<void> _ensureLinkoraProfile(User user, {String? phone}) async {
  final client = Supabase.instance.client;
  final existing = await client.from('profiles').select('id')
    .eq('id', user.id).maybeSingle();
  final metadata = user.userMetadata ?? <String, dynamic>{};
  final emailName = (user.email ?? 'member').split('@').first;
  final profilePhone = phone ?? metadata['phone_number'] as String?;
  if (existing == null) {
    await client.from('profiles').insert({
      'id': user.id,
      'username': metadata['username'] ?? ('user_' + user.id.substring(0, 8)),
      'full_name': metadata['full_name'] ?? emailName,
      if (profilePhone != null) 'phone_number': profilePhone,
    });
  } else if (profilePhone != null) {
    await client.from('profiles').update({'phone_number': profilePhone}).eq('id', user.id);
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message), behavior: SnackBarBehavior.floating));
}

import 'package:material_ui/material_ui.dart';

import '../../core/services/app_scope.dart';
import '../../core/services/firebase_email_auth_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/validators.dart';
import 'settings_widgets.dart';

class PersonalProfileScreen extends StatefulWidget {
  const PersonalProfileScreen({super.key, this.authService});
  final FirebaseEmailAuthService? authService;
  @override
  State<PersonalProfileScreen> createState() => _PersonalProfileScreenState();
}

class _PersonalProfileScreenState extends State<PersonalProfileScreen> {
  late final _auth = widget.authService ?? FirebaseEmailAuthService();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;
  bool _loaded = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final p = ProfileScope.of(context).profile;
    _name.text = p.name;
    _phone.text = p.phone;
    _photo = p.photoData;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final controller = ProfileScope.of(context);
    final name = _name.text.trim();
    setState(() => _saving = true);
    try {
      await controller.save(controller.profile.copyWith(name: name, phone: _phone.text.trim(), photoData: _photo));
      try {
        await _auth.updateDisplayName(name);
      } catch (_) {
        // Offline: the name is saved here and is what the app displays.
      }
      if (!mounted) return;
      showNote(context, 'Profile saved');
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showNote(context, 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _open(_AccountDialog dialog) async {
    if (_auth.isGoogleOnly) {
      showNote(context, 'You log in with Google, so manage your email and password in your Google account.');
      return;
    }
    final message = await showDialog<String>(context: context, builder: (_) => dialog);
    if (message != null && mounted) showNote(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final email = ProfileScope.of(context).profile.email;
    const gap = SizedBox(height: 14);
    return SettingsPage(title: 'Personal profile', children: [
      Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PhotoEditor(data: _photo, icon: Icons.person_outline_rounded, circle: true, onChanged: (v) => setState(() => _photo = v)),
          gap,
          TextFormField(
            key: const Key('personalNameField'),
            controller: _name,
            decoration: const InputDecoration(label: TrLabel('Full Name'), prefixIcon: Icon(Icons.person_outline_rounded)),
            validator: (v) {
              final error = Validators.name(v);
              return error == null ? null : tr(context, error);
            },
          ),
          gap,
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone, textDirection: TextDirection.ltr,
            decoration: const InputDecoration(label: TrLabel('Phone'), prefixIcon: Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 20),
          FilledButton(key: const Key('savePersonal'), onPressed: _saving ? null : _save, child: const TrText('Save')),
        ]),
      ),
      const SettingsHeading('Account'),
      SettingsCard(children: [
        ListTile(
          leading: const Icon(Icons.email_outlined),
          title: const TrText('Email Address'),
          subtitle: Text(ltr(email)),
          trailing: const Icon(Icons.edit_outlined, size: 18),
          onTap: () => _open(_AccountDialog(auth: _auth, changesEmail: true)),
        ),
        ListTile(
          key: const Key('changePassword'),
          leading: const Icon(Icons.lock_outline_rounded),
          title: const TrText('Change password'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(_AccountDialog(auth: _auth, changesEmail: false)),
        ),
      ]),
    ]);
  }
}

/// Changes the login email or password after confirming the current password.
/// Pops with a message to show on success.
class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.auth, required this.changesEmail});
  final FirebaseEmailAuthService auth;
  final bool changesEmail;
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _value = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _value.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (widget.changesEmail) {
        await widget.auth.requestEmailChange(currentPassword: _current.text, newEmail: _value.text);
      } else {
        await widget.auth.changePassword(currentPassword: _current.text, newPassword: _value.text);
      }
      if (!mounted) return;
      Navigator.of(context).pop(widget.changesEmail ? 'Open the link sent to your new email to finish the change.' : 'Password changed');
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = FirebaseEmailAuthService.messageForError(e);
        });
      }
    }
  }

  Widget _field(String key, TextEditingController controller, String label, String? Function(String?) validator, {bool secret = true}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          key: Key(key),
          controller: controller,
          obscureText: secret,
          textDirection: TextDirection.ltr,
          keyboardType: secret ? null : TextInputType.emailAddress,
          decoration: InputDecoration(label: TrLabel(label), errorMaxLines: 2),
          validator: (v) {
            final error = validator(v);
            return error == null ? null : tr(context, error);
          },
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: TrText(widget.changesEmail ? 'Change email' : 'Change password'),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 6),
              _field('currentPassword', _current, 'Current password', (v) => (v ?? '').isEmpty ? 'Password is required.' : null),
              if (widget.changesEmail)
                _field('newEmail', _value, 'New email', Validators.email, secret: false)
              else ...[
                _field('newPassword', _value, 'New password', Validators.password),
                _field('confirmPassword', _confirm, 'Confirm Password', (v) => Validators.confirmPassword(v, _value.text)),
              ],
              if (_error != null) TrText(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const TrText('Cancel')),
          FilledButton(key: const Key('submitAccount'), onPressed: _busy ? null : _submit, child: const TrText('Save')),
        ],
      );
}

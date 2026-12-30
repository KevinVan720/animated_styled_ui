import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

class InviteForm extends StatefulWidget {
  const InviteForm({super.key, required this.invite});

  /// Sends the invitation. This is null if it worked, and says what is wrong
  /// with the email if it didn't.
  final Future<String?> Function(String email, String role) invite;

  @override
  State<InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends State<InviteForm> {
  final form = GlobalKey<RawFormState>();
  String email = '', role = '';
  bool isSending = false;
  String? emailError;

  Future<void> _send() async {
    // The enter key can send it, too.
    if (isSending) return;
    setState(() => isSending = true);
    final error = await widget.invite(email, role);
    if (!mounted) return;
    setState(() {
      isSending = false;
      emailError = error;
    });
    if (error != null) {
      // Now, the validator of the email says what is wrong. So the form shows
      // it, and goes there.
      form.currentState!.submit();
      return;
    }
    showStyledToast(
      context: context,
      message: '$email gets an invitation.',
      tone: StyledTone.success,
    );
  }

  @override
  Widget build(BuildContext context) => RawForm(
    key: form,
    onSubmitted: _send,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        StyledTextField(
          labelText: 'Email',
          hintText: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          // The answer is about what was sent, so nobody changes that until then.
          readOnly: isSending,
          onChanged: (_) => emailError = null,
          validator: (email) =>
              email!.contains('@') ? emailError : 'An email has an @ in it.',
          onSaved: (email) => this.email = email!.trim(),
        ),
        RawFormField<String>(
          validator: (role) => role == null ? 'Please choose one.' : null,
          onSaved: (role) => this.role = role!,
          builder: (field) => StyledSelect(
            labelText: 'What they can do',
            hintText: 'Choose one',
            options: const {'read': 'Only look', 'write': 'Add expenses'},
            value: field.value,
            onChanged: field.didChange,
            errorText: field.errorText,
          ),
        ),
        RawFormField<bool>(
          initialValue: false,
          validator: (isSure) => isSure! ? null : 'Please check this first.',
          builder: (field) => StyledField(
            errorText: field.errorText,
            child: StyledCheckbox(
              value: field.value,
              onChanged: field.didChange,
              label: const Text('They know that I invite them'),
            ),
          ),
        ),
        StyledButton(
          busy: isSending,
          onPressed: () => form.currentState!.submit(),
          child: const Text('Invite'),
        ),
      ],
    ),
  );
}

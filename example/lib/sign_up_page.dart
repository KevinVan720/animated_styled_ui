import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'section.dart';

/// A form that shows what is missing.
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _form = GlobalKey<RawFormState>();
  // With these, the form can go to something that isn't a text field.
  final _country = FocusNode(), _terms = FocusNode();
  bool _isHidden = true, _isSending = false;

  @override
  void dispose() {
    _country.dispose();
    _terms.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _isSending = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _isSending = false);
    _form.currentState!.reset();
    showStyledToast(
      context: context,
      title: 'Welcome!',
      message: 'This is only an example, so nothing was sent.',
    );
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      // So everything can be scrolled to a place above the keyboard.
      padding: const EdgeInsets.all(20).add(MediaQuery.viewInsetsOf(context)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        // It goes to the first field with an error, and says how many there
        // are. A Form of Flutter works, too.
        child: RawForm(
          key: _form,
          onSubmitted: _send,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              const Heading('Create an account', size: 24),
              StyledTextField(
                labelText: 'Email',
                hintText: 'you@example.com',
                isRequired: true,
                enabled: !_isSending,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: (email) =>
                    email!.contains('@') ? null : 'Please enter your email.',
              ),
              StyledTextField(
                labelText: 'Password',
                helperText: 'At least 8 characters.',
                isRequired: true,
                enabled: !_isSending,
                obscureText: _isHidden,
                autofillHints: const [AutofillHints.newPassword],
                trailing: StyledButton.plain(
                  onPressed: () => setState(() => _isHidden = !_isHidden),
                  semanticLabel: _isHidden
                      ? 'Show the password'
                      : 'Hide the password',
                  style: const Style(padding: EdgeInsets.all(6)),
                  child: Icon(
                    _isHidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                ),
                validator: (password) => password!.length < 8
                    ? 'It needs at least 8 characters.'
                    : null,
              ),
              RawFormField<String>(
                focusNode: _country,
                validator: (country) =>
                    country == null ? 'Please choose one.' : null,
                builder: (field) => StyledSelect(
                  focusNode: _country,
                  labelText: 'Country',
                  hintText: 'Choose one',
                  isRequired: true,
                  options: const {
                    'br': 'Brazil',
                    'de': 'Germany',
                    'jp': 'Japan',
                    'us': 'United States',
                  },
                  value: field.value,
                  onChanged: _isSending ? null : field.didChange,
                  errorText: field.errorText,
                ),
              ),
              RawFormField<bool>(
                focusNode: _terms,
                initialValue: false,
                validator: (isAccepted) =>
                    isAccepted! ? null : 'Please accept the terms.',
                builder: (field) => StyledField(
                  errorText: field.errorText,
                  child: StyledCheckbox(
                    focusNode: _terms,
                    value: field.value,
                    onChanged: _isSending ? null : field.didChange,
                    label: const Text('I accept the terms'),
                  ),
                ),
              ),
              Builder(
                builder: (context) => StyledButton(
                  onPressed: _isSending
                      ? null
                      : () => _form.currentState!.submit(),
                  child: Text(_isSending ? 'One moment …' : 'Sign up'),
                ),
              ),
              // It is always there, so that nothing moves when it appears.
              StyledContainer(
                hidden: !_isSending,
                style: const Style(hidden: Style(opacity: 0)),
                child: const StyledProgressBar(
                  value: null,
                  semanticLabel: 'Sending',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

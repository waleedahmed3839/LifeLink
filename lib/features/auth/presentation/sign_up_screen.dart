import 'package:flutter/material.dart';

import 'entry/account_form.dart';

/// Only a standard user account can be created here.
class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) => const AccountForm(register: true);
}

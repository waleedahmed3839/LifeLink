import 'package:flutter/material.dart';

import '../../../../core/brand/brand.dart';

/// Visible labels remain above their inputs when the user starts typing.
class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.compact,
    required this.hint,
    required this.controller,
    required this.enabled,
    required this.validate,
    required this.autofillHint,
    this.onDone,
  });

  final String label;
  final bool compact;
  final String hint;
  final TextEditingController controller;
  final bool enabled;
  final FormFieldValidator<String> validate;
  final String autofillHint;
  final VoidCallback? onDone;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final name = widget.autofillHint == AutofillHints.name;
    final email = widget.autofillHint == AutofillHints.email;
    final password = !name && !email;
    final icon = name
        ? Icons.person_outline_rounded
        : email
        ? Icons.mail_outline_rounded
        : Icons.lock_outline_rounded;

    OutlineInputBorder border(Color color, [double width = 1.25]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: type(17, color: context.ink, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: widget.controller,
            enabled: widget.enabled,
            validator: widget.validate,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textCapitalization: name
                ? TextCapitalization.words
                : TextCapitalization.none,
            keyboardType: email
                ? TextInputType.emailAddress
                : TextInputType.text,
            textInputAction: widget.onDone == null
                ? TextInputAction.next
                : TextInputAction.done,
            autofillHints: [widget.autofillHint],
            onFieldSubmitted: widget.onDone == null
                ? null
                : (_) => widget.onDone!(),
            autocorrect: false,
            enableSuggestions: !password,
            obscureText: password && _hidden,
            style: type(17, color: context.ink),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.cardFill,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                vertical: widget.compact ? 14 : 17,
                horizontal: 14,
              ),
              hintText: widget.hint,
              hintStyle: type(17, color: context.secondaryInk, tracking: -.3),
              errorMaxLines: 3,
              enabledBorder: border(
                context.dim ? const Color(0xffa3bbd3) : const Color(0xff86a6c7),
              ),
              focusedBorder: border(
                context.dim ? const Color(0xffd6eafe) : const Color(0xff284b78),
                1.8,
              ),
              disabledBorder: border(context.edge),
              errorBorder: border(context.linkColor),
              focusedErrorBorder: border(context.linkColor, 1.8),
              prefixIcon: Icon(icon, color: context.ink, size: 23),
              suffixIcon: password
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: widget.enabled
                          ? () => setState(() => _hidden = !_hidden)
                          : null,
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: context.ink,
                        size: 22,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

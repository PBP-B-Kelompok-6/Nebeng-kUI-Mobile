import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';

/// Kerangka dialog yang konsisten untuk form profil, kendaraan, dan reward.
class ProfileDialogFrame extends StatelessWidget {
  const ProfileDialogFrame({
    super.key,
    required this.title,
    required this.child,
    required this.actions,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: ProfileColors.text,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: ProfileColors.textMuted,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Flexible(child: SingleChildScrollView(child: child)),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

ButtonStyle profilePrimaryButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: ProfileColors.primary,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

ButtonStyle profileSecondaryButtonStyle() {
  return OutlinedButton.styleFrom(
    foregroundColor: ProfileColors.primary,
    side: const BorderSide(color: ProfileColors.primaryBorder),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

InputDecoration profileInputDecoration(String label, {String? hint}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: ProfileColors.primarySoft.withValues(alpha: 0.55),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(Colors.transparent),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(ProfileColors.primary),
    errorBorder: border(ProfileColors.danger),
    focusedErrorBorder: border(ProfileColors.danger),
    labelStyle: const TextStyle(color: ProfileColors.textMuted, fontSize: 13),
  );
}

/// Pesan error umum di dalam dialog.
class ProfileFormError extends StatelessWidget {
  const ProfileFormError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ProfileColors.dangerSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: ProfileColors.danger,
          fontSize: 12.5,
          height: 1.4,
        ),
      ),
    );
  }
}

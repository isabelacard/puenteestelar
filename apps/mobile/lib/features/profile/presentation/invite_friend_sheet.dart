import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';

Future<void> showInviteFriendSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _InviteFriendSheet(),
  );
}

class _InviteFriendSheet extends ConsumerStatefulWidget {
  const _InviteFriendSheet();

  @override
  ConsumerState<_InviteFriendSheet> createState() => _InviteFriendSheetState();
}

class _InviteFriendSheetState extends ConsumerState<_InviteFriendSheet> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Ingresa un correo válido para tu invitado.');
      return;
    }

    setState(() {
      _isSending = true;
      _error = null;
    });

    try {
      final result = await ref.read(authProvider.notifier).sendInvitation(
            email: email,
            recipientName: _nameCtrl.text.trim(),
            personalMessage: _messageCtrl.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      final remainingText = result != null
          ? ' (${result.remainingToday} invitaciones disponibles hoy)'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${result?.message ?? '¡Invitación enviada!'}$remainingText',
          ),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = 'No pudimos enviar la invitación. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.inkNavy, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.inkNavy,
                  offset: Offset(0, 6),
                  blurRadius: 0,
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.brandCyan.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.brandCyanShadow,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.mail_outline_rounded,
                          color: AppColors.inkNavy,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Invitar a Puente Estelar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.headingMedium(
                                color: AppColors.inkNavy,
                                fontSize: 19,
                              ),
                            ),
                            Text(
                              'Envía una invitación cósmica por correo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                color: AppColors.textSoft,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _isSending
                            ? null
                            : () {
                                AppHaptics.buttonTap();
                                Navigator.of(context).pop();
                              },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.inkNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PuenteTextField(
                    controller: _emailCtrl,
                    icon: Icons.alternate_email_rounded,
                    hintText: 'Correo del invitado *',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  PuenteTextField(
                    controller: _nameCtrl,
                    icon: Icons.person_outline_rounded,
                    hintText: 'Nombre (opcional)',
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.inkNavy, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.inkNavy,
                          offset: Offset(0, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: TextField(
                      controller: _messageCtrl,
                      maxLines: 3,
                      maxLength: 240,
                      style: AppTypography.inputText(
                        color: AppColors.inkNavy,
                        fontSize: 14.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Mensaje personal (opcional)',
                        hintStyle: AppTypography.inputText(
                          color: AppColors.textSoft,
                          fontSize: 14.5,
                        ),
                        border: InputBorder.none,
                        counterStyle: AppTypography.caption(
                          color: AppColors.textSoft,
                          fontSize: 11,
                        ),
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandPink.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.brandPink,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: AppTypography.caption(
                          color: AppColors.brandPinkDeepShadow,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PuenteButton(
                    label: 'Enviar invitación',
                    trailingIcon: Icons.send_rounded,
                    isLoading: _isSending,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

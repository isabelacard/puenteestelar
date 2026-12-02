import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/avatar_preview_card.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_icon_button.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../characters/domain/character_model.dart';
import '../../characters/presentation/customize_character_screen.dart';
import '../../characters/providers/team_provider.dart';

/// Screen 14 — Edit Profile (`Edit profile`, node 1401:13489).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _phoneCtrl;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final caregiver = ref.read(teamProvider).caregiver;
    _nameCtrl = TextEditingController(text: caregiver.name);
    _emailCtrl = TextEditingController(text: auth.email);
    _passwordCtrl = TextEditingController();
    _phoneCtrl = TextEditingController(text: auth.phone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final newPassword = _passwordCtrl.text;

    if (name.length < 2) {
      setState(() => _localError = 'El nombre debe tener al menos 2 caracteres.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _localError = 'Ingresa un correo electrónico válido.');
      return;
    }
    if (newPassword.isNotEmpty && newPassword.length < 6) {
      setState(
        () => _localError =
            'La nueva contraseña debe tener al menos 6 caracteres.',
      );
      return;
    }
    setState(() => _localError = null);

    final ok = await ref.read(authProvider.notifier).updateAccount(
          name: name,
          email: email,
          newPassword: newPassword.isEmpty ? null : newPassword,
          phone: _phoneCtrl.text.trim(),
        );
    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cambios guardados correctamente')),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    context.go('/');
  }

  void _openCharacterCustomizer(CharacterRole role) {
    ref.read(activeCustomizeRoleProvider.notifier).setRole(role);
    context.go('/customize');
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(teamProvider);
    final auth = ref.watch(authProvider);
    final errorText = _localError ?? auth.errorMessage;

    return CosmicScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  PuenteIconButton(
                    icon: Icons.close_rounded,
                    variant: PuenteIconButtonVariant.pink,
                    tooltip: 'Cerrar',
                    onPressed: () {
                      ref.read(authProvider.notifier).clearError();
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/profile');
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Editar Perfil',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.displayHero(fontSize: 28),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Two side-by-side character cards with pencil badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Center(
                      child: AvatarPreviewCard(
                        profile: team.caregiver,
                        badgeLabel: team.caregiver.name,
                        width: 156,
                        height: 142,
                        showEditBadge: true,
                        onTap: () =>
                            _openCharacterCustomizer(CharacterRole.caregiver),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Center(
                      child: AvatarPreviewCard(
                        profile: team.child,
                        badgeLabel: team.child.name,
                        width: 156,
                        height: 142,
                        showEditBadge: true,
                        onTap: () =>
                            _openCharacterCustomizer(CharacterRole.child),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Standalone Caregiver Name field
              PuenteTextField(
                controller: _nameCtrl,
                icon: Icons.person_outline_rounded,
                hintText: 'Nombre',
              ),
              const SizedBox(height: 20),

              // White account details card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.inkNavy,
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PuenteTextField(
                      controller: _emailCtrl,
                      icon: Icons.mail_outline_rounded,
                      hintText: 'Correo',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    PuenteTextField(
                      controller: _passwordCtrl,
                      icon: Icons.lock_outline_rounded,
                      hintText: 'Nueva contraseña (opcional)',
                      obscureText: true,
                    ),
                    const SizedBox(height: 12),
                    PuenteTextField(
                      controller: _phoneCtrl,
                      icon: Icons.phone_outlined,
                      hintText: 'Teléfono',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorText,
                        style: AppTypography.caption(
                          color: AppColors.brandPinkDeepShadow,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PuenteButton(
                      label: 'Guardar cambios',
                      isLoading: auth.isLoading,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: TextButton.icon(
                  onPressed: auth.isLoading
                      ? null
                      : () {
                          AppHaptics.buttonTap();
                          _logout();
                        },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.textLight,
                    size: 18,
                  ),
                  label: Text(
                    'Cerrar sesión',
                    style: AppTypography.bodyBold(
                      color: AppColors.textLight,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

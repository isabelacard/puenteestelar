import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/avatar_customizer_panel.dart';
import '../../../core/widgets/avatar_preview_card.dart';
import '../../../core/widgets/cosmic_background.dart';
import '../../../core/widgets/puente_button.dart';
import '../../../core/widgets/puente_step_indicator.dart';
import '../../../core/widgets/puente_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../characters/domain/character_model.dart';
import '../../characters/providers/team_provider.dart';
import '../../progress/providers/progress_provider.dart';

/// Screens 6 & 7 — Onboarding Character Setup (`Custom 1` & `Custom 2`).
class OnboardingCharacterScreen extends ConsumerStatefulWidget {
  const OnboardingCharacterScreen({
    super.key,
    required this.role,
  });

  final CharacterRole role;

  @override
  ConsumerState<OnboardingCharacterScreen> createState() =>
      _OnboardingCharacterScreenState();
}

class _OnboardingCharacterScreenState
    extends ConsumerState<OnboardingCharacterScreen> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    final initialName = ref.read(teamProvider).byRole(widget.role).name;
    _nameCtrl = TextEditingController(text: initialName);
  }

  @override
  void didUpdateWidget(covariant OnboardingCharacterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role != widget.role) {
      _nameCtrl.text = ref.read(teamProvider).byRole(widget.role).name;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    ref.read(teamProvider.notifier).updateName(widget.role, _nameCtrl.text);

    if (widget.role == CharacterRole.caregiver) {
      context.go('/onboarding/child');
    } else {
      final ok = await ref.read(authProvider.notifier).saveOnboardingTeam();
      if (!mounted) return;
      if (ok) {
        context.go('/home');
      } else {
        final msg = ref.read(authProvider).errorMessage ??
            'No pudimos guardar el perfil en el servidor.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(teamProvider);
    final auth = ref.watch(authProvider);
    final unlockedLevels =
        ref.watch(progressProvider).stats.totalCompletedLevels;
    final profile = team.byRole(widget.role);
    final isCaregiver = widget.role == CharacterRole.caregiver;

    return CosmicScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 32, 26, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PuenteStepIndicator(currentStep: isCaregiver ? 2 : 3),
              const SizedBox(height: 20),
              Text(
                '¿Quiénes\nViajarán?',
                textAlign: TextAlign.center,
                style: AppTypography.displayHero(fontSize: 34),
              ),
              const SizedBox(height: 18),
              AvatarPreviewCard(profile: profile),
              const SizedBox(height: 24),
              PuenteTextField(
                controller: _nameCtrl,
                icon: Icons.person_outline_rounded,
                hintText: isCaregiver ? 'Nombre del cuidador' : 'Nombre del niño',
                textInputAction: TextInputAction.done,
                onChanged: (value) =>
                    ref.read(teamProvider.notifier).updateName(widget.role, value),
              ),
              const SizedBox(height: 22),
              AvatarCustomizerPanel(
                profile: profile,
                unlockedLevels: unlockedLevels,
                onSelectCategory: (cat) => ref
                    .read(teamProvider.notifier)
                    .selectCategory(widget.role, cat),
                onSelectOption: (cat, opt) => ref
                    .read(teamProvider.notifier)
                    .selectOption(widget.role, cat, opt),
              ),
              const SizedBox(height: 26),
              PuenteButton(
                label: isCaregiver ? 'Siguiente' : '¡Listos para viajar!',
                trailingIcon: isCaregiver
                    ? Icons.arrow_forward_rounded
                    : Icons.check_rounded,
                isLoading: !isCaregiver && auth.isLoading,
                onPressed: _onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

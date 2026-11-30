import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/avatar_catalog.dart';
import '../domain/character_model.dart';

class TeamNotifier extends Notifier<TeamState> {
  @override
  TeamState build() => TeamState.initial();

  void hydrateFromServer({
    required String caregiverName,
    required Map<String, dynamic> caregiverConfig,
    required String childName,
    required Map<String, dynamic> childConfig,
  }) {
    state = TeamState(
      caregiver: CharacterProfile.fromConfigJson(
        role: CharacterRole.caregiver,
        name: caregiverName.trim().isEmpty ? 'Molly' : caregiverName.trim(),
        config: caregiverConfig,
      ),
      child: CharacterProfile.fromConfigJson(
        role: CharacterRole.child,
        name: childName.trim().isEmpty ? 'Daniel' : childName.trim(),
        config: childConfig,
      ),
    );
  }

  void reset() {
    state = TeamState.initial();
  }

  void updateName(CharacterRole role, String name) {
    final clean = name.trim();
    if (role == CharacterRole.caregiver) {
      state = state.copyWith(
        caregiver: state.caregiver.copyWith(
          name: clean.isEmpty ? 'Molly' : clean,
        ),
      );
    } else {
      state = state.copyWith(
        child: state.child.copyWith(
          name: clean.isEmpty ? 'Daniel' : clean,
        ),
      );
    }
  }

  void selectCategory(CharacterRole role, int categoryIndex) {
    final current = state.byRole(role);
    final updated = current.copyWith(selectedCategoryIndex: categoryIndex);
    _setProfile(role, updated);
  }

  void selectOption(CharacterRole role, int categoryIndex, int optionIndex) {
    final current = state.byRole(role);
    final updated = switch (categoryIndex) {
      0 => current.copyWith(
          selectedHairIndex: optionIndex < 0
              ? -1
              : (current.selectedHairIndex == optionIndex ? -1 : optionIndex),
        ),
      1 => current.copyWith(
          selectedBackHairIndex: optionIndex < 0
              ? -1
              : (current.selectedBackHairIndex == optionIndex
                  ? -1
                  : optionIndex),
        ),
      2 => current.copyWith(selectedHairColorIndex: optionIndex),
      3 => current.copyWith(selectedColorIndex: optionIndex),
      4 => current.copyWith(selectedEyesIndex: optionIndex),
      5 => current.copyWith(selectedMouthIndex: optionIndex),
      6 => current.copyWith(
          selectedOutfitIndex: optionIndex < 0
              ? -1
              : (current.selectedOutfitIndex == optionIndex ? -1 : optionIndex),
        ),
      7 => () {
          final nextBottom = optionIndex < 0
              ? -1
              : (current.selectedBottomIndex == optionIndex ? -1 : optionIndex);
          final wearingFullDress = current.selectedOutfitIndex >= 0 &&
              current.selectedOutfitIndex < AvatarCatalog.tops.length &&
              AvatarCatalog.tops[current.selectedOutfitIndex].isFullDress;
          return current.copyWith(
            selectedBottomIndex: nextBottom,
            selectedOutfitIndex:
                (nextBottom >= 0 && wearingFullDress) ? -1 : null,
          );
        }(),
      8 => current.copyWith(
          selectedShoesIndex: optionIndex < 0
              ? -1
              : (current.selectedShoesIndex == optionIndex ? -1 : optionIndex),
        ),
      9 => current.copyWith(
          selectedAccessoryIndex: optionIndex < 0
              ? -1
              : (current.selectedAccessoryIndex == optionIndex
                  ? -1
                  : optionIndex),
        ),
      _ => current,
    };
    _setProfile(role, updated);
  }

  void _setProfile(CharacterRole role, CharacterProfile updated) {
    if (role == CharacterRole.caregiver) {
      state = state.copyWith(caregiver: updated);
    } else {
      state = state.copyWith(child: updated);
    }
  }
}

final teamProvider = NotifierProvider<TeamNotifier, TeamState>(
  TeamNotifier.new,
);

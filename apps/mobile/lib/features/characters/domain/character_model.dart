import 'package:flutter/material.dart';

import 'avatar_catalog.dart';

enum CharacterRole { caregiver, child }

/// Exact 6 alien skin colors from Figma component `custom ok` (`1464:9017`).
abstract final class CharacterSkinPalette {
  static const List<Color> colors = [
    Color(0xFFC0FCFC), // 0: Cyan (Molly default)
    Color(0xFFFF65FC), // 1: Magenta pink
    Color(0xFFFFD45F), // 2: Yellow
    Color(0xFFBA65FF), // 3: Purple
    Color(0xFFBBFF77), // 4: Lime green
    Color(0xFFFF6565), // 5: Coral red (Daniel default)
  ];

  static Color colorAt(int index) {
    if (index < 0 || index >= colors.length) return colors[0];
    return colors[index];
  }
}

/// 9 cosmic + natural hair colors for front and back hair layers.
abstract final class CharacterHairPalette {
  static const List<Color> colors = [
    Color(0xFFBA65FF), // 0: Morado estelar (Molly default)
    Color(0xFF4D63D2), // 1: Azul cósmico (Daniel default)
    Color(0xFFFF65C3), // 2: Rosa galáctico
    Color(0xFFFFD45F), // 3: Rubio solar
    Color(0xFFFF7B47), // 4: Cobrizo / Naranja
    Color(0xFFFF5964), // 5: Rojo coral
    Color(0xFF9A5B3C), // 6: Castaño
    Color(0xFF23254A), // 7: Negro cósmico
    Color(0xFF4CE0B3), // 8: Menta estelar
  ];

  static Color colorAt(int index) {
    if (index < 0 || index >= colors.length) return colors[0];
    return colors[index];
  }
}

class CharacterProfile {
  const CharacterProfile({
    required this.role,
    required this.name,
    this.selectedCategoryIndex = 0,
    this.selectedHairIndex = 0,
    this.selectedBackHairIndex = 1,
    this.selectedHairColorIndex = 0,
    this.selectedColorIndex = 0,
    this.selectedOutfitIndex = -1,
    this.selectedBottomIndex = -1,
    this.selectedShoesIndex = -1,
    this.selectedAccessoryIndex = -1,
    this.selectedEyesIndex = 0,
    this.selectedMouthIndex = 0,
  });

  final CharacterRole role;
  final String name;
  final int selectedCategoryIndex;
  final int selectedHairIndex;
  final int selectedBackHairIndex;
  final int selectedHairColorIndex;
  final int selectedColorIndex;
  final int selectedOutfitIndex;
  final int selectedBottomIndex;
  final int selectedShoesIndex;
  final int selectedAccessoryIndex;
  final int selectedEyesIndex;
  final int selectedMouthIndex;

  Map<String, int> toConfigJson() => {
        'hair': selectedHairIndex,
        'backHair': selectedBackHairIndex,
        'hairColor': selectedHairColorIndex,
        'color': selectedColorIndex,
        'outfit': selectedOutfitIndex,
        'bottom': selectedBottomIndex,
        'shoes': selectedShoesIndex,
        'accessory': selectedAccessoryIndex,
        'eyes': selectedEyesIndex,
        'mouth': selectedMouthIndex,
      };

  static CharacterProfile fromConfigJson({
    required CharacterRole role,
    required String name,
    required Map<String, dynamic> config,
  }) {
    final isCaregiver = role == CharacterRole.caregiver;

    int readInt(String key, int fallback, {int min = 0, int max = 5}) {
      final raw = config[key];
      if (raw is int) return raw.clamp(min, max);
      if (raw is num) return raw.toInt().clamp(min, max);
      return fallback;
    }

    return CharacterProfile(
      role: role,
      name: name,
      selectedHairIndex: readInt(
        'hair',
        isCaregiver ? 0 : 3,
        min: -1,
        max: AvatarCatalog.frontHairs.length - 1,
      ),
      selectedBackHairIndex: readInt(
        'backHair',
        isCaregiver ? 1 : 4,
        min: -1,
        max: AvatarCatalog.backHairs.length - 1,
      ),
      selectedHairColorIndex: readInt(
        'hairColor',
        isCaregiver ? 0 : 1,
        min: 0,
        max: CharacterHairPalette.colors.length - 1,
      ),
      selectedColorIndex: readInt(
        'color',
        isCaregiver ? 0 : 5,
        min: 0,
        max: CharacterSkinPalette.colors.length - 1,
      ),
      selectedOutfitIndex: readInt(
        'outfit',
        -1,
        min: -1,
        max: AvatarCatalog.tops.length - 1,
      ),
      selectedBottomIndex: readInt(
        'bottom',
        -1,
        min: -1,
        max: AvatarCatalog.bottoms.length - 1,
      ),
      selectedShoesIndex: readInt(
        'shoes',
        -1,
        min: -1,
        max: AvatarCatalog.shoes.length - 1,
      ),
      selectedAccessoryIndex: readInt(
        'accessory',
        -1,
        min: -1,
        max: AvatarCatalog.accessories.length - 1,
      ),
      selectedEyesIndex: readInt(
        'eyes',
        0,
        min: 0,
        max: AvatarCatalog.eyes.length - 1,
      ),
      selectedMouthIndex: readInt(
        'mouth',
        0,
        min: 0,
        max: AvatarCatalog.mouths.length - 1,
      ),
    );
  }

  CharacterProfile copyWith({
    String? name,
    int? selectedCategoryIndex,
    int? selectedHairIndex,
    int? selectedBackHairIndex,
    int? selectedHairColorIndex,
    int? selectedColorIndex,
    int? selectedOutfitIndex,
    int? selectedBottomIndex,
    int? selectedShoesIndex,
    int? selectedAccessoryIndex,
    int? selectedEyesIndex,
    int? selectedMouthIndex,
  }) {
    return CharacterProfile(
      role: role,
      name: name ?? this.name,
      selectedCategoryIndex:
          selectedCategoryIndex ?? this.selectedCategoryIndex,
      selectedHairIndex: selectedHairIndex ?? this.selectedHairIndex,
      selectedBackHairIndex:
          selectedBackHairIndex ?? this.selectedBackHairIndex,
      selectedHairColorIndex:
          selectedHairColorIndex ?? this.selectedHairColorIndex,
      selectedColorIndex: selectedColorIndex ?? this.selectedColorIndex,
      selectedOutfitIndex: selectedOutfitIndex ?? this.selectedOutfitIndex,
      selectedBottomIndex: selectedBottomIndex ?? this.selectedBottomIndex,
      selectedShoesIndex: selectedShoesIndex ?? this.selectedShoesIndex,
      selectedAccessoryIndex:
          selectedAccessoryIndex ?? this.selectedAccessoryIndex,
      selectedEyesIndex: selectedEyesIndex ?? this.selectedEyesIndex,
      selectedMouthIndex: selectedMouthIndex ?? this.selectedMouthIndex,
    );
  }
}

class TeamState {
  const TeamState({
    required this.caregiver,
    required this.child,
  });

  final CharacterProfile caregiver;
  final CharacterProfile child;

  factory TeamState.initial() => const TeamState(
        caregiver: CharacterProfile(
          role: CharacterRole.caregiver,
          name: 'Molly',
          selectedHairIndex: 0,
          selectedBackHairIndex: 1,
          selectedHairColorIndex: 0,
          selectedColorIndex: 0,
          selectedOutfitIndex: -1,
          selectedEyesIndex: 0,
        ),
        child: CharacterProfile(
          role: CharacterRole.child,
          name: 'Daniel',
          selectedHairIndex: 3,
          selectedBackHairIndex: 4,
          selectedHairColorIndex: 1,
          selectedColorIndex: 5,
          selectedOutfitIndex: -1,
          selectedEyesIndex: 0,
        ),
      );

  CharacterProfile byRole(CharacterRole role) =>
      role == CharacterRole.caregiver ? caregiver : child;

  TeamState copyWith({
    CharacterProfile? caregiver,
    CharacterProfile? child,
  }) {
    return TeamState(
      caregiver: caregiver ?? this.caregiver,
      child: child ?? this.child,
    );
  }
}

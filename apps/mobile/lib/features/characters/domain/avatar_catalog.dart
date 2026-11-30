import 'dart:ui';

enum AvatarGenderStyle { female, male, unisex }

enum AvatarSlot {
  hair,
  backHair,
  eyes,
  mouth,
  top,
  bottom,
  shoes,
  accessory,
}

class AvatarItemSpec {
  const AvatarItemSpec({
    required this.index,
    required this.slot,
    required this.label,
    required this.assetPath,
    required this.genderStyle,
    this.requiredLevels = 0,
    this.accessoryOverlayPath,
    this.isFullDress = false,
    this.renderRect,
  });

  final int index;
  final AvatarSlot slot;
  final String label;
  final String assetPath;
  final String? accessoryOverlayPath;
  final AvatarGenderStyle genderStyle;
  final int requiredLevels;
  final bool isFullDress;
  final Rect? renderRect;
}

abstract final class AvatarCatalog {
  static const List<AvatarItemSpec> frontHairs = [
    // Base (3 femenino + 3 masculino)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.hair,
      label: 'Cortina suave',
      assetPath: 'assets/images/characters/hair_1.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.hair,
      label: 'Copete al viento',
      assetPath: 'assets/images/characters/hair_2.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.hair,
      label: 'Flequillo recto',
      assetPath: 'assets/images/characters/hair_3.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.hair,
      label: 'Puntas suaves',
      assetPath: 'assets/images/characters/hair_4.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.hair,
      label: 'Partido medio',
      assetPath: 'assets/images/characters/hair_5.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.hair,
      label: 'Tazón estelar',
      assetPath: 'assets/images/characters/hair_6.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    // Regalos por nivel (10 nuevos estilos)
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.hair,
      label: 'Flequillo lateral',
      assetPath: 'assets/images/characters/hair_7.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 1,
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.hair,
      label: 'Flequillo recto amplio',
      assetPath: 'assets/images/characters/hair_8.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 4,
    ),
    AvatarItemSpec(
      index: 8,
      slot: AvatarSlot.hair,
      label: 'Flequillo ligero',
      assetPath: 'assets/images/characters/hair_9.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 7,
    ),
    AvatarItemSpec(
      index: 9,
      slot: AvatarSlot.hair,
      label: 'Cortina ondulada',
      assetPath: 'assets/images/characters/hair_10.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 10,
    ),
    AvatarItemSpec(
      index: 10,
      slot: AvatarSlot.hair,
      label: 'Flequillo estrella',
      assetPath: 'assets/images/characters/hair_11.png',
      accessoryOverlayPath: 'assets/images/characters/hair_11_acc.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 13,
    ),
    AvatarItemSpec(
      index: 11,
      slot: AvatarSlot.hair,
      label: 'Puntas al lado',
      assetPath: 'assets/images/characters/hair_12.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 2,
    ),
    AvatarItemSpec(
      index: 12,
      slot: AvatarSlot.hair,
      label: 'Despeinado estelar',
      assetPath: 'assets/images/characters/hair_13.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 5,
    ),
    AvatarItemSpec(
      index: 13,
      slot: AvatarSlot.hair,
      label: 'Cortina masculina',
      assetPath: 'assets/images/characters/hair_14.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 8,
    ),
    AvatarItemSpec(
      index: 14,
      slot: AvatarSlot.hair,
      label: 'Mechón rebelde',
      assetPath: 'assets/images/characters/hair_15.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 11,
    ),
    AvatarItemSpec(
      index: 15,
      slot: AvatarSlot.hair,
      label: 'Largo partido',
      assetPath: 'assets/images/characters/hair_16.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 13,
    ),
  ];

  static const List<AvatarItemSpec> backHairs = [
    // Base (3 femenino + 3 masculino)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.backHair,
      label: 'Ondas largas',
      assetPath: 'assets/images/characters/back_hair_1.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.backHair,
      label: 'Melena corta',
      assetPath: 'assets/images/characters/back_hair_2.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.backHair,
      label: 'Liso largo',
      assetPath: 'assets/images/characters/back_hair_3.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.backHair,
      label: 'Spiky corto',
      assetPath: 'assets/images/characters/back_hair_4.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.backHair,
      label: 'Alborotado',
      assetPath: 'assets/images/characters/back_hair_5.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.backHair,
      label: 'Rizado suave',
      assetPath: 'assets/images/characters/back_hair_6.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    // Regalos por nivel (10 nuevos estilos)
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.backHair,
      label: 'Capas medias',
      assetPath: 'assets/images/characters/back_hair_7.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 2,
      renderRect: Rect.fromLTWH(-14, 12, 188, 158),
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.backHair,
      label: 'Rizos largos',
      assetPath: 'assets/images/characters/back_hair_8.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 6,
      renderRect: Rect.fromLTWH(-14, 12, 188, 158),
    ),
    AvatarItemSpec(
      index: 8,
      slot: AvatarSlot.backHair,
      label: 'Coletas estrella',
      assetPath: 'assets/images/characters/back_hair_9.png',
      accessoryOverlayPath: 'assets/images/characters/back_hair_9_acc.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 5,
      renderRect: Rect.fromLTWH(-16, 10, 192, 160),
    ),
    AvatarItemSpec(
      index: 9,
      slot: AvatarSlot.backHair,
      label: 'Moños espaciales',
      assetPath: 'assets/images/characters/back_hair_10.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 9,
      renderRect: Rect.fromLTWH(-12, 8, 184, 160),
    ),
    AvatarItemSpec(
      index: 10,
      slot: AvatarSlot.backHair,
      label: 'Coleta lateral',
      assetPath: 'assets/images/characters/back_hair_11.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 12,
      renderRect: Rect.fromLTWH(-14, 10, 188, 158),
    ),
    AvatarItemSpec(
      index: 11,
      slot: AvatarSlot.backHair,
      label: 'Ondulado con lazo',
      assetPath: 'assets/images/characters/back_hair_12.png',
      accessoryOverlayPath: 'assets/images/characters/back_hair_12_acc.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 15,
      renderRect: Rect.fromLTWH(-14, 4, 188, 162),
    ),
    AvatarItemSpec(
      index: 12,
      slot: AvatarSlot.backHair,
      label: 'Corte liso medio',
      assetPath: 'assets/images/characters/back_hair_13.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 3,
    ),
    AvatarItemSpec(
      index: 13,
      slot: AvatarSlot.backHair,
      label: 'Coleta baja',
      assetPath: 'assets/images/characters/back_hair_14.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 7,
    ),
    AvatarItemSpec(
      index: 14,
      slot: AvatarSlot.backHair,
      label: 'Corte clásico',
      assetPath: 'assets/images/characters/back_hair_15.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 10,
    ),
    AvatarItemSpec(
      index: 15,
      slot: AvatarSlot.backHair,
      label: 'Estilo lobo',
      assetPath: 'assets/images/characters/back_hair_16.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 14,
    ),
  ];

  static const List<AvatarItemSpec> eyes = [
    // Base (6 estilos)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.eyes,
      label: 'Estrella brillante',
      assetPath: 'assets/images/characters/eyes_1.png',
      genderStyle: AvatarGenderStyle.unisex,
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.eyes,
      label: 'Felices cerrados',
      assetPath: 'assets/images/characters/eyes_2.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.eyes,
      label: 'Dulces pestañas',
      assetPath: 'assets/images/characters/eyes_3.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.eyes,
      label: 'Brillo galáctico',
      assetPath: 'assets/images/characters/eyes_4.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.eyes,
      label: 'Mirada decidida',
      assetPath: 'assets/images/characters/eyes_5.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.eyes,
      label: 'Ojos estrellados',
      assetPath: 'assets/images/characters/eyes_6.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    // Regalos por nivel (5 nuevos estilos)
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.eyes,
      label: 'Ojos corazón',
      assetPath: 'assets/images/characters/eyes_7.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 1,
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.eyes,
      label: 'Pestañas amplias',
      assetPath: 'assets/images/characters/eyes_8.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 5,
    ),
    AvatarItemSpec(
      index: 8,
      slot: AvatarSlot.eyes,
      label: 'Guiño travieso',
      assetPath: 'assets/images/characters/eyes_9.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 8,
    ),
    AvatarItemSpec(
      index: 9,
      slot: AvatarSlot.eyes,
      label: 'Destello cósmico',
      assetPath: 'assets/images/characters/eyes_10.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 11,
    ),
    AvatarItemSpec(
      index: 10,
      slot: AvatarSlot.eyes,
      label: 'Mirada de lado',
      assetPath: 'assets/images/characters/eyes_11.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 14,
    ),
  ];

  static const List<AvatarItemSpec> mouths = [
    // Base (6 estilos: 3 dulces + 3 divertidos)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.mouth,
      label: 'Sonrisa clásica',
      assetPath: 'assets/images/characters/mouth_1.png',
      genderStyle: AvatarGenderStyle.unisex,
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.mouth,
      label: 'Gatito tierno',
      assetPath: 'assets/images/characters/mouth_2.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.mouth,
      label: 'Risa abierta',
      assetPath: 'assets/images/characters/mouth_3.png',
      genderStyle: AvatarGenderStyle.female,
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.mouth,
      label: 'Sonrisa grande',
      assetPath: 'assets/images/characters/mouth_4.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.mouth,
      label: 'Lengüita alegre',
      assetPath: 'assets/images/characters/mouth_5.png',
      genderStyle: AvatarGenderStyle.male,
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.mouth,
      label: 'Boca alegre',
      assetPath: 'assets/images/characters/mouth_6.png',
      genderStyle: AvatarGenderStyle.unisex,
    ),
    // Regalos por nivel (18 nuevos estilos)
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.mouth,
      label: 'Colmillo feliz',
      assetPath: 'assets/images/characters/mouth_7.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 1,
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.mouth,
      label: 'Gatito ancho',
      assetPath: 'assets/images/characters/mouth_8.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 2,
    ),
    AvatarItemSpec(
      index: 8,
      slot: AvatarSlot.mouth,
      label: 'Lengüita pícara',
      assetPath: 'assets/images/characters/mouth_9.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 3,
    ),
    AvatarItemSpec(
      index: 9,
      slot: AvatarSlot.mouth,
      label: 'Sorpresa',
      assetPath: 'assets/images/characters/mouth_10.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 3,
    ),
    AvatarItemSpec(
      index: 10,
      slot: AvatarSlot.mouth,
      label: 'Carcajada',
      assetPath: 'assets/images/characters/mouth_11.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 4,
    ),
    AvatarItemSpec(
      index: 11,
      slot: AvatarSlot.mouth,
      label: 'Traviesa',
      assetPath: 'assets/images/characters/mouth_12.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 6,
    ),
    AvatarItemSpec(
      index: 12,
      slot: AvatarSlot.mouth,
      label: 'Ondulada',
      assetPath: 'assets/images/characters/mouth_13.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 6,
    ),
    AvatarItemSpec(
      index: 13,
      slot: AvatarSlot.mouth,
      label: 'Besito',
      assetPath: 'assets/images/characters/mouth_14.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 8,
    ),
    AvatarItemSpec(
      index: 14,
      slot: AvatarSlot.mouth,
      label: 'Sonrisa radiante',
      assetPath: 'assets/images/characters/mouth_15.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 8,
    ),
    AvatarItemSpec(
      index: 15,
      slot: AvatarSlot.mouth,
      label: 'Puchero cómico',
      assetPath: 'assets/images/characters/mouth_16.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 9,
    ),
    AvatarItemSpec(
      index: 16,
      slot: AvatarSlot.mouth,
      label: 'Doble colmillo',
      assetPath: 'assets/images/characters/mouth_17.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 10,
    ),
    AvatarItemSpec(
      index: 17,
      slot: AvatarSlot.mouth,
      label: 'Sonrisita tierna',
      assetPath: 'assets/images/characters/mouth_18.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 11,
    ),
    AvatarItemSpec(
      index: 18,
      slot: AvatarSlot.mouth,
      label: 'Dientes estelares',
      assetPath: 'assets/images/characters/mouth_19.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 12,
    ),
    AvatarItemSpec(
      index: 19,
      slot: AvatarSlot.mouth,
      label: 'Curva serena',
      assetPath: 'assets/images/characters/mouth_20.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 12,
    ),
    AvatarItemSpec(
      index: 20,
      slot: AvatarSlot.mouth,
      label: 'Zigzag espacial',
      assetPath: 'assets/images/characters/mouth_21.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 13,
    ),
    AvatarItemSpec(
      index: 21,
      slot: AvatarSlot.mouth,
      label: 'Asombrado',
      assetPath: 'assets/images/characters/mouth_22.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 14,
    ),
    AvatarItemSpec(
      index: 22,
      slot: AvatarSlot.mouth,
      label: 'Risa corazón',
      assetPath: 'assets/images/characters/mouth_23.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 15,
    ),
    AvatarItemSpec(
      index: 23,
      slot: AvatarSlot.mouth,
      label: 'Media sonrisa',
      assetPath: 'assets/images/characters/mouth_24.png',
      genderStyle: AvatarGenderStyle.male,
      requiredLevels: 15,
    ),
  ];

  static const List<AvatarItemSpec> tops = [
    // Base (3 femenino + 3 masculino)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.top,
      label: 'Suéter estrella rosa',
      assetPath: 'assets/images/characters/top_1.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(44, 134, 72, 31),
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.top,
      label: 'Suéter corazón morado',
      assetPath: 'assets/images/characters/top_2.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(44, 134, 72, 31),
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.top,
      label: 'Blusa marinera',
      assetPath: 'assets/images/characters/outfit_6.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(49, 136, 62, 29),
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.top,
      label: 'Camiseta estrella',
      assetPath: 'assets/images/characters/outfit_5.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(45, 138, 70, 29),
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.top,
      label: 'Suéter a rayas',
      assetPath: 'assets/images/characters/top_3.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(44, 134, 72, 31),
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.top,
      label: 'Chaqueta estrella',
      assetPath: 'assets/images/characters/top_5.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(44, 135, 72, 30),
    ),
    // Regalos por nivel
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.top,
      label: 'Hoodie rosa',
      assetPath: 'assets/images/characters/top_4.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 3,
      renderRect: Rect.fromLTWH(45, 131, 70, 35),
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.top,
      label: 'Suéter gatito',
      assetPath: 'assets/images/characters/outfit_4.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 5,
      renderRect: Rect.fromLTWH(49, 136, 62, 29),
    ),
    AvatarItemSpec(
      index: 8,
      slot: AvatarSlot.top,
      label: 'Camisa corazón',
      assetPath: 'assets/images/characters/top_6.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 7,
      renderRect: Rect.fromLTWH(44, 134, 72, 31),
    ),
    AvatarItemSpec(
      index: 9,
      slot: AvatarSlot.top,
      label: 'Conjunto cárdigan',
      assetPath: 'assets/images/characters/outfit_2.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 10,
      isFullDress: true,
      renderRect: Rect.fromLTWH(49, 139, 62, 36),
    ),
    AvatarItemSpec(
      index: 10,
      slot: AvatarSlot.top,
      label: 'Vestido marinero',
      assetPath: 'assets/images/characters/outfit_3.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 15,
      isFullDress: true,
      renderRect: Rect.fromLTWH(49, 139, 62, 36),
    ),
  ];

  static const List<AvatarItemSpec> bottoms = [
    // Base (3 femenino + 3 masculino)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.bottom,
      label: 'Falda morada',
      assetPath: 'assets/images/characters/bottom_1.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(49, 151, 62, 24),
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.bottom,
      label: 'Short celeste',
      assetPath: 'assets/images/characters/bottom_3.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(51, 152, 58, 24),
    ),
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.bottom,
      label: 'Short corazón',
      assetPath: 'assets/images/characters/bottom_4.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(52, 151, 56, 25),
    ),
    AvatarItemSpec(
      index: 3,
      slot: AvatarSlot.bottom,
      label: 'Short azul oscuro',
      assetPath: 'assets/images/characters/bottom_5.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(50, 147, 60, 30),
    ),
    AvatarItemSpec(
      index: 4,
      slot: AvatarSlot.bottom,
      label: 'Short cargo',
      assetPath: 'assets/images/characters/bottom_6.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(51, 151, 58, 25),
    ),
    AvatarItemSpec(
      index: 5,
      slot: AvatarSlot.bottom,
      label: 'Short deportivo',
      assetPath: 'assets/images/characters/bottom_7.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(51, 148, 58, 28),
    ),
    // Regalos por nivel
    AvatarItemSpec(
      index: 6,
      slot: AvatarSlot.bottom,
      label: 'Falda rosa lazo',
      assetPath: 'assets/images/characters/bottom_2.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 4,
      renderRect: Rect.fromLTWH(50, 151, 60, 24),
    ),
    AvatarItemSpec(
      index: 7,
      slot: AvatarSlot.bottom,
      label: 'Falda corazón',
      assetPath: 'assets/images/characters/outfit_1.png',
      genderStyle: AvatarGenderStyle.female,
      requiredLevels: 9,
      renderRect: Rect.fromLTWH(52, 151, 56, 24),
    ),
  ];

  static const List<AvatarItemSpec> shoes = [
    // Base (1 femenino + 1 masculino)
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.shoes,
      label: 'Tenis rosa',
      assetPath: 'assets/images/characters/shoes_1.png',
      genderStyle: AvatarGenderStyle.female,
      renderRect: Rect.fromLTWH(61, 165, 38, 17),
    ),
    AvatarItemSpec(
      index: 1,
      slot: AvatarSlot.shoes,
      label: 'Tenis marino',
      assetPath: 'assets/images/characters/shoes_3.png',
      genderStyle: AvatarGenderStyle.male,
      renderRect: Rect.fromLTWH(61, 165, 38, 17),
    ),
    // Regalo por nivel
    AvatarItemSpec(
      index: 2,
      slot: AvatarSlot.shoes,
      label: 'Tenis morados',
      assetPath: 'assets/images/characters/shoes_2.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 2,
      renderRect: Rect.fromLTWH(61, 165, 38, 17),
    ),
  ];

  static const List<AvatarItemSpec> accessories = [
    AvatarItemSpec(
      index: 0,
      slot: AvatarSlot.accessory,
      label: 'Gorra estelar',
      assetPath: 'assets/images/characters/extra_1.png',
      genderStyle: AvatarGenderStyle.unisex,
      requiredLevels: 1,
      renderRect: Rect.fromLTWH(40, 12, 80, 50),
    ),
  ];

  static List<AvatarItemSpec> itemsForSlot(AvatarSlot slot) {
    return switch (slot) {
      AvatarSlot.hair => frontHairs,
      AvatarSlot.backHair => backHairs,
      AvatarSlot.eyes => eyes,
      AvatarSlot.mouth => mouths,
      AvatarSlot.top => tops,
      AvatarSlot.bottom => bottoms,
      AvatarSlot.shoes => shoes,
      AvatarSlot.accessory => accessories,
    };
  }

  static List<AvatarItemSpec> rewardsUnlockedAtLevel(int globalLevel) {
    if (globalLevel <= 0) return const [];
    return <AvatarItemSpec>[
      ...frontHairs,
      ...backHairs,
      ...eyes,
      ...mouths,
      ...tops,
      ...bottoms,
      ...shoes,
      ...accessories,
    ].where((item) => item.requiredLevels == globalLevel).toList();
  }

  static bool isUnlocked(AvatarItemSpec item, int totalCompletedLevels) {
    return totalCompletedLevels >= item.requiredLevels;
  }
}

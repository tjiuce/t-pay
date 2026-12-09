import 'package:flutter/material.dart';

/// Curated icon keys mapped to constant Material [IconData] values so
/// Flutter release builds can tree-shake icons safely.
class CategoryIcons {
  CategoryIcons._();

  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'category': Icons.category_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'directions_car': Icons.directions_car_rounded,
    'bolt': Icons.bolt_rounded,
    'medical_services': Icons.medical_services_rounded,
    'movie': Icons.movie_rounded,
    'home': Icons.home_rounded,
    'school': Icons.school_rounded,
    'flight': Icons.flight_rounded,
    'pets': Icons.pets_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'payments': Icons.payments_rounded,
  };

  static IconData resolve(String key) =>
      icons[key] ?? Icons.category_rounded;
}

/// Curated palette for category badges and chart slices.
class CategoryColors {
  CategoryColors._();

  static const List<int> palette = [
    0xFFF97316, // Orange
    0xFF38BDF8, // Sky
    0xFFEC4899, // Pink
    0xFF818CF8, // Indigo
    0xFF34D399, // Emerald
    0xFFFACC15, // Yellow
    0xFFA78BFA, // Violet
    0xFFF87171, // Red
    0xFF2DD4BF, // Teal
    0xFF94A3B8, // Slate
  ];
}

class CategoryModel {
  const CategoryModel({
    this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;
  final DateTime createdAt;

  IconData get icon => CategoryIcons.resolve(iconKey);
  Color get color => Color(colorValue);

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon_key': iconKey,
        'color_value': colorValue,
        'is_default': isDefault ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      iconKey: map['icon_key'] as String,
      colorValue: map['color_value'] as int,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}

import 'package:flutter/material.dart';

// Map icon keys to constant Material IconData so release tree-shaking works.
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

// Bright Plasma and Viridis colormap stops for badges and charts.
class CategoryColors {
  CategoryColors._();

  static const List<int> palette = [
    0xFFF89540, // Plasma orange
    0xFF21918C, // Viridis teal
    0xFFCC4778, // Plasma rose
    0xFF5EC962, // Viridis green
    0xFFF0F921, // Plasma yellow
    0xFF9C179E, // Plasma purple
    0xFF3B82F6, // Cobalt blue
    0xFFFDE725, // Viridis gold
    0xFFED7953, // Plasma coral
    0xFF35B779, // Viridis emerald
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

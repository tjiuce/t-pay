import 'package:flutter/material.dart';

import '../models/category_model.dart';
import 'surface_styles.dart';

class CategoryChipGrid extends StatelessWidget {
  const CategoryChipGrid({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelect,
    required this.onAddPressed,
    required this.onDeleteCategory,
    this.isEditMode = false,
  });

  final List<CategoryModel> categories;
  final int? selectedCategoryId;
  final ValueChanged<CategoryModel> onSelect;
  final VoidCallback onAddPressed;
  final ValueChanged<CategoryModel> onDeleteCategory;
  final bool isEditMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalItems = categories.length + 1;

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 3),
        itemCount: totalItems,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == categories.length) {
            return NeoSurface(
              borderRadius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              borderColor: const Color(0xFF5EC962).withValues(alpha: 0.5),
              onTap: onAddPressed,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: Color(0xFF5EC962),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Add',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5EC962),
                    ),
                  ),
                ],
              ),
            );
          }

          final cat = categories[index];
          final selected = cat.id == selectedCategoryId;
          final badgeColor = cat.color;

          return NeoSurface(
            selected: selected,
            borderRadius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            onTap: () => onSelect(cat),
            onLongPress: () => onDeleteCategory(cat),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: selected ? 0.2 : 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    cat.icon,
                    size: 13.5,
                    color: badgeColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  cat.name,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (isEditMode) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => onDeleteCategory(cat),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: selected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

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

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ...categories.map((cat) {
          final selected = cat.id == selectedCategoryId;
          final badgeColor = cat.color;

          return NeoSurface(
            selected: selected,
            borderRadius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            onTap: () => onSelect(cat),
            onLongPress: () => onDeleteCategory(cat),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: selected ? 0.16 : 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    cat.icon,
                    size: 13,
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
        }),
        NeoSurface(
          borderRadius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          onTap: onAddPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 18,
                color: theme.colorScheme.onSurface,
              ),
              const SizedBox(width: 6),
              Text(
                'Add',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

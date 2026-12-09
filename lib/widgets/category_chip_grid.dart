import 'package:flutter/material.dart';

import '../models/category_model.dart';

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

          return GestureDetector(
            onLongPress: () => onDeleteCategory(cat),
            child: InputChip(
              selected: selected,
              showCheckmark: false,
              avatar: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: selected ? 0.16 : 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  cat.icon,
                  size: 14,
                  color: badgeColor,
                ),
              ),
              label: Text(
                cat.name,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                ),
              ),
              selectedColor: Colors.white,
              backgroundColor: theme.colorScheme.surfaceContainerLow,
              side: BorderSide(
                color: selected
                    ? Colors.white
                    : theme.colorScheme.outlineVariant,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              deleteIcon: isEditMode
                  ? Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: selected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.error,
                    )
                  : null,
              onDeleted: isEditMode ? () => onDeleteCategory(cat) : null,
              onPressed: () => onSelect(cat),
            ),
          );
        }),
        ActionChip(
          avatar: Icon(
            Icons.add_rounded,
            size: 18,
            color: theme.colorScheme.onSurface,
          ),
          label: Text(
            'Add',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          backgroundColor: theme.colorScheme.surfaceContainerLow,
          side: BorderSide(
            color: theme.colorScheme.outline,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          onPressed: onAddPressed,
        ),
      ],
    );
  }
}

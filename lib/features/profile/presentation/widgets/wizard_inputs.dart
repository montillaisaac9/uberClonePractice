import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/profile_models.dart';

/// Dropdown selector for location data (countries, states).
class LocationDropdown extends StatelessWidget {
  /// Label for the dropdown
  final String label;
  
  /// Hint text
  final String hint;
  
  /// Currently selected item
  final LocationSelectorModel? selectedItem;
  
  /// Available items
  final List<LocationSelectorModel> items;
  
  /// Called when an item is selected
  final ValueChanged<LocationSelectorModel?> onChanged;
  
  /// Whether the dropdown is enabled
  final bool enabled;
  
  /// Error message
  final String? errorText;

  const LocationDropdown({
    super.key,
    required this.label,
    required this.hint,
    required this.selectedItem,
    required this.items,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<LocationSelectorModel>(
          initialValue: selectedItem,
          hint: Text(hint),
          isExpanded: true,
          decoration: InputDecoration(
            errorText: errorText,
            filled: true,
            fillColor: isDark ? AppColors.darkInput : AppColors.lightInput,
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(item.name),
            );
          }).toList(),
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

/// Gender selector using chips.
class GenderSelector extends StatelessWidget {
  /// Label for the selector
  final String label;
  
  /// Currently selected gender
  final Gender? selectedGender;
  
  /// Called when a gender is selected
  final ValueChanged<Gender?> onChanged;

  const GenderSelector({
    super.key,
    required this.label,
    required this.selectedGender,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: Gender.values.map((gender) {
            final isSelected = selectedGender == gender;
            
            return ChoiceChip(
              label: Text(gender.label),
              selected: isSelected,
              onSelected: (selected) {
                onChanged(selected ? gender : null);
              },
              selectedColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
              labelStyle: TextStyle(
                color: isSelected
                    ? (isDark ? AppColors.darkPrimaryForeground : AppColors.lightPrimaryForeground)
                    : (isDark ? AppColors.darkForeground : AppColors.lightForeground),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Date picker button.
class DatePickerField extends StatelessWidget {
  /// Label for the field
  final String label;
  
  /// Hint text
  final String hint;
  
  /// Currently selected date
  final DateTime? selectedDate;
  
  /// Called when a date is selected
  final ValueChanged<DateTime?> onChanged;
  
  /// First allowed date
  final DateTime? firstDate;
  
  /// Last allowed date
  final DateTime? lastDate;

  const DatePickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.selectedDate,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final displayText = selectedDate != null
        ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
        : hint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: selectedDate ?? DateTime(2000, 1, 1),
              firstDate: firstDate ?? DateTime(1920),
              lastDate: lastDate ?? DateTime.now(),
            );
            if (date != null) {
              onChanged(date);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkInput : AppColors.lightInput,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkInputBorder : AppColors.lightInputBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 20,
                  color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    displayText,
                    style: TextStyle(
                      color: selectedDate != null
                          ? (isDark ? AppColors.darkForeground : AppColors.lightForeground)
                          : (isDark ? AppColors.darkMuted : AppColors.lightMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

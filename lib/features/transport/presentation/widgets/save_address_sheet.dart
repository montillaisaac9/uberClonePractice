/// Save Address Bottom Sheet
/// 
/// A modal bottom sheet for saving a new address with category selection.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/location.dart';
import '../../domain/repositories/transport_repository.dart';
import '../providers/transport_provider.dart';

/// Extension to map SavedAddressType to Icons for UI
extension SavedAddressTypeIcon on SavedAddressType {
  IconData get icon {
    switch (this) {
      case SavedAddressType.home: return Icons.home_rounded;
      case SavedAddressType.work: return Icons.work_rounded;
      case SavedAddressType.school: return Icons.school_rounded;
      case SavedAddressType.university: return Icons.school_outlined;
      case SavedAddressType.gym: return Icons.fitness_center_rounded;
      case SavedAddressType.club: return Icons.nightlife_rounded;
      case SavedAddressType.supermarket: return Icons.shopping_cart_rounded;
      case SavedAddressType.vet: return Icons.pets_rounded;
      case SavedAddressType.park: return Icons.park_rounded;
      case SavedAddressType.restaurant: return Icons.restaurant_rounded;
      case SavedAddressType.pharmacy: return Icons.local_pharmacy_rounded;
      case SavedAddressType.hospital: return Icons.local_hospital_rounded;
      case SavedAddressType.other: return Icons.place_rounded;
    }
  }
}

/// Result from save address flow
class SaveAddressResult {
  final SavedAddressType type;
  final String? customName;
  final Location location;
  final String address;

  const SaveAddressResult({
    required this.type,
    this.customName,
    required this.location,
    required this.address,
  });

  String get displayName {
    if (type == SavedAddressType.other && customName != null && customName!.isNotEmpty) {
      return customName!;
    }
    return type.displayName.replaceAll('Otro', customName ?? 'Otro');
  }
}

/// Shows a save address bottom sheet
/// If existingAddress is provided, it will be in edit mode
Future<SaveAddressResult?> showSaveAddressSheet({
  required BuildContext context,
  required Location location,
  required String address,
  SavedAddress? existingAddress,
}) async {
  return showModalBottomSheet<SaveAddressResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _SaveAddressSheet(
      location: location,
      address: address,
      existingAddress: existingAddress,
    ),
  );
}

class _SaveAddressSheet extends ConsumerStatefulWidget {
  final Location location;
  final String address;
  final SavedAddress? existingAddress;

  const _SaveAddressSheet({
    required this.location,
    required this.address,
    this.existingAddress,
  });

  bool get isEditMode => existingAddress != null;

  @override
  ConsumerState<_SaveAddressSheet> createState() => _SaveAddressSheetState();
}

class _SaveAddressSheetState extends ConsumerState<_SaveAddressSheet> {
  SavedAddressType? _selectedType;
  final _customNameController = TextEditingController();
  final _customNameFocusNode = FocusNode();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize from existing address if editing
    if (widget.existingAddress != null) {
      _selectedType = widget.existingAddress!.type;
      if (widget.existingAddress!.type == SavedAddressType.other) {
        _customNameController.text = widget.existingAddress!.name;
      }
    }
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _customNameFocusNode.dispose();
    super.dispose();
  }

  bool get _canSave {
    if (_selectedType == null) return false;
    if (_selectedType == SavedAddressType.other) {
      return _customNameController.text.trim().isNotEmpty;
    }
    return true;
  }

  void _selectType(SavedAddressType type) {
    setState(() {
      _selectedType = type;
    });
    
    if (type == SavedAddressType.other) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _customNameFocusNode.requestFocus();
      });
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;

    setState(() => _isSaving = true);

    try {
      final result = SaveAddressResult(
        type: _selectedType!,
        customName: _selectedType == SavedAddressType.other
            ? _customNameController.text.trim()
            : null,
        location: widget.location,
        address: widget.address,
      );

      // Create or update the saved address
      final savedAddress = SavedAddress(
        id: widget.existingAddress?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: result.displayName,
        address: widget.address,
        location: widget.location,
        type: result.type,
      );

      bool success;
      if (widget.isEditMode) {
        // Update existing address
        success = await ref.read(transportProvider.notifier).updateSavedAddress(savedAddress);
      } else {
        // Save new address
        success = await ref.read(transportProvider.notifier).saveAddress(savedAddress);
      }

      if (!success) {
        throw Exception('Failed to save address');
      }

      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withAlpha(60),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Guardar dirección',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.address,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Scrollable content
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selecciona una categoría',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category Grid
                  Builder(
                    builder: (context) {
                      final savedAddresses = ref.watch(transportProvider).savedAddresses;
                      final availableTypes = SavedAddressType.values.where((type) {
                        if (type == SavedAddressType.other) return true;
                        
                        final isAlreadySaved = savedAddresses.any((addr) => addr.type == type);
                        
                        if (widget.isEditMode && widget.existingAddress?.type == type) {
                          return true;
                        }
                        
                        return !isAlreadySaved;
                      }).toList();

                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: availableTypes.map((type) {
                          final isSelected = _selectedType == type;
                          return _CategoryChip(
                            icon: type.icon,
                            label: type.displayName,
                            isSelected: isSelected,
                            onTap: () => _selectType(type),
                          );
                        }).toList(),
                      );
                    }
                  ),

                  // Custom name input (for "Other")
                  if (_selectedType == SavedAddressType.other)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: TextField(
                        controller: _customNameController,
                        focusNode: _customNameFocusNode,
                        onChanged: (_) => setState(() {}),
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Nombre personalizado',
                          hintText: 'Ej: Casa de mamá, etc...',
                          prefixIcon: const Icon(Icons.edit_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                  
                  // Confirm button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _canSave && !_isSaving ? _save : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Confirmar', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withAlpha(20)
              : theme.colorScheme.surfaceContainerHighest.withAlpha(50),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline.withAlpha(50),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withAlpha(150),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withAlpha(180),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Add Stops Step
/// 
/// Step for adding intermediate stops to the ride.
/// Supports up to 3 intermediate stops with drag-to-reorder.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/stop_point.dart';

/// Step for adding and managing intermediate stops
class AddStopsStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const AddStopsStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<AddStopsStep> createState() => _AddStopsStepState();
}

class _AddStopsStepState extends ConsumerState<AddStopsStep> {
  late List<StopPoint> _tempStops;
  final _maxIntermediateStops = 3;

  @override
  void initState() {
    super.initState();
    final currentRide = ref.read(transportProvider).currentRide;
    _tempStops = List.from(currentRide?.stops ?? []);
    
    // If no stops, initialize with empty intermediate if needed or just empty
    // Usually the user clicks "Add Stop" from SelectDestination, so we should have at least one slot or add it here
  }

  void _addStopSlot() {
    if (_intermediateStopsCount >= _maxIntermediateStops) return;

    setState(() {
      // Find where to insert (before destination)
      final destinationIndex = _tempStops.indexWhere((s) => s.type == StopType.destination);
      final insertIndex = destinationIndex != -1 ? destinationIndex : _tempStops.length;
      
      _tempStops.insert(
        insertIndex,
        StopPoint(
          order: insertIndex,
          location: const Location(latitude: 0, longitude: 0),
          address: '',
          type: StopType.intermediate,
        ),
      );
      
      // Re-order
      _reorderStops();
    });
  }

  void _removeStop(int index) {
    setState(() {
      _tempStops.removeAt(index);
      _reorderStops();
    });
  }

  void _reorderStops() {
    for (int i = 0; i < _tempStops.length; i++) {
      _tempStops[i] = _tempStops[i].copyWith(order: i);
    }
  }

  int get _intermediateStopsCount => 
      _tempStops.where((s) => s.type == StopType.intermediate).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tus paradas',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_intermediateStopsCount < _maxIntermediateStops)
                TextButton.icon(
                  onPressed: _addStopSlot,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar'),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Stops list (Reorderable)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _tempStops.length,
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (oldIndex < newIndex) {
                  newIndex -= 1;
                }
                final item = _tempStops.removeAt(oldIndex);
                _tempStops.insert(newIndex, item);
                _reorderStops();
              });
            },
            itemBuilder: (context, index) {
              final stop = _tempStops[index];
              return _StopListItem(
                key: ValueKey('stop_${stop.order}_${stop.type}'),
                stop: stop,
                onRemove: stop.type == StopType.intermediate 
                    ? () => _removeStop(index) 
                    : null,
                onTap: () => _editStopLocation(index),
              );
            },
          ),
          
          const SizedBox(height: 24),

          // Info box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withAlpha(50),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Puedes agregar hasta 3 paradas intermedias. El precio se ajustará automáticamente.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Confirm button
          ElevatedButton(
            onPressed: _confirmStops,
            child: const Text('Confirmar paradas'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _editStopLocation(int index) {
    // In a real app, this would open place search
    // For now, we'll simulate selecting a location
  }

  void _confirmStops() {
    ref.read(transportProvider.notifier).setStops(_tempStops);
    widget.stepContext.goBack();
  }
}

class _StopListItem extends StatelessWidget {
  final StopPoint stop;
  final VoidCallback? onRemove;
  final VoidCallback onTap;

  const _StopListItem({
    super.key,
    required this.stop,
    this.onRemove,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(30)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: _buildLeadingIcon(theme),
        title: Text(
          stop.address.isEmpty ? _getPlaceholder() : stop.address,
          style: TextStyle(
            color: stop.address.isEmpty 
                ? theme.colorScheme.onSurface.withAlpha(100)
                : theme.colorScheme.onSurface,
            fontSize: 15,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onRemove != null)
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: onRemove,
              ),
            const Icon(Icons.drag_indicator_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadingIcon(ThemeData theme) {
    switch (stop.type) {
      case StopType.pickup:
        return Icon(Icons.trip_origin_rounded, color: theme.colorScheme.primary, size: 20);
      case StopType.intermediate:
        return Icon(Icons.circle, color: theme.colorScheme.outline, size: 12);
      case StopType.destination:
        return const Icon(Icons.location_on_rounded, color: Colors.red, size: 20);
    }
  }

  String _getPlaceholder() {
    switch (stop.type) {
      case StopType.pickup:
        return 'Punto de partida';
      case StopType.intermediate:
        return 'Agregar parada';
      case StopType.destination:
        return 'Destino final';
    }
  }
}

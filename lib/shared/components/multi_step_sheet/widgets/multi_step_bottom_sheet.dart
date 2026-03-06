/// MultiStepBottomSheet Widget
/// 
/// A reusable bottom sheet component that supports multiple steps,
/// dynamic snap points, scroll coordination, and overlay transitions.
/// 
/// Uses the snapping_sheet package for advanced snapping behavior.
library;

import 'package:flutter/material.dart';
import 'package:snapping_sheet/snapping_sheet.dart';

import '../models/flow_step.dart';

/// Multi-step bottom sheet widget with dynamic configuration per step
class MultiStepBottomSheet extends StatefulWidget {
  /// Current step configuration
  final FlowStep currentStep;
  
  /// Step context for navigation
  final StepContext stepContext;
  
  /// Content behind the sheet (usually a map)
  final Widget backgroundContent;
  
  /// Optional callback when snap position changes
  final void Function(double position)? onSnapChanged;
  
  /// Controller for programmatic control
  final SnappingSheetController? controller;

  const MultiStepBottomSheet({
    super.key,
    required this.currentStep,
    required this.stepContext,
    required this.backgroundContent,
    this.onSnapChanged,
    this.controller,
  });

  @override
  State<MultiStepBottomSheet> createState() => _MultiStepBottomSheetState();
}

class _MultiStepBottomSheetState extends State<MultiStepBottomSheet>
    with SingleTickerProviderStateMixin {
  late SnappingSheetController _sheetController;
  ScrollController? _scrollController;
  late AnimationController _overlayAnimationController;
  late Animation<double> _overlayAnimation;

  @override
  void initState() {
    super.initState();
    _sheetController = widget.controller ?? SnappingSheetController();
    
    // Initialize scroll controller if step has scrollable content
    if (widget.currentStep.hasScrollableContent) {
      _scrollController = ScrollController();
    }
    
    // Animation for overlay transitions
    _overlayAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _overlayAnimation = CurvedAnimation(
      parent: _overlayAnimationController,
      curve: Curves.easeInOut,
    );
    
    // If overlay mode, animate in
    if (!widget.currentStep.isBottomSheet) {
      _overlayAnimationController.forward();
    }
  }

  @override
  void didUpdateWidget(MultiStepBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Handle step change
    if (oldWidget.currentStep.id != widget.currentStep.id) {
      // Update scroll controller
      if (widget.currentStep.hasScrollableContent && _scrollController == null) {
        _scrollController = ScrollController();
      } else if (!widget.currentStep.hasScrollableContent && _scrollController != null) {
        _scrollController?.dispose();
        _scrollController = null;
      }
      
      // Handle overlay transitions
      if (!widget.currentStep.isBottomSheet && oldWidget.currentStep.isBottomSheet) {
        // Transitioning to overlay
        _overlayAnimationController.forward();
      } else if (widget.currentStep.isBottomSheet && !oldWidget.currentStep.isBottomSheet) {
        // Transitioning from overlay
        _overlayAnimationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _scrollController?.dispose();
    _overlayAnimationController.dispose();
    super.dispose();
  }

  List<SnappingPosition> _buildSnappingPositions() {
    final step = widget.currentStep;
    
    return step.snapPoints.map((point) {
      return SnappingPosition.factor(
        positionFactor: point,
        snappingCurve: Curves.easeOutCubic,
        snappingDuration: const Duration(milliseconds: 350),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.currentStep;
    
    // If overlay mode, show overlay instead of sheet
    if (!step.isBottomSheet) {
      return Stack(
        children: [
          widget.backgroundContent,
          FadeTransition(
            opacity: _overlayAnimation,
            child: _OverlayStepContent(
              key: ValueKey('overlay_${step.id}'),
              step: step,
              stepContext: widget.stepContext,
            ),
          ),
        ],
      );
    }
    
    // Bottom sheet mode
    return SnappingSheet(
      controller: _sheetController,
      lockOverflowDrag: step.lockOverflowDrag,
      snappingPositions: _buildSnappingPositions(),
      initialSnappingPosition: _buildSnappingPositions()[step.initialSnapIndex],
      onSheetMoved: (positionData) {
        widget.onSnapChanged?.call(positionData.relativeToSnappingPositions);
      },
      
      // Grabbing handle
      grabbingHeight: 32,
      grabbing: _SheetGrabHandle(
        isDraggable: step.isDraggable,
      ),
      
      // Sheet content
      sheetBelow: SnappingSheetContent(
        draggable: step.isDraggable,
        childScrollController: _scrollController,
        child: _SheetContent(
          key: ValueKey('sheet_${step.id}'),
          step: step,
          stepContext: widget.stepContext,
          scrollController: _scrollController,
        ),
      ),
      
      // Background content (map) - child should be last
      child: widget.backgroundContent,
    );
  }
}

/// Grabbing handle for the sheet
class _SheetGrabHandle extends StatelessWidget {
  final bool isDraggable;

  const _SheetGrabHandle({required this.isDraggable});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 12),
          decoration: BoxDecoration(
            color: isDraggable 
                ? theme.colorScheme.onSurface.withAlpha(60)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

/// Content inside the sheet
/// 
/// Performance optimizations:
/// - Uses LayoutBuilder instead of Expanded to get concrete constraints
/// - ClipRect prevents overflow during layout transitions
/// - RepaintBoundary isolates repaints from triggering parent rebuilds
class _SheetContent extends StatelessWidget {
  final FlowStep step;
  final StepContext stepContext;
  final ScrollController? scrollController;

  const _SheetContent({
    super.key,
    required this.step,
    required this.stepContext,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Fixed header (if any)
            if (step.getFixedHeader(stepContext) != null) 
              step.getFixedHeader(stepContext)!,
            
            // Main content with explicit constraints
            Flexible(
              fit: step.hasScrollableContent ? FlexFit.tight : FlexFit.loose,
              child: ClipRect(
                child: step.hasScrollableContent
                    ? SingleChildScrollView(
                        controller: scrollController,
                        physics: const ClampingScrollPhysics(),
                        child: step.builder(stepContext),
                      )
                    : step.builder(stepContext),
              ),
            ),
            
            // Fixed footer (if any)
            if (step.getFixedFooter(stepContext) != null) 
              SafeArea(
                top: false,
                child: step.getFixedFooter(stepContext)!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Overlay step content (for non-sheet steps like ConfirmOrigin)
class _OverlayStepContent extends StatelessWidget {
  final FlowStep step;
  final StepContext stepContext;

  const _OverlayStepContent({
    super.key,
    required this.step,
    required this.stepContext,
  });

  @override
  Widget build(BuildContext context) {
    return step.builder(stepContext);
  }
}

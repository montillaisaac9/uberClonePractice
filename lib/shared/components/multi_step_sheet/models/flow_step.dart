/// FlowStep model for the Multi-Step Bottom Sheet.
/// 
/// Defines the configuration for each step in a multi-step flow,
/// including snap points, drag behavior, and scroll coordination.
library;

import 'package:flutter/widgets.dart';

/// Context provided to step builders
class StepContext {
  /// Navigate to a specific step by ID
  final void Function(String stepId) goToStep;
  
  /// Navigate to the next step in the flow
  final void Function() goNext;
  
  /// Navigate to the previous step
  final void Function() goBack;
  
  /// Cancel the entire flow
  final void Function() cancelFlow;
  
  /// Complete the flow successfully
  final void Function() completeFlow;
  
  /// Current step ID
  final String currentStepId;
  
  /// Snap the sheet to a specific position programmatically
  final void Function(double snapPoint)? snapTo;

  const StepContext({
    required this.goToStep,
    required this.goNext,
    required this.goBack,
    required this.cancelFlow,
    required this.completeFlow,
    required this.currentStepId,
    this.snapTo,
  });
}

/// Represents a single step in a multi-step flow.
/// 
/// Each step can be configured as a bottom sheet or an overlay,
/// with specific snap points and drag behavior.
class FlowStep {
  /// Unique identifier for this step
  final String id;
  
  /// Display title for this step
  final String title;
  
  /// Whether this step renders as a bottom sheet (true) or overlay (false)
  final bool isBottomSheet;
  
  /// Snap points as percentages of screen height (e.g., [0.3, 0.6, 0.85])
  final List<double> snapPoints;
  
  /// Initial snap point index (defaults to 0, the lowest)
  final int initialSnapIndex;
  
  /// Whether the user can drag the sheet to different snap points
  final bool isDraggable;
  
  /// Whether swiping down can close/minimize the sheet
  /// If false, the sheet will never go below the minimum snap point
  final bool canPanDownToClose;
  
  /// Whether to lock drag beyond the defined snap points
  final bool lockOverflowDrag;
  
  /// Whether this step has scrollable content that needs coordination
  /// When true, the sheet and internal scroll work together:
  /// - Below max snap: drag expands/contracts sheet
  /// - At max snap: content scrolls
  final bool hasScrollableContent;
  
  /// Whether the user can navigate back from this step
  final bool canGoBack;
  
  /// Optional fixed header widget (pinned at top)
  /// Can be a static Widget or a function that receives StepContext
  final Widget? Function(StepContext)? fixedHeader;
  
  /// Optional fixed footer widget (pinned at bottom)
  /// Can be a static Widget or a function that receives StepContext
  final Widget? Function(StepContext)? fixedFooter;
  
  /// Builder function that creates the step content
  final Widget Function(StepContext context) builder;

  const FlowStep({
    required this.id,
    required this.title,
    required this.isBottomSheet,
    required this.snapPoints,
    this.initialSnapIndex = 0,
    this.isDraggable = true,
    this.canPanDownToClose = true,
    this.lockOverflowDrag = true,
    this.hasScrollableContent = false,
    this.canGoBack = true,
    this.fixedHeader,
    this.fixedFooter,
    required this.builder,
  }) : assert(snapPoints.length > 0, 'At least one snap point required'),
       assert(initialSnapIndex >= 0 && initialSnapIndex < snapPoints.length,
              'initialSnapIndex must be within snapPoints range');
  
  /// Get the fixed header widget, calling the function if needed
  Widget? getFixedHeader(StepContext context) {
    if (fixedHeader == null) return null;
    return fixedHeader!(context);
  }
  
  /// Get the fixed footer widget, calling the function if needed
  Widget? getFixedFooter(StepContext context) {
    if (fixedFooter == null) return null;
    return fixedFooter!(context);
  }

  /// Get the minimum snap point (sheet never goes below this)
  double get minSnapPoint => snapPoints.reduce((a, b) => a < b ? a : b);
  
  /// Get the maximum snap point
  double get maxSnapPoint => snapPoints.reduce((a, b) => a > b ? a : b);

  /// Create a copy with modified properties
  FlowStep copyWith({
    String? id,
    String? title,
    bool? isBottomSheet,
    List<double>? snapPoints,
    int? initialSnapIndex,
    bool? isDraggable,
    bool? canPanDownToClose,
    bool? lockOverflowDrag,
    bool? hasScrollableContent,
    bool? canGoBack,
    Widget? Function(StepContext)? fixedHeader,
    Widget? Function(StepContext)? fixedFooter,
    Widget Function(StepContext context)? builder,
  }) {
    return FlowStep(
      id: id ?? this.id,
      title: title ?? this.title,
      isBottomSheet: isBottomSheet ?? this.isBottomSheet,
      snapPoints: snapPoints ?? this.snapPoints,
      initialSnapIndex: initialSnapIndex ?? this.initialSnapIndex,
      isDraggable: isDraggable ?? this.isDraggable,
      canPanDownToClose: canPanDownToClose ?? this.canPanDownToClose,
      lockOverflowDrag: lockOverflowDrag ?? this.lockOverflowDrag,
      hasScrollableContent: hasScrollableContent ?? this.hasScrollableContent,
      canGoBack: canGoBack ?? this.canGoBack,
      fixedHeader: fixedHeader ?? this.fixedHeader,
      fixedFooter: fixedFooter ?? this.fixedFooter,
      builder: builder ?? this.builder,
    );
  }
}

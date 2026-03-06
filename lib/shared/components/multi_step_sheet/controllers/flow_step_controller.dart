/// FlowStepController - State management for multi-step flows.
/// 
/// Manages navigation between steps, step history for back navigation,
/// and provides methods for programmatic control.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/flow_step.dart';

/// State for the multi-step flow
class FlowStepState {
  /// Current step ID
  final String currentStepId;
  
  /// History of visited steps (for back navigation)
  final List<String> stepHistory;
  
  /// Whether the flow is complete
  final bool isComplete;
  
  /// Whether the flow was cancelled
  final bool isCancelled;
  
  /// Custom data that can be passed between steps
  final Map<String, dynamic> flowData;

  const FlowStepState({
    required this.currentStepId,
    this.stepHistory = const [],
    this.isComplete = false,
    this.isCancelled = false,
    this.flowData = const {},
  });

  FlowStepState copyWith({
    String? currentStepId,
    List<String>? stepHistory,
    bool? isComplete,
    bool? isCancelled,
    Map<String, dynamic>? flowData,
  }) {
    return FlowStepState(
      currentStepId: currentStepId ?? this.currentStepId,
      stepHistory: stepHistory ?? this.stepHistory,
      isComplete: isComplete ?? this.isComplete,
      isCancelled: isCancelled ?? this.isCancelled,
      flowData: flowData ?? this.flowData,
    );
  }
}

/// Controller for managing multi-step flow navigation
class FlowStepController extends StateNotifier<FlowStepState> {
  /// All steps in the flow, in order
  final List<FlowStep> steps;
  
  /// Callback when flow is completed
  final void Function(Map<String, dynamic> flowData)? onComplete;
  
  /// Callback when flow is cancelled
  final void Function()? onCancel;

  FlowStepController({
    required this.steps,
    String? initialStepId,
    this.onComplete,
    this.onCancel,
  }) : super(FlowStepState(
         currentStepId: initialStepId ?? steps.first.id,
       )) {
    assert(steps.isNotEmpty, 'At least one step is required');
  }

  /// Get the current step
  FlowStep get currentStep {
    return steps.firstWhere(
      (step) => step.id == state.currentStepId,
      orElse: () => steps.first,
    );
  }

  /// Get a step by ID
  FlowStep? getStep(String stepId) {
    try {
      return steps.firstWhere((step) => step.id == stepId);
    } catch (_) {
      return null;
    }
  }

  /// Get the index of the current step
  int get currentStepIndex {
    return steps.indexWhere((step) => step.id == state.currentStepId);
  }

  /// Check if we can go back
  bool get canGoBack {
    return state.stepHistory.isNotEmpty && currentStep.canGoBack;
  }

  /// Check if this is the last step
  bool get isLastStep {
    return currentStepIndex == steps.length - 1;
  }

  /// Navigate to a specific step by ID
  void goToStep(String stepId) {
    final step = getStep(stepId);
    if (step == null) {
      throw ArgumentError('Step with id "$stepId" not found');
    }

    // Add current step to history
    final newHistory = [...state.stepHistory, state.currentStepId];
    
    state = state.copyWith(
      currentStepId: stepId,
      stepHistory: newHistory,
    );
  }

  /// Navigate to the next step in order
  void goNext() {
    final nextIndex = currentStepIndex + 1;
    if (nextIndex < steps.length) {
      goToStep(steps[nextIndex].id);
    } else {
      // Already at the last step
      completeFlow();
    }
  }

  /// Navigate back to the previous step
  void goBack() {
    if (state.stepHistory.isEmpty) {
      // No history, can't go back
      return;
    }

    // Pop from history
    final newHistory = List<String>.from(state.stepHistory);
    final previousStepId = newHistory.removeLast();
    
    state = state.copyWith(
      currentStepId: previousStepId,
      stepHistory: newHistory,
    );
  }

  /// Cancel the flow
  void cancelFlow() {
    state = state.copyWith(isCancelled: true);
    onCancel?.call();
  }

  /// Complete the flow
  void completeFlow() {
    state = state.copyWith(isComplete: true);
    onComplete?.call(state.flowData);
  }

  /// Update flow data
  void updateFlowData(Map<String, dynamic> data) {
    final newData = {...state.flowData, ...data};
    state = state.copyWith(flowData: newData);
  }

  /// Get a value from flow data
  T? getFlowData<T>(String key) {
    return state.flowData[key] as T?;
  }

  /// Reset the flow to the initial step
  void reset() {
    state = FlowStepState(currentStepId: steps.first.id);
  }

  /// Create a StepContext for the current step
  StepContext createContext({void Function(double)? snapTo}) {
    return StepContext(
      goToStep: goToStep,
      goNext: goNext,
      goBack: goBack,
      cancelFlow: cancelFlow,
      completeFlow: completeFlow,
      currentStepId: state.currentStepId,
      snapTo: snapTo,
    );
  }
}

/// Provider family for creating flow step controllers
/// 
/// Usage:
/// ```dart
/// final controller = ref.watch(flowStepControllerProvider(FlowConfig(
///   steps: transportSteps,
///   onComplete: (data) => handleComplete(data),
/// )));
/// ```
class FlowConfig {
  final List<FlowStep> steps;
  final String? initialStepId;
  final void Function(Map<String, dynamic>)? onComplete;
  final void Function()? onCancel;

  const FlowConfig({
    required this.steps,
    this.initialStepId,
    this.onComplete,
    this.onCancel,
  });
}

final flowStepControllerProvider = StateNotifierProvider.family<
    FlowStepController, FlowStepState, FlowConfig>((ref, config) {
  return FlowStepController(
    steps: config.steps,
    initialStepId: config.initialStepId,
    onComplete: config.onComplete,
    onCancel: config.onCancel,
  );
});

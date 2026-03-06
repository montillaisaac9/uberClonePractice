/// Multi-Step Bottom Sheet Component
/// 
/// A reusable component for creating multi-step flows with
/// snapping bottom sheets and overlay transitions.
/// 
/// Example usage:
/// ```dart
/// final steps = [
///   FlowStep(
///     id: 'select-destination',
///     title: 'Seleccionar Destino',
///     isBottomSheet: true,
///     snapPoints: [0.3, 0.6, 0.85],
///     hasScrollableContent: true,
///     builder: (context) => SelectDestinationContent(context: context),
///   ),
///   FlowStep(
///     id: 'confirm-origin',
///     title: 'Confirmar Origen',
///     isBottomSheet: false, // Overlay mode
///     snapPoints: [1.0],
///     builder: (context) => ConfirmOriginOverlay(context: context),
///   ),
/// ];
/// 
/// MultiStepBottomSheet(
///   currentStep: controller.currentStep,
///   stepContext: controller.createContext(),
///   backgroundContent: GoogleMap(...),
/// )
/// ```
library;

export 'models/flow_step.dart';
export 'controllers/flow_step_controller.dart';
export 'widgets/multi_step_bottom_sheet.dart';

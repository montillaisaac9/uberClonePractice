import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/widgets/auth_text_field.dart';
import '../../../auth/presentation/widgets/auth_button.dart';
import '../providers/profile_wizard_provider.dart';
import '../widgets/wizard_step_indicator.dart';
import '../widgets/wizard_inputs.dart';

/// Profile completion wizard screen.
/// Guides users through completing their profile in steps.
class ProfileWizardScreen extends ConsumerWidget {
  const ProfileWizardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizardState = ref.watch(profileWizardProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // If wizard is complete, navigate to home
    if (wizardState.isComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/home');
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Completa tu perfil'),
        leading: wizardState.canGoBack
            ? IconButton(
                onPressed: () {
                  ref.read(profileWizardProvider.notifier).previousStep();
                },
                icon: const Icon(Icons.arrow_back),
              )
            : IconButton(
                onPressed: () {
                  _showSkipDialog(context, ref);
                },
                icon: const Icon(Icons.close),
              ),
        actions: [
          TextButton(
            onPressed: () {
              _showSkipDialog(context, ref);
            },
            child: Text(
              'Omitir',
              style: TextStyle(
                color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Step indicator
            Padding(
              padding: const EdgeInsets.all(24),
              child: WizardStepIndicator(
                currentStep: wizardState.currentStep,
                totalSteps: wizardState.totalSteps,
                stepTitles: ProfileWizardState.stepTitles,
              ),
            ),

            // Error message
            if (wizardState.errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: (isDark
                            ? AppColors.darkDestructive
                            : AppColors.lightDestructive)
                        .withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkDestructive
                          : AppColors.lightDestructive,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: isDark
                            ? AppColors.darkDestructive
                            : AppColors.lightDestructive,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          wizardState.errorMessage!,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkDestructive
                                : AppColors.lightDestructive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Step content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildStepContent(context, ref, wizardState),
              ),
            ),

            // Bottom buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: _buildBottomButtons(context, ref, wizardState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(
    BuildContext context,
    WidgetRef ref,
    ProfileWizardState state,
  ) {
    switch (state.currentStep) {
      case 0:
        return _PhoneStep(state: state, ref: ref);
      case 1:
        return _LocationStep(state: state, ref: ref);
      case 2:
        return _PersonalStep(state: state, ref: ref);
      case 3:
        return _CompleteStep(state: state);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBottomButtons(
    BuildContext context,
    WidgetRef ref,
    ProfileWizardState state,
  ) {
    final isLastStep = state.currentStep == state.totalSteps - 1;

    return Row(
      children: [
        if (state.canGoBack)
          Expanded(
            child: AuthOutlinedButton(
              text: 'Anterior',
              onPressed: () {
                ref.read(profileWizardProvider.notifier).previousStep();
              },
            ),
          ),
        if (state.canGoBack) const SizedBox(width: 16),
        Expanded(
          flex: state.canGoBack ? 2 : 1,
          child: AuthButton(
            text: isLastStep ? 'COMPLETAR' : 'SIGUIENTE',
            loadingText: 'Guardando...',
            isLoading: state.isLoading,
            onPressed: () async {
              if (isLastStep) {
                await ref.read(profileWizardProvider.notifier).complete();
              } else {
                ref.read(profileWizardProvider.notifier).nextStep();
              }
            },
          ),
        ),
      ],
    );
  }

  void _showSkipDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Omitir configuración?'),
        content: const Text(
          'Puedes completar tu perfil más tarde desde la configuración.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancelar',
              style: TextStyle(
                color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(profileWizardProvider.notifier).skip();
            },
            child: const Text('Omitir'),
          ),
        ],
      ),
    );
  }
}

/// Step 1: Phone number
class _PhoneStep extends StatefulWidget {
  final ProfileWizardState state;
  final WidgetRef ref;

  const _PhoneStep({required this.state, required this.ref});

  @override
  State<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends State<_PhoneStep> {
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.state.phone);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        
        Text(
          'Número de teléfono',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Agrega tu número para que podamos contactarte sobre tus viajes.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMuted
                    : AppColors.lightMuted,
              ),
        ),
        
        const SizedBox(height: 32),
        
        AuthTextField(
          controller: _phoneController,
          label: 'Teléfono',
          hint: '+58 412 1234567',
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          onChanged: (value) {
            widget.ref.read(profileWizardProvider.notifier).setPhone(
              value.isEmpty ? null : value,
            );
          },
        ),
        
        const SizedBox(height: 16),
        
        Text(
          'Este campo es opcional. Puedes agregarlo luego.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Step 2: Location
class _LocationStep extends StatefulWidget {
  final ProfileWizardState state;
  final WidgetRef ref;

  const _LocationStep({required this.state, required this.ref});

  @override
  State<_LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends State<_LocationStep> {
  late final TextEditingController _cityController;

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(text: widget.state.city);
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        
        Text(
          '¿Dónde te encuentras?',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Esto nos ayuda a mostrarte servicios disponibles en tu zona.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMuted
                    : AppColors.lightMuted,
              ),
        ),
        
        const SizedBox(height: 32),
        
        // Country selector
        LocationDropdown(
          label: 'País',
          hint: 'Selecciona un país',
          selectedItem: widget.state.country,
          items: widget.state.countries,
          enabled: !widget.state.isLoading,
          onChanged: (country) {
            widget.ref.read(profileWizardProvider.notifier).setCountry(country);
          },
        ),
        
        const SizedBox(height: 20),
        
        // State selector
        LocationDropdown(
          label: 'Estado',
          hint: widget.state.country == null 
              ? 'Primero selecciona un país' 
              : 'Selecciona un estado',
          selectedItem: widget.state.state,
          items: widget.state.states,
          enabled: widget.state.country != null && !widget.state.isLoading,
          onChanged: (state) {
            widget.ref.read(profileWizardProvider.notifier).setState(state);
          },
        ),
        
        const SizedBox(height: 20),
        
        // City text field
        AuthTextField(
          controller: _cityController,
          label: 'Ciudad',
          hint: 'Escribe tu ciudad',
          prefixIcon: Icons.location_city,
          enabled: widget.state.state != null,
          onChanged: (value) {
            widget.ref.read(profileWizardProvider.notifier).setCity(
              value.isEmpty ? null : value,
            );
          },
        ),
        
        const SizedBox(height: 16),
        
        Text(
          'Estos campos son opcionales.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Step 3: Personal info
class _PersonalStep extends StatelessWidget {
  final ProfileWizardState state;
  final WidgetRef ref;

  const _PersonalStep({required this.state, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        
        Text(
          'Datos personales',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          'Información adicional para personalizar tu experiencia.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMuted
                    : AppColors.lightMuted,
              ),
        ),
        
        const SizedBox(height: 32),
        
        // Date of birth picker
        DatePickerField(
          label: 'Fecha de nacimiento',
          hint: 'Selecciona tu fecha de nacimiento',
          selectedDate: state.dateOfBirth,
          lastDate: DateTime.now().subtract(const Duration(days: 365 * 16)), // At least 16 years
          firstDate: DateTime(1920),
          onChanged: (date) {
            ref.read(profileWizardProvider.notifier).setDateOfBirth(date);
          },
        ),
        
        const SizedBox(height: 24),
        
        // Gender selector
        GenderSelector(
          label: 'Género',
          selectedGender: state.gender,
          onChanged: (gender) {
            ref.read(profileWizardProvider.notifier).setGender(gender);
          },
        ),
        
        const SizedBox(height: 16),
        
        Text(
          'Estos campos son opcionales.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Step 4: Complete/Summary
class _CompleteStep extends StatelessWidget {
  final ProfileWizardState state;

  const _CompleteStep({required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        
        // Success icon
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.darkSuccess : AppColors.lightSuccess)
                  .withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_outline,
              size: 64,
              color: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
            ),
          ),
        ),
        
        const SizedBox(height: 24),
        
        Center(
          child: Text(
            '¡Casi listo!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        
        const SizedBox(height: 8),
        
        Center(
          child: Text(
            'Revisa tu información y presiona completar.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
                ),
            textAlign: TextAlign.center,
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Summary card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            children: [
              _SummaryRow(
                icon: Icons.phone,
                label: 'Teléfono',
                value: state.phone ?? 'No especificado',
              ),
              const Divider(),
              _SummaryRow(
                icon: Icons.location_on,
                label: 'Ubicación',
                value: _buildLocationString(state),
              ),
              const Divider(),
              _SummaryRow(
                icon: Icons.cake,
                label: 'Fecha de nacimiento',
                value: state.dateOfBirth != null
                    ? '${state.dateOfBirth!.day}/${state.dateOfBirth!.month}/${state.dateOfBirth!.year}'
                    : 'No especificado',
              ),
              const Divider(),
              _SummaryRow(
                icon: Icons.person,
                label: 'Género',
                value: state.gender?.label ?? 'No especificado',
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _buildLocationString(ProfileWizardState state) {
    final parts = <String>[];
    if (state.city != null) parts.add(state.city!);
    if (state.state != null) parts.add(state.state!.name);
    if (state.country != null) parts.add(state.country!.name);
    
    return parts.isEmpty ? 'No especificado' : parts.join(', ');
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.darkMuted : AppColors.lightMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

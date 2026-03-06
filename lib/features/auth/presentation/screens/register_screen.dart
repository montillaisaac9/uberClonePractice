import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/logo_widget.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_button.dart';

/// Register screen for new user registration.
/// Simplified form with only required fields.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _firstNameFocusNode = FocusNode();
  final _lastNameFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  String? _firstNameError;
  String? _lastNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameFocusNode.dispose();
    _lastNameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  bool _validateForm() {
    bool isValid = true;

    // Validate first name
    final firstNameError = Validators.required(
      _firstNameController.text,
      'nombre',
    );
    if (firstNameError != null) {
      setState(() => _firstNameError = firstNameError);
      isValid = false;
    } else {
      setState(() => _firstNameError = null);
    }

    // Validate last name
    final lastNameError = Validators.required(
      _lastNameController.text,
      'apellido',
    );
    if (lastNameError != null) {
      setState(() => _lastNameError = lastNameError);
      isValid = false;
    } else {
      setState(() => _lastNameError = null);
    }

    // Validate email
    final emailError = Validators.email(_emailController.text);
    if (emailError != null) {
      setState(() => _emailError = emailError);
      isValid = false;
    } else {
      setState(() => _emailError = null);
    }

    // Validate password
    final passwordError = Validators.password(_passwordController.text);
    if (passwordError != null) {
      setState(() => _passwordError = passwordError);
      isValid = false;
    } else {
      setState(() => _passwordError = null);
    }

    // Validate confirm password
    final confirmPasswordError = Validators.confirmPassword(
      _confirmPasswordController.text,
      _passwordController.text,
    );
    if (confirmPasswordError != null) {
      setState(() => _confirmPasswordError = confirmPasswordError);
      isValid = false;
    } else {
      setState(() => _confirmPasswordError = null);
    }

    return isValid;
  }

  Future<void> _handleRegister() async {
    if (!_validateForm()) return;

    try {
      debugPrint('[RegisterScreen] calling register()...');
      await ref
          .read(authProvider.notifier)
          .register(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      debugPrint('[RegisterScreen] register() returned.');

      final authState = ref.read(authProvider);
      debugPrint(
        '[RegisterScreen] state after register: error=${authState.errorMessage}, auth=${authState.isAuthenticated}',
      );

      // Check for errors
      if (authState.errorMessage != null &&
          authState.errorMessage!.isNotEmpty) {
        debugPrint('[RegisterScreen] Aborting nav due to error');
        return;
      }

      // Check for success (must be authenticated)
      if (!authState.isAuthenticated) {
        debugPrint('[RegisterScreen] Aborting nav due to !isAuthenticated');
        return;
      }

      if (!mounted) return;
      debugPrint('[RegisterScreen] Navigating to /');
      context.go('/');
    } catch (e) {
      debugPrint('[RegisterScreen] Catch block: $e');
      // Error is shown via auth state
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(''),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo
                const Center(child: LogoWidget(size: 120)),

                const SizedBox(height: 32),

                // Title
                Text(
                  'Crear Cuenta',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // Error message
                if (authState.errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color:
                          (isDark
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
                            authState.errorMessage!,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkDestructive
                                  : AppColors.lightDestructive,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            ref.read(authProvider.notifier).clearError();
                          },
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: isDark
                                ? AppColors.darkDestructive
                                : AppColors.lightDestructive,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),

                // First name field
                AuthTextField(
                  controller: _firstNameController,
                  label: 'Nombre',
                  hint: 'Tu nombre',
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  focusNode: _firstNameFocusNode,
                  errorText: _firstNameError,
                  autofocus: true,
                  onSubmitted: () => _lastNameFocusNode.requestFocus(),
                  onChanged: (_) {
                    if (_firstNameError != null) {
                      setState(() => _firstNameError = null);
                    }
                  },
                ),

                const SizedBox(height: 16),

                // Last name field
                AuthTextField(
                  controller: _lastNameController,
                  label: 'Apellido',
                  hint: 'Tu apellido',
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  focusNode: _lastNameFocusNode,
                  errorText: _lastNameError,
                  onSubmitted: () => _emailFocusNode.requestFocus(),
                  onChanged: (_) {
                    if (_lastNameError != null) {
                      setState(() => _lastNameError = null);
                    }
                  },
                ),

                const SizedBox(height: 16),

                // Email field
                AuthTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'tu@email.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  focusNode: _emailFocusNode,
                  errorText: _emailError,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: () => _passwordFocusNode.requestFocus(),
                  onChanged: (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                ),

                const SizedBox(height: 16),

                // Password field
                AuthTextField(
                  controller: _passwordController,
                  label: 'Contraseña',
                  hint: 'Mínimo 6 caracteres',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.next,
                  focusNode: _passwordFocusNode,
                  errorText: _passwordError,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: () => _confirmPasswordFocusNode.requestFocus(),
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),

                const SizedBox(height: 16),

                // Confirm password field
                AuthTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirmar Contraseña',
                  hint: 'Repite tu contraseña',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  focusNode: _confirmPasswordFocusNode,
                  errorText: _confirmPasswordError,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: _handleRegister,
                  onChanged: (_) {
                    if (_confirmPasswordError != null) {
                      setState(() => _confirmPasswordError = null);
                    }
                  },
                ),

                const SizedBox(height: 32),

                // Register button
                AuthButton(
                  text: 'CREAR CUENTA',
                  loadingText: 'Creando cuenta...',
                  isLoading: authState.isLoading,
                  onPressed: _handleRegister,
                ),

                const SizedBox(height: 24),

                // Login link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '¿Ya tienes cuenta?',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    AuthTextButton(
                      text: 'Ingresar',
                      onPressed: () => context.go('/login'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

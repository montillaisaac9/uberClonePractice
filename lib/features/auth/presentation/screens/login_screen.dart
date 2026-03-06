import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/utils/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/logo_widget.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_button.dart';

/// Login screen for user authentication.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  bool _validateForm() {
    bool isValid = true;
    
    // Validate email
    final emailError = Validators.email(_emailController.text);
    if (emailError != null) {
      setState(() => _emailError = emailError);
      isValid = false;
    } else {
      setState(() => _emailError = null);
    }
    
    // Validate password
    final passwordError = Validators.required(_passwordController.text, 'contraseña');
    if (passwordError != null) {
      setState(() => _passwordError = passwordError);
      isValid = false;
    } else {
      setState(() => _passwordError = null);
    }
    
    return isValid;
  }

  Future<void> _handleLogin() async {
    if (!_validateForm()) return;

    try {
      await ref.read(authProvider.notifier).login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      
      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      // Error is shown via auth state
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Theme toggle - top right
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                onPressed: () {
                  ref.read(themeModeProvider.notifier).toggleTheme();
                },
                icon: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode,
                ),
                tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
              ),
            ),

            // Main content
            SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 60),

                    // Logo
                    const Center(
                      child: LogoWidget(size: 160),
                    ),

                    const SizedBox(height: 48),

                    // Title
                    Text(
                      'Iniciar Sesión',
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
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      focusNode: _passwordFocusNode,
                      errorText: _passwordError,
                      autocorrect: false,
                      enableSuggestions: false,
                      onSubmitted: _handleLogin,
                      onChanged: (_) {
                        if (_passwordError != null) {
                          setState(() => _passwordError = null);
                        }
                      },
                    ),

                    const SizedBox(height: 8),

                    // Forgot password link
                    Align(
                      alignment: Alignment.centerRight,
                      child: AuthTextButton(
                        text: 'Olvidé mi contraseña',
                        onPressed: () {
                          // TODO: Implement forgot password
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Próximamente'),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Login button
                    AuthButton(
                      text: 'INICIAR SESIÓN',
                      loadingText: 'Iniciando sesión...',
                      isLoading: authState.isLoading,
                      onPressed: _handleLogin,
                    ),

                    const SizedBox(height: 24),

                    // Register link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '¿No tienes cuenta?',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        AuthTextButton(
                          text: 'Crear Cuenta',
                          onPressed: () => context.go('/register'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

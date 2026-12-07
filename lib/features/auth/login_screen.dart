import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../services/auth_service.dart';
import '../auth_home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String correoInicial;

  const LoginScreen({super.key, this.correoInicial = ''});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _correoController;
  final _passwordController = TextEditingController();

  bool _ocultarPassword = true;
  bool _cargando = false;
  final AuthService _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _correoController = TextEditingController(text: widget.correoInicial);
  }

  @override
  void dispose() {
    _correoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesionConFirebase() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await _auth.signIn(
        email: _correoController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthenticatedHomeScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  InputDecoration _decoracion(String textoSugerido, {Widget? sufijo}) {
    return InputDecoration(
      hintText: textoSugerido,
      filled: true,
      fillColor: AppColors.superficie,
      suffixIcon: sufijo,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.primario, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      errorMaxLines: 2,
    );
  }

  Widget _etiqueta(String titulo) {
    return Text(
      titulo,
      style: const TextStyle(
        color: AppColors.textoPrincipal,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final alturaMinima = constraints.maxHeight > 40
                ? constraints.maxHeight - 40
                : 0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: alturaMinima),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconButton(
                              tooltip: 'Crear cuenta',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.person_add_alt_1_outlined,
                                color: AppColors.textoPrincipal,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primario,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.school_outlined,
                                color: AppColors.superficie,
                                size: 27,
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text(
                              'Bienvenido de nuevo',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textoPrincipal,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Inicia sesión para continuar en TutorUP.',
                              style: AppTextStyles.cuerpoSecundario.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 32),
                            _etiqueta('Correo institucional'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _correoController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _decoracion('nombre@upmh.edu.mx'),
                              validator: (valor) {
                                if (valor == null || valor.trim().isEmpty) {
                                  return 'Ingresa tu correo institucional';
                                }

                                final correo = valor.trim().toLowerCase();

                                final formato = RegExp(
                                  r'^[a-zA-Z0-9._%+-]+@upmh\.edu\.mx$',
                                );

                                if (!formato.hasMatch(correo)) {
                                  return 'Ingresa un correo @upmh.edu.mx válido';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            _etiqueta('Contraseña'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _ocultarPassword,
                              decoration: _decoracion(
                                'Escribe tu contraseña',
                                sufijo: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _ocultarPassword = !_ocultarPassword;
                                    });
                                  },
                                  icon: Icon(
                                    _ocultarPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.borde,
                                  ),
                                ),
                              ),
                              validator: (valor) {
                                if (valor == null || valor.isEmpty) {
                                  return 'Ingresa tu contraseña';
                                }

                                if (valor.length < 8) {
                                  return 'La contraseña debe tener al menos 8 caracteres';
                                }

                                return null;
                              },
                            ),
                            const Spacer(),
                            const SizedBox(height: 40),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _cargando
                                    ? null
                                    : _iniciarSesionConFirebase,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primario,
                                  foregroundColor: AppColors.superficie,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _cargando
                                    ? const CircularProgressIndicator(
                                        color: AppColors.superficie,
                                      )
                                    : const Text(
                                        'Iniciar sesión',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Flexible(
                                  child: Text(
                                    '¿No tienes cuenta?',
                                    style: AppTextStyles.cuerpoSecundario,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  ),
                                  child: const Text(
                                    'Regístrate',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primario,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

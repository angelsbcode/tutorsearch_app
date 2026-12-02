import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'catalog_screen.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _ocultarPassword = true;
  bool _cargando = false;
  final AuthService _auth = AuthService();
  String _tipoUsuario = 'Alumno';

  static const Color primario = Color(0xFF4659B8);
  static const Color borde = Color(0xFF74446B);
  static const Color fondo = Color(0xFFF8F9FC);
  static const Color texto = Color(0xFF202733);
  static const Color secundario = Color(0xFF707986);

  @override
  void dispose() {
    _nombreController.dispose();
    _correoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  InputDecoration _decoracion(
    String sugerencia,
    double paddingVertical, {
    Widget? sufijo,
  }) {
    return InputDecoration(
      hintText: sugerencia,
      hintStyle: const TextStyle(color: secundario, fontSize: 14),
      suffixIcon: sufijo,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: paddingVertical,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primario, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
      ),
      errorMaxLines: 2,
    );
  }

  Widget _etiqueta(String titulo) {
    return Text(
      titulo,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: texto,
      ),
    );
  }

  Widget _botonRol(String rol, double altura, bool compacto) {
    final seleccionado = _tipoUsuario == rol;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _tipoUsuario = rol;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: altura,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: seleccionado ? const Color(0xFFEFF1FB) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: seleccionado ? primario : borde,
              width: seleccionado ? 1.8 : 1,
            ),
          ),
          child: Text(
            rol,
            style: TextStyle(
              fontSize: compacto ? 13 : 14,
              fontWeight: seleccionado ? FontWeight.w600 : FontWeight.w400,
              color: seleccionado ? primario : texto,
            ),
          ),
        ),
      ),
    );
  }

  void _crearCuenta() {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Formulario válido para $_tipoUsuario. '
          'El registro real aún requiere Firebase.',
        ),
      ),
    );
  }

  Future<void> _crearCuentaConFirebase() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await _auth.createAccount(
        name: _nombreController.text,
        email: _correoController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const TutorCatalogScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _irAlLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            LoginScreen(correoInicial: _correoController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final alto = constraints.maxHeight;
            final ancho = constraints.maxWidth;

            final compacto = alto < 770;
            final muyCompacto = alto < 650;

            final margenVertical = muyCompacto
                ? 8.0
                : compacto
                ? 12.0
                : 20.0;

            final espacioPrincipal = muyCompacto
                ? 12.0
                : compacto
                ? 18.0
                : 28.0;

            final espacioCampo = muyCompacto
                ? 10.0
                : compacto
                ? 14.0
                : 18.0;

            final espacioEtiqueta = muyCompacto
                ? 5.0
                : compacto
                ? 7.0
                : 8.0;

            final paddingCampo = muyCompacto
                ? 11.0
                : compacto
                ? 14.0
                : 17.0;

            final alturaLogo = muyCompacto
                ? 38.0
                : compacto
                ? 42.0
                : 48.0;

            final alturaRol = muyCompacto
                ? 40.0
                : compacto
                ? 44.0
                : 48.0;

            final alturaBoton = muyCompacto
                ? 44.0
                : compacto
                ? 48.0
                : 54.0;

            final altoMinimo = (alto - margenVertical * 2)
                .clamp(0.0, double.infinity)
                .toDouble();

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: ancho < 420 ? 18 : 24,
                vertical: margenVertical,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: altoMinimo),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: alturaLogo,
                              height: alturaLogo,
                              decoration: BoxDecoration(
                                color: primario,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                Icons.school_outlined,
                                size: muyCompacto ? 22 : 27,
                                color: Colors.white,
                              ),
                            ),

                            SizedBox(height: espacioPrincipal),

                            Text(
                              'Crea tu cuenta',
                              style: TextStyle(
                                fontSize: muyCompacto ? 21 : 24,
                                fontWeight: FontWeight.bold,
                                color: texto,
                              ),
                            ),

                            const SizedBox(height: 5),

                            Text(
                              'Usa tu correo institucional para empezar.',
                              style: TextStyle(
                                fontSize: muyCompacto ? 13 : 15,
                                color: secundario,
                              ),
                            ),

                            SizedBox(height: espacioPrincipal),

                            _etiqueta('Nombre completo'),

                            SizedBox(height: espacioEtiqueta),

                            TextFormField(
                              controller: _nombreController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _decoracion(
                                'Diego Hernández',
                                paddingCampo,
                              ),
                              validator: (valor) {
                                if (valor == null || valor.trim().isEmpty) {
                                  return 'Ingresa tu nombre completo';
                                }

                                if (valor.trim().length < 5) {
                                  return 'Escribe un nombre válido';
                                }

                                return null;
                              },
                            ),

                            SizedBox(height: espacioCampo),

                            _etiqueta('Correo institucional'),

                            SizedBox(height: espacioEtiqueta),

                            TextFormField(
                              controller: _correoController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _decoracion(
                                'nombre@upmh.edu.mx',
                                paddingCampo,
                              ),
                              validator: (valor) {
                                if (valor == null || valor.trim().isEmpty) {
                                  return 'Ingresa tu correo institucional';
                                }

                                final correo = valor.trim().toLowerCase();

                                final formato = RegExp(
                                  r'^[a-zA-Z0-9._%+-]+@upmh\.edu\.mx$',
                                );

                                if (!formato.hasMatch(correo)) {
                                  return 'Utiliza un correo válido @upmh.edu.mx';
                                }

                                return null;
                              },
                            ),

                            SizedBox(height: espacioCampo),

                            _etiqueta('Contraseña'),

                            SizedBox(height: espacioEtiqueta),

                            TextFormField(
                              controller: _passwordController,
                              obscureText: _ocultarPassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _crearCuenta(),
                              decoration: _decoracion(
                                'Mínimo 8 caracteres',
                                paddingCampo,
                                sufijo: IconButton(
                                  icon: Icon(
                                    _ocultarPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: borde,
                                    size: 22,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _ocultarPassword = !_ocultarPassword;
                                    });
                                  },
                                ),
                              ),
                              validator: (valor) {
                                if (valor == null || valor.isEmpty) {
                                  return 'Ingresa una contraseña';
                                }

                                if (valor.length < 8) {
                                  return 'Mínimo 8 caracteres';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 5),

                            const Text(
                              'Mínimo 8 caracteres',
                              style: TextStyle(fontSize: 12, color: secundario),
                            ),

                            SizedBox(height: espacioPrincipal),

                            _etiqueta('¿Cómo quieres usar TutorUP?'),

                            SizedBox(height: espacioEtiqueta + 3),

                            Row(
                              children: [
                                _botonRol('Alumno', alturaRol, compacto),
                                const SizedBox(width: 10),
                                _botonRol('Tutor', alturaRol, compacto),
                                const SizedBox(width: 10),
                                _botonRol('Ambos', alturaRol, compacto),
                              ],
                            ),

                            const Spacer(),

                            SizedBox(
                              height: muyCompacto
                                  ? 12
                                  : compacto
                                  ? 18
                                  : 30,
                            ),

                            SizedBox(
                              width: double.infinity,
                              height: alturaBoton,
                              child: ElevatedButton(
                                onPressed: _cargando ? null : _crearCuentaConFirebase,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primario,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _cargando
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : const Text(
                                  'Crear cuenta',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: muyCompacto ? 3 : 8),

                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 3,
                                children: [
                                  const Text(
                                    '¿Ya tienes cuenta?',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secundario,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _irAlLogin,
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                    ),
                                    child: const Text(
                                      'Inicia sesión',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: primario,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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

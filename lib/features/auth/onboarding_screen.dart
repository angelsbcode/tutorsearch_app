import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../services/onboarding_preferences.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  int _currentPage = 0;
  bool _leaving = false;

  static const List<Map<String, String>> _slides = [
    {
      'image': 'images/onboarding/inicio.png',
      'title': 'Encuentra tutores para ti',
      'description':
          'Descubre compañeros que dominan tus materias '
          'y encuentra opciones que se adaptan a tus horarios.',
    },
    {
      'image': 'images/onboarding/buscar.png',
      'title': 'Busca y compara perfiles',
      'description':
          'Filtra por materia, horario y modalidad. '
          'Encuentra al tutor ideal para aprender.',
    },
    {
      'image': 'images/onboarding/agenda.png',
      'title': 'Organiza tus sesiones',
      'description':
          'Elige horarios, envía solicitudes y mantén '
          'todas tus tutorías organizadas.',
    },
  ];

  Future<void> _openLogin() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    try {
      await OnboardingPreferences().markCompleted();
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
    } catch (error) {
      if (!mounted) return;
      setState(() => _leaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar la bienvenida: $error')),
      );
    }
  }

  Future<void> _siguiente() async {
    if (_currentPage < _slides.length - 1) {
      if (!_controller.hasClients) return;

      await _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      await _openLogin();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _construirEncabezado() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.primario,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Image.asset(
            'images/buho.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.school, color: AppColors.superficie);
            },
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TutorUP',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textoPrincipal,
                ),
              ),
              Text(
                'TUTORÍAS ENTRE COMPAÑEROS',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.6,
                  color: AppColors.textoSecundario,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _leaving ? null : _openLogin,
          child: Text(
            'Omitir',
            style: AppTextStyles.etiqueta.copyWith(
              color: AppColors.primario,
            ),
          ),
        ),
      ],
    );
  }

  Widget _construirCarrusel(double altura) {
    return SizedBox(
      height: altura,
      child: PageView.builder(
        controller: _controller,
        itemCount: _slides.length,
        onPageChanged: (index) {
          setState(() {
            _currentPage = index;
          });
        },
        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 5),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.superficieSuave,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: AspectRatio(
                aspectRatio: 706 / 1600,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.asset(
                    _slides[index]['image']!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: AppColors.primario,
                          size: 48,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _construirIndicadores() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slides.length, (index) {
        final seleccionado = _currentPage == index;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: seleccionado ? 28 : 9,
          height: 9,
          decoration: BoxDecoration(
            color: seleccionado ? AppColors.primario : AppColors.borde,
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }),
    );
  }

  Widget _construirBoton() {
    final ultimaPagina = _currentPage == _slides.length - 1;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _leaving ? null : _siguiente,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primario,
          foregroundColor: AppColors.superficie,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _leaving
              ? const [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.superficie,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Guardando...'),
                ]
              : [
                  Text(
                    ultimaPagina ? 'Comenzar' : 'Siguiente',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
        ),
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
            final compacto = constraints.maxHeight < 700;

            final padding = (constraints.maxWidth * 0.06)
                .clamp(16.0, 28.0)
                .toDouble();

            final alturaImagen = (constraints.maxHeight * 0.40)
                .clamp(160.0, 340.0)
                .toDouble();

            final espacio = compacto ? 14.0 : 22.0;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _construirEncabezado(),

                          SizedBox(height: espacio),

                          _construirCarrusel(alturaImagen),

                          SizedBox(height: espacio),

                          Text(
                            _slides[_currentPage]['title']!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: compacto ? 22 : 26,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoPrincipal,
                            ),
                          ),

                          const SizedBox(height: 10),

                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: Text(
                              _slides[_currentPage]['description']!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: compacto ? 13 : 15,
                                height: 1.5,
                                color: AppColors.textoSecundario,
                              ),
                            ),
                          ),

                          SizedBox(height: espacio),

                          _construirIndicadores(),

                          SizedBox(height: espacio),

                          _construirBoton(),
                        ],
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

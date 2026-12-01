import 'package:flutter/material.dart';

import 'register_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  int _currentPage = 0;

  static const Color _brand = Color(0xFF3E54AC);
  static const Color _background = Color(0xFFF6F8FC);
  static const Color _heading = Color(0xFF151D3B);
  static const Color _secondary = Color(0xFF64748B);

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

  void _irAlRegistro() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  void _siguiente() {
    if (_currentPage < _slides.length - 1) {
      if (!_controller.hasClients) return;

      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _irAlRegistro();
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
            color: _brand,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Image.asset(
            'images/buho.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.school, color: Colors.white);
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
                  color: _heading,
                ),
              ),
              Text(
                'TUTORÍAS ENTRE COMPAÑEROS',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.6,
                  color: _secondary,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _irAlRegistro,
          child: const Text(
            'Omitir',
            style: TextStyle(color: _brand, fontWeight: FontWeight.w600),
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
              color: const Color(0xFFE9EEF9),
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
                          color: _brand,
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
            color: seleccionado ? _brand : const Color(0xFFCBD5E1),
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
        onPressed: _siguiente,
        style: ElevatedButton.styleFrom(
          backgroundColor: _brand,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              ultimaPagina ? 'Comenzar' : 'Siguiente',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
      backgroundColor: _background,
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
                              color: _heading,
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
                                color: _secondary,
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

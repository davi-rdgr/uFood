import 'package:romeu_lanches_admin/core/config/app_brand.dart';
import 'package:flutter/material.dart';
import 'core/di/app_dependencies.dart';
import 'core/navigation/fade_route.dart';
import 'features/login/view/login_route.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _controller.forward();

    // O token salvo é lido durante a animação: a tela de login já abre sabendo
    // se mostra a entrada rápida, e o foco vai direto para o botão.
    Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 2200)),
      deps.loginFullDependencies.login.loadSaved(),
    ]).then((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(const LoginRoute()));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Creme do fundo da marca: o quadrado laranja do logo aparece inteiro.
      backgroundColor: const Color(0xFFFDF4E8),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // O logo já traz o nome ("u" + "food").
                Image.asset(AppBrand.logo, width: 200, height: 200),
                const SizedBox(height: 20),
                const Text(
                  'por ${AppBrand.company}',
                  style: TextStyle(color: Color(0xFF8A6A55), fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

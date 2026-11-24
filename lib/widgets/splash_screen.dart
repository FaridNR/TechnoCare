import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Splash Screen startup loading dengan logo Universitas Mulia,
/// animasi bouncing, kemudian bergulir ke atas dan latar belakang memudar.
class SplashScreen extends StatefulWidget {
  final Widget child;

  const SplashScreen({super.key, required this.child});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _bounceAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  bool _isAnimationDone = false;

  @override
  void initState() {
    super.initState();
    // Durasi total startup loading ~2.2 detik
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    // 1. Animasi Bouncing Logo pada rentang 50% - 72% dari durasi
    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.22)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.22, end: 0.92)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.92, end: 1.08)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.50, 0.72, curve: Curves.linear),
      ),
    );

    // 2. Animasi Gulir ke Atas pada rentang 72% - 100%
    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.0, -1.2),
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.72, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    // 3. Animasi Background Putih Memudar pada rentang 75% - 100%
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    _animController.forward().then((_) {
      if (mounted) {
        setState(() {
          _isAnimationDone = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAnimationDone) {
      return widget.child;
    }

    return Stack(
      children: [
        // Layar utama (Login/Main) sudah ter-render di latar belakang
        widget.child,

        // Overlay Splash Screen Putih
        AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            final bounceScale = (_animController.value >= 0.50 && _animController.value <= 0.72)
                ? _bounceAnimation.value
                : 1.0;

            return FadeTransition(
              opacity: _fadeAnimation,
              child: Container(
                color: Colors.white,
                width: double.infinity,
                height: double.infinity,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.scale(
                          scale: bounceScale,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(
                              'assets/images/logo_mulia.png',
                              fit: BoxFit.contain,
                              errorBuilder: (ctx, err, stack) => Image.network(
                                'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQnQ0xxseZhcKmUJItCDfgcn0RHx2ozmXA0SN2scIBj6g&s=10',
                                fit: BoxFit.contain,
                                errorBuilder: (ctx2, err2, stack2) => const Icon(
                                  Icons.school_rounded,
                                  size: 80,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'UNIVERSITAS MULIA',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'TechnoCare • Monitoring Fasilitas Kampus',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

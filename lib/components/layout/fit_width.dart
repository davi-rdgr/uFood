import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Ocupa a largura toda da área, como o quadro de pedidos.
///
/// Se a janela ficar mais estreita que [minWidth], o conteúdo mantém essa
/// largura e a página rola na horizontal, com a barra sempre visível e
/// arraste pelo mouse (a roda continua rolando na vertical).
///
/// O [child] recebe largura e altura limitadas, então pode ter a própria
/// rolagem vertical.
class FitWidth extends StatefulWidget {
  final double minWidth;
  final Widget child;

  const FitWidth({super.key, required this.minWidth, required this.child});

  @override
  State<FitWidth> createState() => _FitWidthState();
}

class _FitWidthState extends State<FitWidth> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= widget.minWidth) return widget.child;

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(dragDevices: {...PointerDeviceKind.values}),
          child: Scrollbar(
            controller: _controller,
            thumbVisibility: true,
            trackVisibility: true,
            notificationPredicate: (n) => n.depth == 0,
            child: SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: widget.minWidth,
                height: constraints.maxHeight,
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

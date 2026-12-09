import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _counter = 0;

/// Embeds the existing Lawyer Papers tool (papers, A4 preview, print, fees).
/// It runs on the same site origin, so its saved data stays the same.
class PapersFrame extends StatefulWidget {
  const PapersFrame({super.key, required this.url, required this.loading, required this.error});
  final String url;
  final Widget loading, error;

  @override
  State<PapersFrame> createState() => _PapersFrameState();
}

class _PapersFrameState extends State<PapersFrame> {
  late final String _viewType = 'inlaw-papers-frame-${_counter++}';
  bool _loaded = false, _failed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final frame = web.document.createElement('iframe') as web.HTMLIFrameElement;
      frame.src = widget.url;
      frame.style.border = 'none';
      frame.style.width = '100%';
      frame.style.height = '100%';
      frame.setAttribute('allow', 'clipboard-write; fullscreen');
      frame.setAttribute('title', 'Lawyer Papers');
      frame.addEventListener(
          'load',
          ((web.Event e) {
            if (mounted) setState(() => _loaded = true);
          }).toJS);
      return frame;
    });
    _timer = Timer(const Duration(seconds: 25), () {
      if (mounted && !_loaded) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.error;
    return Stack(
      children: [
        Positioned.fill(child: HtmlElementView(viewType: _viewType)),
        if (!_loaded) Positioned.fill(child: widget.loading),
      ],
    );
  }
}

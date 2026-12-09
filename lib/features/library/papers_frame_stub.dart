import 'package:flutter/widgets.dart';

/// Non-web platforms: the embedded view is not available yet.
class PapersFrame extends StatelessWidget {
  const PapersFrame({super.key, required this.url, required this.loading, required this.error});
  final String url;
  final Widget loading, error;

  @override
  Widget build(BuildContext context) => error;
}

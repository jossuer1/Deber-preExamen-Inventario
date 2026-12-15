import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../services/ai_service.dart';
import '../../../services/camera_service.dart';

class ProductScannerDialog extends StatefulWidget {
  const ProductScannerDialog({
    super.key,
    required this.camera,
    required this.ai,
  });

  final CameraService camera;
  final AIService ai;

  @override
  State<ProductScannerDialog> createState() => _ProductScannerDialogState();
}

class _ProductScannerDialogState extends State<ProductScannerDialog> {
  Uint8List? _photo;
  bool _busy = false;
  String? _error;

  Future<void> _choosePhoto({required bool useCamera}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await widget.camera.selectPhoto(useCamera: useCamera);
      if (photo != null) _photo = photo;
    } on FormatException catch (error) {
      _error = error.message;
    } on Exception {
      _error = 'No se pudo abrir la imagen. Prueba con otro archivo.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyze() async {
    final photo = _photo;
    if (photo == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final suggestion = await widget.ai.identifyProduct(photo);
      if (!mounted) return;
      if (suggestion.name == null &&
          suggestion.categoryId == null &&
          suggestion.unit == null) {
        _error = 'No se identificó el producto. Prueba con otra foto o usa el formulario manual.';
      } else {
        Navigator.pop(context, suggestion);
      }
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map ? details['code'] : null;
      _error = switch (code) {
        'daily_limit' =>
          'Alcanzaste el límite diario de análisis de tu negocio.',
        'provider_limit' =>
          'El servicio de IA alcanzó su límite. Inténtalo más tarde.',
        'provider_key_rejected' => 'El proveedor rechazó el acceso. Revisa la clave y la cuenta del servicio de IA.',
        'provider_model_unavailable' =>
          'El modelo de reconocimiento no está disponible.',
        'provider_request_rejected' =>
          'El servicio de IA rechazó la solicitud de análisis.',
        'invalid_suggestion' =>
          'La IA devolvió una sugerencia inválida. Puedes reintentar.',
        'recognition_timeout' =>
          'El análisis tardó demasiado. Reintenta o usa el formulario manual.',
        'image_too_large' => 'La imagen supera 1 MB.',
        'invalid_image' => 'Selecciona una imagen JPEG, PNG o WebP.',
        'ai_not_configured' =>
          'El reconocimiento aún requiere configuración en Supabase.',
        _ =>
          'No se pudo analizar la foto. Reintenta o usa el formulario manual.',
      };
    } on Exception {
      _error =
          'No se pudo analizar la foto. Reintenta o usa el formulario manual.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final photo = _photo;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Reconocer producto'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _choosePhoto(useCamera: false),
                      icon: const Icon(Icons.photo_outlined),
                      label: const Text('Elegir foto'),
                    ),
                    if (mobile)
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _choosePhoto(useCamera: true),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Tomar foto'),
                      ),
                  ],
                ),
                if (photo != null) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.memory(
                        photo,
                        height: 180,
                        fit: BoxFit.contain,
                        semanticLabel: 'Foto del producto',
                        errorBuilder: (_, _, _) =>
                            const Text('No se pudo mostrar la vista previa.'),
                      ),
                    ),
                  ),
                  const Text(
                    'Al analizar, la foto se enviará al servicio de IA configurado para sugerir los datos del producto.',
                  ),
                ],
                if (_error case final error?)
                  Semantics(liveRegion: true, child: Text(error)),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => Navigator.pop(context, const ProductSuggestion()),
            child: const Text('Formulario manual'),
          ),
          FilledButton(
            onPressed: _busy || photo == null ? null : _analyze,
            child: const Text('Analizar foto'),
          ),
        ],
      ),
    );
  }
}

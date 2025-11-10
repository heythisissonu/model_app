import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../bloc/model_viewer_bloc.dart';
import '../bloc/model_viewer_event.dart';
import '../bloc/model_viewer_state.dart';

class ModelViewerPage extends StatefulWidget {
  const ModelViewerPage({super.key});

  @override
  State<ModelViewerPage> createState() => _ModelViewerPageState();
}

class _ModelViewerPageState extends State<ModelViewerPage> {
  final TextEditingController _urlController = TextEditingController(
    text:
        'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Buggy/glTF/Buggy.gltf',
  );

  WebViewController? _controller;
  bool _isWebViewReady = false;
  String? _lastSyncedUrl;
  ModelControls? _lastSyncedControls;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _initWebView() async {
    final String htmlContent = await rootBundle.loadString(
      'assets/js/model_viewer.html',
    );

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..loadHtmlString(htmlContent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            setState(() {
              _isWebViewReady = true;
            });
          },
        ),
      );

    setState(() {
      _controller = controller;
    });
  }

  void _loadModel(String modelUrl) {
    if (!_isWebViewReady || _controller == null) return;

    final message = jsonEncode({'type': 'loadModel', 'url': modelUrl});
    _controller!.runJavaScript('window.postMessage($message, "*")');
  }

  void _updateModelControls(ModelControls controls) {
    if (!_isWebViewReady || _controller == null) return;

    final payload = jsonEncode({
      'type': 'updateControls',
      'rotationX': controls.rotationX,
      'rotationY': controls.rotationY,
      'rotationZ': controls.rotationZ,
      'zoom': controls.zoom,
    });
    _controller!.runJavaScript('window.postMessage($payload, "*")');
  }

  void _requestModelLoad() {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    _lastSyncedUrl = null;
    _lastSyncedControls = null;
    context.read<ModelViewerBloc>().add(LoadModel(modelUrl: url));
  }

  void _dispatchControlsUpdate({
    double? rotationX,
    double? rotationY,
    double? rotationZ,
    double? zoom,
  }) {
    final bloc = context.read<ModelViewerBloc>();
    final currentState = bloc.state;
    if (currentState is! ModelViewerLoaded) return;

    final controls = currentState.controls;
    bloc.add(
      UpdateModelControls(
        rotationX: rotationX ?? controls.rotationX,
        rotationY: rotationY ?? controls.rotationY,
        rotationZ: rotationZ ?? controls.rotationZ,
        zoom: zoom ?? controls.zoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('3D Model Viewer')),
      body: BlocConsumer<ModelViewerBloc, ModelViewerState>(
        listener: (context, state) {
          if (state is ModelViewerError) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.message)));
            return;
          }

          if (state is ModelViewerLoaded) {
            if (_lastSyncedUrl != state.modelUrl) {
              _loadModel(state.modelUrl);
              _lastSyncedUrl = state.modelUrl;
            }

            if (_lastSyncedControls != state.controls) {
              _updateModelControls(state.controls);
              _lastSyncedControls = state.controls;
            }
          }
        },
        builder: (context, state) {
          final controls = state is ModelViewerLoaded
              ? state.controls
              : ModelControls.initial;
          final slidersEnabled = state is ModelViewerLoaded;

          return Column(
            children: [
              _UrlInput(
                controller: _urlController,
                onSubmit: _requestModelLoad,
                isLoading: state is ModelViewerLoading,
              ),
              Expanded(
                child: _ViewerSurface(
                  controller: _controller,
                  isReady: _isWebViewReady,
                  overlayState: state,
                ),
              ),
              _ControlsPanel(
                controls: controls,
                enabled: slidersEnabled,
                onRotationXChanged: (value) =>
                    _dispatchControlsUpdate(rotationX: value),
                onRotationYChanged: (value) =>
                    _dispatchControlsUpdate(rotationY: value),
                onRotationZChanged: (value) =>
                    _dispatchControlsUpdate(rotationZ: value),
                onZoomChanged: (value) => _dispatchControlsUpdate(zoom: value),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UrlInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool isLoading;

  const _UrlInput({
    required this.controller,
    required this.onSubmit,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Model URL (.gltf / .glb)',
                hintText: 'https://example.com/model.gltf',
              ),
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: isLoading ? null : onSubmit,
            icon: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow),
            label: const Text('Load'),
          ),
        ],
      ),
    );
  }
}

class _ViewerSurface extends StatelessWidget {
  final WebViewController? controller;
  final bool isReady;
  final ModelViewerState overlayState;

  const _ViewerSurface({
    required this.controller,
    required this.isReady,
    required this.overlayState,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (controller == null) {
      content = const Center(child: CircularProgressIndicator());
    } else {
      content = WebViewWidget(controller: controller!);
    }

    return Stack(
      children: [
        content,
        if (overlayState is ModelViewerLoading)
          const ColoredBox(
            color: Colors.black26,
            child: Center(child: CircularProgressIndicator()),
          ),
        if (!isReady)
          const ColoredBox(
            color: Colors.black12,
            child: Center(child: CircularProgressIndicator()),
          ),
        if (overlayState is ModelViewerError)
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.5),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  (overlayState as ModelViewerError).message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ControlsPanel extends StatelessWidget {
  final ModelControls controls;
  final bool enabled;
  final ValueChanged<double> onRotationXChanged;
  final ValueChanged<double> onRotationYChanged;
  final ValueChanged<double> onRotationZChanged;
  final ValueChanged<double> onZoomChanged;

  const _ControlsPanel({
    required this.controls,
    required this.enabled,
    required this.onRotationXChanged,
    required this.onRotationYChanged,
    required this.onRotationZChanged,
    required this.onZoomChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _ControlSlider(
            label: 'Rotate X',
            value: controls.rotationX,
            min: 0,
            max: 360,
            enabled: enabled,
            onChanged: onRotationXChanged,
          ),
          _ControlSlider(
            label: 'Rotate Y',
            value: controls.rotationY,
            min: 0,
            max: 360,
            enabled: enabled,
            onChanged: onRotationYChanged,
          ),
          _ControlSlider(
            label: 'Rotate Z',
            value: controls.rotationZ,
            min: 0,
            max: 360,
            enabled: enabled,
            onChanged: onRotationZChanged,
          ),
          _ControlSlider(
            label: 'Zoom',
            value: controls.zoom,
            min: 2,
            max: 12,
            enabled: enabled,
            onChanged: onZoomChanged,
          ),
        ],
      ),
    );
  }
}

class _ControlSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _ControlSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ${value.toStringAsFixed(0)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: (max - min).round(),
          label: value.toStringAsFixed(0),
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

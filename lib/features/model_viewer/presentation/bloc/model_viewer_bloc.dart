import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import 'model_viewer_event.dart';
import 'model_viewer_state.dart';

class ModelViewerBloc extends Bloc<ModelViewerEvent, ModelViewerState> {
  static const _supportedExtensions = ['.gltf', '.glb'];

  ModelViewerBloc() : super(const ModelViewerInitial()) {
    on<LoadModel>(_onLoadModel);
    on<UpdateModelControls>(_onUpdateModelControls);
  }

  Future<void> _onLoadModel(
    LoadModel event,
    Emitter<ModelViewerState> emit,
  ) async {
    emit(const ModelViewerLoading());

    final validatedUri = _validateUri(event.modelUrl);
    if (validatedUri == null) {
      emit(
        const ModelViewerError(
          message:
              'Enter a valid https:// URL that points to a .gltf or .glb asset.',
        ),
      );
      return;
    }

    try {
      final response = await http
          .head(validatedUri)
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              throw TimeoutException('Timed out while checking the model URL.');
            },
          );

      if (response.statusCode >= 400) {
        emit(
          ModelViewerError(
            message:
                'Unable to reach the model (${response.statusCode}). Check the URL and try again.',
          ),
        );
        return;
      }

      emit(
        ModelViewerLoaded(
          modelUrl: validatedUri.toString(),
          controls: ModelControls.initial,
        ),
      );
    } on TimeoutException catch (e) {
      emit(ModelViewerError(message: e.message ?? 'Request timed out.'));
    } catch (e) {
      emit(ModelViewerError(message: 'Failed to load model: $e'));
    }
  }

  void _onUpdateModelControls(
    UpdateModelControls event,
    Emitter<ModelViewerState> emit,
  ) {
    final currentState = state;
    if (currentState is! ModelViewerLoaded) return;

    final updatedControls = currentState.controls.copyWith(
      rotationX: event.rotationX,
      rotationY: event.rotationY,
      rotationZ: event.rotationZ,
      zoom: event.zoom,
    );

    emit(currentState.copyWith(controls: updatedControls));
  }

  Uri? _validateUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    final candidate = Uri.tryParse(trimmed);

    if (candidate == null ||
        !(candidate.hasScheme &&
            (candidate.scheme == 'https' || candidate.scheme == 'http')) ||
        !candidate.isAbsolute) {
      return null;
    }

    final lowerPath = candidate.path.toLowerCase();
    final hasSupportedExtension = _supportedExtensions.any(
      (extension) => lowerPath.endsWith(extension),
    );

    if (!hasSupportedExtension) {
      return null;
    }

    return candidate;
  }
}

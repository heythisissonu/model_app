import 'package:equatable/equatable.dart';

abstract class ModelViewerState extends Equatable {
  const ModelViewerState();

  @override
  List<Object?> get props => [];
}

class ModelViewerInitial extends ModelViewerState {
  const ModelViewerInitial();
}

class ModelViewerLoading extends ModelViewerState {
  const ModelViewerLoading();
}

class ModelControls extends Equatable {
  final double rotationX;
  final double rotationY;
  final double rotationZ;
  final double zoom;

  static const ModelControls initial = ModelControls(
    rotationX: 0,
    rotationY: 0,
    rotationZ: 0,
    zoom: 5,
  );

  const ModelControls({
    required this.rotationX,
    required this.rotationY,
    required this.rotationZ,
    required this.zoom,
  });

  ModelControls copyWith({
    double? rotationX,
    double? rotationY,
    double? rotationZ,
    double? zoom,
  }) {
    return ModelControls(
      rotationX: rotationX ?? this.rotationX,
      rotationY: rotationY ?? this.rotationY,
      rotationZ: rotationZ ?? this.rotationZ,
      zoom: zoom ?? this.zoom,
    );
  }

  @override
  List<Object?> get props => [rotationX, rotationY, rotationZ, zoom];
}

class ModelViewerLoaded extends ModelViewerState {
  final String modelUrl;
  final ModelControls controls;

  const ModelViewerLoaded({
    required this.modelUrl,
    this.controls = ModelControls.initial,
  });

  ModelViewerLoaded copyWith({String? modelUrl, ModelControls? controls}) {
    return ModelViewerLoaded(
      modelUrl: modelUrl ?? this.modelUrl,
      controls: controls ?? this.controls,
    );
  }

  @override
  List<Object?> get props => [modelUrl, controls];
}

class ModelViewerError extends ModelViewerState {
  final String message;

  const ModelViewerError({required this.message});

  @override
  List<Object?> get props => [message];
}

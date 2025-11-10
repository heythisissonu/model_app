import 'package:equatable/equatable.dart';

abstract class ModelViewerEvent extends Equatable {
  const ModelViewerEvent();

  @override
  List<Object?> get props => [];
}

class LoadModel extends ModelViewerEvent {
  final String modelUrl;

  const LoadModel({required this.modelUrl});

  @override
  List<Object?> get props => [modelUrl];
}

class UpdateModelControls extends ModelViewerEvent {
  final double rotationX;
  final double rotationY;
  final double rotationZ;
  final double zoom;

  const UpdateModelControls({
    required this.rotationX,
    required this.rotationY,
    required this.rotationZ,
    required this.zoom,
  });

  @override
  List<Object?> get props => [rotationX, rotationY, rotationZ, zoom];
}

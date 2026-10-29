class ImageSize {
  const ImageSize(this.width, this.height)
    : assert(width > 0 && height > 0, 'A imagem precisa ter tamanho positivo');

  final double width;
  final double height;

  @override
  bool operator ==(Object other) =>
      other is ImageSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);
}

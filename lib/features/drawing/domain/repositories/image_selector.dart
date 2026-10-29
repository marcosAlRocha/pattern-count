abstract interface class ImageSelector {
  /// Retorna o caminho da imagem escolhida ou `null` se o usuário cancelar.
  Future<String?> pickFromGallery();
}

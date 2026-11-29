class ApiConfig {
  static const String baseUrl = "https://backend-dzikri-team.vercel.app";

  static const String login = "$baseUrl/api/auth/login";
  static const String register = "$baseUrl/api/auth/register";

  static const String categories = "$baseUrl/api/categories";
  static const String products = "$baseUrl/api/products";
  static const String transactions = "$baseUrl/api/transactions";

  static String productImage(String? image) {
    if (image == null || image.isEmpty) {
      return "";
    }

    final imageUri = Uri.tryParse(image);
    if (imageUri != null &&
        (imageUri.scheme == "http" || imageUri.scheme == "https")) {
      return image;
    }

    return "$baseUrl/uploads/$image";
  }
}

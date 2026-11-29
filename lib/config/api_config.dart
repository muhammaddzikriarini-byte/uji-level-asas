class ApiConfig {
  static const String baseUrl = "http://localhost:5000";

  static const String login = "$baseUrl/api/auth/login";
  static const String register = "$baseUrl/api/auth/register";

  static const String categories = "$baseUrl/api/categories";
  static const String products = "$baseUrl/api/products";
  static const String transactions = "$baseUrl/api/transactions";

  static String productImage(String? filename) {
    if (filename == null || filename.isEmpty) {
      return "";
    }

    return "$baseUrl/uploads/$filename";
  }
}

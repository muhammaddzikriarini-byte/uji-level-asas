import 'package:atk_store/config/api_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses Cloudinary URLs directly', () {
    const imageUrl =
        'https://res.cloudinary.com/example/image/upload/product.jpg';

    expect(ApiConfig.productImage(imageUrl), imageUrl);
  });

  test('keeps resolving legacy image filenames from the API', () {
    expect(
      ApiConfig.productImage('product.jpg'),
      '${ApiConfig.baseUrl}/uploads/product.jpg',
    );
  });
}

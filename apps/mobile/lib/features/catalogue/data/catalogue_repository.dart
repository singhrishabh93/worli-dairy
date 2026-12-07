import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/endpoints/endpoints.dart';
import 'product.dart';

class CatalogueRepository {
  CatalogueRepository(this._dio);
  final Dio _dio;

  Future<List<Product>> getProducts() async {
    try {
      final res = await _dio.get(Endpoints.products);
      final list = (res.data['products'] as List)
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return list;
    } catch (e) {
      throw Failure.from(e);
    }
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../models/bubble_model.dart';

class BubbleRemoteDataSource {
  final http.Client client;

  BubbleRemoteDataSource({required this.client});

  Future<BubbleModel> createBubble({
    required String accessToken,
    required String body,
    required String breathType,
    required double latitude,
    required double longitude,
    String? poiId,
    List<String>? base64Images,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/api/bubbles');

    final requestBody = {
      'body': body,
      'breath_type': breathType,
      'latitude': latitude,
      'longitude': longitude,
      if (poiId != null) 'poi_id': poiId,
      if (base64Images != null && base64Images.isNotEmpty)
        'images': base64Images,
    };

    final response = await client.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: json.encode(requestBody),
    );

    if (response.statusCode == 201) {
      return BubbleModel.fromJson(
        json.decode(response.body) as Map<String, dynamic>,
      );
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized: Access token expired or invalid');
    } else if (response.statusCode == 403) {
      throw Exception('Forbidden: User account required for posting bubbles');
    } else if (response.statusCode == 422) {
      final errorData = json.decode(response.body) as Map<String, dynamic>;
      final errors = errorData['errors'] as List?;
      throw Exception('Validation error: ${errors?.join(', ') ?? 'Unknown error'}');
    } else {
      throw Exception('Failed to create bubble: ${response.statusCode}');
    }
  }

  Future<List<BubbleModel>> getBubbles({
    String? accessToken,
    double? swLat,
    double? swLng,
    double? neLat,
    double? neLng,
    String? breathType,
  }) async {
    final queryParams = <String, String>{};

    if (swLat != null) queryParams['sw_lat'] = swLat.toString();
    if (swLng != null) queryParams['sw_lng'] = swLng.toString();
    if (neLat != null) queryParams['ne_lat'] = neLat.toString();
    if (neLng != null) queryParams['ne_lng'] = neLng.toString();
    if (breathType != null) queryParams['breath_type'] = breathType;

    final url = Uri.parse('${ApiConstants.baseUrl}/api/bubbles')
        .replace(queryParameters: queryParams);

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    };

    final response = await client.get(url, headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> jsonList = json.decode(response.body) as List;
      return jsonList
          .map((json) => BubbleModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to fetch bubbles: ${response.statusCode}');
    }
  }

  Future<void> deleteBubble({
    required String accessToken,
    required String id,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/api/bubbles/$id');

    final response = await client.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode == 204) {
      return;
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized: Access token expired or invalid');
    } else if (response.statusCode == 403) {
      throw Exception('Forbidden: Not authorized to delete this bubble');
    } else if (response.statusCode == 404) {
      throw Exception('Bubble not found');
    } else {
      throw Exception('Failed to delete bubble: ${response.statusCode}');
    }
  }
}

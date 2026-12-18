import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'backend_server_settings.dart';
import 'analysis_dto.dart';

class AnalysisApiException implements Exception {
  final String message;
  final int? statusCode;

  const AnalysisApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AnalysisApi {
  final String? baseUrl;
  final Duration timeout;
  final Duration translationTimeout;
  final http.Client? translationClient;

  AnalysisApi({
    this.baseUrl,
    this.timeout = const Duration(seconds: 360),
    this.translationTimeout = const Duration(seconds: 120),
    this.translationClient,
  });

  Future<AnalysisDto> analyze({
    required String imagePath,
    required double heightCm,
    required double weightKg,
    required String gender,
    required int age,
    required String activity,
    required String goal,
    required String language,
  }) async {
    final configuredBaseUrl =
        baseUrl ?? await BackendServerSettings.loadBaseUrl();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/analyze',
      ),
    );
    request.fields.addAll({
      'height_cm': heightCm.toString(),
      'weight_kg': weightKg.toString(),
      'gender': gender,
      'age': age.toString(),
      'activity': activity,
      'goal': goal,
      'language': language,
    });
    request.files.add(await http.MultipartFile.fromPath('file', imagePath));

    try {
      final streamed = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message = 'Cererea API a eșuat (${response.statusCode}).';
        try {
          final body = jsonDecode(response.body) as Map;
          message = body['detail']?.toString() ?? message;
        } catch (_) {}
        throw AnalysisApiException(message, statusCode: response.statusCode);
      }
      return AnalysisDto.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw const AnalysisApiException(
        'Serverul nu a răspuns la timp. Verifică conexiunea și backend-ul.',
      );
    } on AnalysisApiException {
      rethrow;
    } catch (_) {
      throw const AnalysisApiException(
        'Nu se poate conecta la server. Verifică internetul și adresa API.',
      );
    }
  }

  Future<AnalysisTranslationDto> translate({
    required String targetLanguage,
    required String visualObservations,
    required String mealPlan,
    required String workoutPlan,
    required String physiqueType,
  }) async {
    try {
      final configuredBaseUrl =
          baseUrl ?? await BackendServerSettings.loadBaseUrl();
      final uri = Uri.parse(
        '${configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/translate',
      );
      final headers = const {'Content-Type': 'application/json'};
      final body = jsonEncode({
        'target_language': targetLanguage,
        'visual_observations': visualObservations,
        'meal_plan': mealPlan,
        'workout_plan': workoutPlan,
        'physique_type': physiqueType,
      });
      final response =
          await (translationClient?.post(uri, headers: headers, body: body) ??
                  http.post(uri, headers: headers, body: body))
              .timeout(translationTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AnalysisApiException(
          'Translation request failed (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      return AnalysisTranslationDto.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('TRANSLATE ERROR: $e');
      if (e is TimeoutException) {
        throw const AnalysisApiException('The translation request timed out.');
      }
      if (e is AnalysisApiException) rethrow;
      throw const AnalysisApiException(
        'The translation service is unavailable.',
      );
    }
  }
}

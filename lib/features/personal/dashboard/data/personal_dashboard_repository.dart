import '../../../../core/network/api_client.dart';
import 'personal_dashboard_summary.dart';

class PersonalDashboardRepository {
  PersonalDashboardRepository(this._apiClient);

  final ApiClient _apiClient;

  /// 個人用ダッシュボードの集計データを取得する
  Future<PersonalDashboardSummary> fetchSummary({
    int? year,
    String period = 'all',
  }) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/personal_transactions/summary',
      queryParameters: {'year': ?year, 'period': period},
    );

    final responseData = response.data;

    if (responseData == null) {
      throw const FormatException('ダッシュボードの集計データを取得できませんでした。');
    }

    return PersonalDashboardSummary.fromResponse(responseData);
  }
}

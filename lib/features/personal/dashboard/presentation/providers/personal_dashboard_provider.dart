import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../data/personal_dashboard_repository.dart';
import '../../data/personal_dashboard_summary.dart';

// 個人用ダッシュボードRepository
final personalDashboardRepositoryProvider =
    Provider<PersonalDashboardRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);

      return PersonalDashboardRepository(apiClient);
    });

// 個人用ダッシュボード集計データ（全期間）
final personalDashboardSummaryProvider =
    FutureProvider.autoDispose<PersonalDashboardSummary>((ref) async {
      final repository = ref.watch(personalDashboardRepositoryProvider);

      return repository.fetchSummary();
    });

// 期間指定の個人用ダッシュボード集計データ
final personalDashboardSummaryByPeriodProvider = FutureProvider.autoDispose
    .family<PersonalDashboardSummary, String>((ref, period) async {
      final repository = ref.watch(personalDashboardRepositoryProvider);

      return repository.fetchSummary(period: period);
    });

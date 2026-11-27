import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/admin_offering.dart';
import '../../domain/students_admin_rules.dart';
import '../../students_admin_providers.dart';

part 'admin_offerings_view_model.g.dart';

/// The offerings list of the Students Admin (code, title, year, term), one
/// page at a time.
@riverpod
class AdminOfferingsViewModel extends _$AdminOfferingsViewModel {
  int _request = 0;

  @override
  Future<Paged<AdminOffering>> build() => _load(1);

  Future<Paged<AdminOffering>> _load(int page) async {
    final result = await ref.read(listAdminOfferingsProvider)(
      page: page,
      pageSize: adminOfferingsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<AdminOffering>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}

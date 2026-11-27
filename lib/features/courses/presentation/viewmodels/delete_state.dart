import 'package:flutter/foundation.dart';

/// The state of a "delete one row" ViewModel: busy while the request runs, and
/// a fixed message when it failed. A successful delete reloads the list.
@immutable
class DeleteState {
  const DeleteState({this.busy = false, this.errorMessage});

  final bool busy;
  final String? errorMessage;

  @override
  bool operator ==(Object other) =>
      other is DeleteState &&
      other.busy == busy &&
      other.errorMessage == errorMessage;

  @override
  int get hashCode => Object.hash(busy, errorMessage);
}

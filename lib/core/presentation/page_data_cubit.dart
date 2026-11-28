import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class PageDataState<T> {
  const PageDataState();
}

class PageDataLoading<T> extends PageDataState<T> {
  const PageDataLoading();
}

class PageDataLoaded<T> extends PageDataState<T> {
  const PageDataLoaded(this.data);
  final T data;
}

class PageDataError<T> extends PageDataState<T> {
  const PageDataError(this.message);
  final String message;
}

/// Loads one page's data and reloads it whenever [changes] ticks
/// (any operation saved anywhere in the app).
class PageDataCubit<T> extends Cubit<PageDataState<T>> {
  PageDataCubit(this._loader, this._changes) : super(PageDataLoading<T>()) {
    _changes.addListener(load);
  }

  final Future<T> Function() _loader;
  final Listenable _changes;

  Future<void> load() async {
    // Keep showing the old data while reloading.
    if (state is! PageDataLoaded<T>) emit(PageDataLoading<T>());
    try {
      final data = await _loader();
      if (!isClosed) emit(PageDataLoaded<T>(data));
    } catch (e) {
      if (!isClosed) emit(PageDataError<T>(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _changes.removeListener(load);
    return super.close();
  }
}

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';

import '../service_bloc.dart';

part 'pagination_service_event.dart';

/// Type define function for increase page.
typedef PageIncrement<PageType, ResponseData> = PageType Function(
    PageType previousPage, ResponseData responseData);

/// Type define function for rest page.
typedef PageReset<PageType> = PageType Function();

/// Type define function for update has next page boolean.
typedef PageUpdateHasNextPage<ResponseData> = bool Function(
    ResponseData responseData);

/// Immutable snapshot of a pagination's page values. Used both as the committed
/// value and as an in-flight overlay, so the pagination can "roll back" simply by
/// discarding the overlay reference.
@immutable
class _PaginationSnapshot<PageType> {
  const _PaginationSnapshot({required this.page, required this.hasNextPage});

  /// The page number / id of this snapshot.
  final PageType page;

  /// Whether there are more pages after [page].
  final bool hasNextPage;
}

/// Base pagination class implemented with delegate class style. [Pagination]
/// handles all page modification.
abstract class Pagination<PageType, ResponseData> {
  /// Constructor for creating a [Pagination]
  ///
  /// {@template pagination_constructor}
  /// [initialPage] used when first [PaginationServiceRequested] or
  /// [onReloadResetPage] before request when [PaginationServiceRequested] with
  /// [PaginationReload].
  ///
  /// [onIncreasePage] handles next page increment when
  /// [PaginationServiceRequested] without [PaginationReload] is added after first
  /// call.
  ///
  /// [onReloadResetPage] handles reset page when [PaginationServiceRequested] with
  /// [PaginationReload] is added.
  ///
  /// [onUpdateHasNextPage] handles updating is pagination still have data left
  /// after each [PaginationServiceRequested] is completed.
  /// {@endtemplate}
  Pagination({
    required PageType initialPage,
    required this.onIncreasePage,
    required this.onReloadResetPage,
    required this.onUpdateHasNextPage,
  })  : _initialPage = initialPage,
        _committed = _PaginationSnapshot<PageType>(
          page: initialPage,
          hasNextPage: true,
        );

  /// Initial page number / id for pagination service.
  final PageType _initialPage;

  /// Getter for initial page number / id.
  PageType get initialPage => _initialPage;

  /// Immutable committed snapshot of the page values. It is only replaced when a
  /// request succeeds so that a cancelled or failed request never corrupts it.
  _PaginationSnapshot<PageType> _committed;

  /// Immutable in-flight overlay snapshot. When present it is reported through
  /// [page] and [hasNextPage]; when the request is cancelled or fails it is
  /// simply discarded (set to `null`) which rolls back to [_committed].
  _PaginationSnapshot<PageType>? _pending;

  /// Getter for current page number / id.
  ///
  /// Returns the in-flight page while a request is being processed, otherwise
  /// the committed page.
  ///
  /// Note: a `null` check on [_pending] is used instead of `??` because
  /// [PageType] may legitimately be `null` (cursor based pagination).
  PageType get page => _pending != null ? _pending!.page : _committed.page;

  /// Getter for has next page boolean flag.
  bool get hasNextPage =>
      _pending != null ? _pending!.hasNextPage : _committed.hasNextPage;

  /// Injection function for implementing page increment.
  final PageIncrement<PageType, ResponseData> onIncreasePage;

  /// Injection function for implementing reload page reset.
  final PageReset<PageType> onReloadResetPage;

  /// Injection function for implementing update has next page.
  final PageUpdateHasNextPage<ResponseData> onUpdateHasNextPage;

  /// Prepares the next page for an increment request as an overlay without
  /// committing it.
  ///
  /// The target is derived from the committed page, so it is idempotent when a
  /// request is retried after being cancelled or failing.
  void _beginIncrement(ResponseData committedData) {
    _pending = _PaginationSnapshot<PageType>(
      page: onIncreasePage(_committed.page, committedData),
      hasNextPage: _committed.hasNextPage,
    );
  }

  /// Prepares a reload request. The page is reset to [onReloadResetPage] and
  /// [hasNextPage] is reported as `true`, but nothing is committed until the
  /// request succeeds.
  void _beginReload() {
    _pending = _PaginationSnapshot<PageType>(
      page: onReloadResetPage(),
      hasNextPage: true,
    );
  }

  /// Discards any prepared (in-flight) overlay. Called when a request fails so
  /// [page] and [hasNextPage] fall back to the committed values.
  void _clearPending() {
    _pending = null;
  }

  /// Computes [hasNextPage] for a completed [responseData] without committing
  /// it.
  ///
  /// The value is computed before the request commits anything, so a throwing
  /// [onUpdateHasNextPage] cannot leave a committed page without its
  /// [hasNextPage] value.
  bool _nextHasNextPage(ResponseData responseData) =>
      onUpdateHasNextPage(responseData);

  /// Commits [requestedPage] and [hasNextPage] as the new committed page values
  /// after a successful request and drops the overlay.
  void _commitPage(PageType requestedPage, bool hasNextPage) {
    _committed = _PaginationSnapshot<PageType>(
      page: requestedPage,
      hasNextPage: hasNextPage,
    );
    _pending = null;
  }
}

/// Number based pagination class implemented with delegate class style.
/// [NumberBasedPagination] handles all number based page modification.
class NumberBasedPagination<ResponseData>
    extends Pagination<num, ResponseData> {
  /// Constructor for creating a [NumberBasedPagination]
  ///
  /// {@macro pagination_constructor}
  NumberBasedPagination({
    super.initialPage = 0,
    PageIncrement<num, ResponseData>? onIncreasePage,
    PageReset<num>? onResetPage,
    required super.onUpdateHasNextPage,
  }) : super(
          onIncreasePage: onIncreasePage ??
              (previousPage, responseData) => previousPage + 1,
          onReloadResetPage: onResetPage ?? () => initialPage,
        );
}

/// Cursor based pagination class implemented with delegate class style.
/// [CursorBasedPagination] handles all cursor based page modification.
class CursorBasedPagination<ResponseData>
    extends Pagination<String?, ResponseData> {
  /// Constructor for creating a [CursorBasedPagination]
  ///
  /// {@macro pagination_constructor}
  CursorBasedPagination({
    super.initialPage,
    required super.onIncreasePage,
    PageReset<String?>? onResetPage,
    required super.onUpdateHasNextPage,
  }) : super(onReloadResetPage: onResetPage ?? () => initialPage);
}

/// Type define function for migrate pagination response data.
typedef PaginationResponseDataMigration<ResponseData> = FutureOr<ResponseData>
    Function(ResponseData previousResponseData, ResponseData responseData);

/// Type define function for reset pagination response data.
typedef PaginationResponseDataReset<ResponseData> = FutureOr<ResponseData>
    Function();

/// Base pagination response data holder and processor.
/// [PaginationResponseData] handles storing data and process data.
abstract class PaginationResponseData<ResponseData> {
  /// Constructor for creating pagination response data.
  ///
  /// {@template pagination_response_data_constructor}
  /// [initialData] used when initial or [onReloadResetResponseData]
  /// before request when [PaginationServiceRequested] with [PaginationReload].
  ///
  /// [onMergingResponseData] handles data migration when any request complete
  /// without error.
  ///
  /// [onReloadResetResponseData] handles reset response data when
  /// [PaginationServiceRequested] with [PaginationReload] is added.
  /// {@endtemplate}
  PaginationResponseData({
    required ResponseData initialData,
    required this.onMergingResponseData,
    PaginationResponseDataReset? onReloadResetResponseData,
  })  : _initialData = initialData,
        _committed = initialData,
        // [PaginationResponseDataReset] is declared as a `FutureOr` but the
        // reset callback is intentionally invoked synchronously (see
        // [_beginResetOverlay]), so an asynchronous callback is rejected here.
        // Supporting asynchronous resets also requires guarding the reset
        // overlay preparation, otherwise a superseded reload could re-install
        // its stale reset data.
        onReloadResetResponseData = (onReloadResetResponseData ??
            () => initialData) as ResponseData Function();

  /// Initial response data which is used for resetting the committed data.
  final ResponseData _initialData;

  /// Getter for initial response data.
  ResponseData get initialData => _initialData;

  /// Committed merged response data. It is only replaced when a request
  /// succeeds so a cancelled or failed request never corrupts it.
  ResponseData _committed;

  /// In-flight reset overlay used during a reload (holds the reset data).
  /// Discarded when the request is cancelled or fails, which rolls back to
  /// [_committed].
  ResponseData? _pendingData;

  /// Whether [_pendingData] holds a value.
  ///
  /// [ResponseData] itself may be nullable (for example an object response data
  /// with a `null` initial data), so `null` cannot be used to mean "no overlay"
  /// and a plain `_pendingData ?? _committed` would be wrong.
  bool _hasPendingData = false;

  /// Getter for merged response data.
  ///
  /// Returns the in-flight (reload) reset data while a reload is being
  /// processed, otherwise the committed data.
  ResponseData get mergedData =>
      _hasPendingData ? _pendingData as ResponseData : _committed;

  /// Getter for the committed merged response data, ignoring any in-flight
  /// overlay. Page increments must be based on this value.
  ResponseData get _committedData => _committed;

  /// Function for implementation of merging response data. All data merging
  /// must be done within this function.
  final PaginationResponseDataMigration<ResponseData> onMergingResponseData;

  /// Function for implementation of resetting [_committed] when event is
  /// [PaginationReload].
  ///
  /// The callback is invoked synchronously, so the reset overlay can be prepared
  /// without an `await` (see the constructor cast and [_beginResetOverlay]).
  final ResponseData Function() onReloadResetResponseData;

  /// Prepares a reload reset overlay: computes the reset data without
  /// committing it.
  ///
  /// [onReloadResetResponseData] is synchronous (see the constructor cast), so
  /// the overlay is installed without an `await` and cannot be interleaved by a
  /// superseding event.
  void _beginResetOverlay() {
    _pendingData = onReloadResetResponseData();
    _hasPendingData = true;
  }

  /// Discards any reset overlay so [mergedData] falls back to the committed
  /// data. Called when a request fails.
  void _clearResetOverlay() {
    _pendingData = null;
    _hasPendingData = false;
  }

  /// Computes the merged data of an increment / first load request, without
  /// committing it.
  ///
  /// The result is returned instead of being assigned so the caller can verify
  /// that the request is still current after awaiting [onMergingResponseData]
  /// (which may be asynchronous) before committing it.
  FutureOr<ResponseData> _mergedWith(ResponseData responseData) =>
      onMergingResponseData(_committed, responseData);

  /// Computes the merged data of a successful reload request by merging
  /// [responseData] into the reset overlay, without committing it.
  ///
  /// Like [_mergedWith], the result is returned so it can be discarded when the
  /// request was cancelled while merging.
  FutureOr<ResponseData> _mergedReloadReset(ResponseData responseData) =>
      onMergingResponseData(
        _hasPendingData ? _pendingData as ResponseData : _committed,
        responseData,
      );

  /// Commits [data] as the new merged data and drops any reset overlay.
  void _commit(ResponseData data) {
    _committed = data;
    _clearResetOverlay();
  }
}

/// List pagination response data holder and processor.
/// [PaginationListResponseData] handles storing list response data and process
/// list response data.
class PaginationListResponseData<ResponseData>
    extends PaginationResponseData<List<ResponseData>> {
  /// Constructor for creating list pagination response data.
  ///
  /// {@macro pagination_response_data_constructor}
  PaginationListResponseData({
    super.initialData = const [],
    PaginationResponseDataMigration<List<ResponseData>>? onMergingResponseData,
    super.onReloadResetResponseData,
  }) : super(
            onMergingResponseData: onMergingResponseData ??
                (previousResponseData, responseData) =>
                    previousResponseData.cast<ResponseData>().toList()
                      ..addAll(responseData));
}

/// Object pagination response data holder and processor.
/// [PaginationObjectResponseData] handles storing object response data and
/// process object response data.
class PaginationObjectResponseData<ResponseData>
    extends PaginationResponseData<ResponseData> {
  /// Constructor for creating object pagination response data.
  ///
  /// {@macro pagination_response_data_constructor}
  PaginationObjectResponseData({
    required super.initialData,
    required super.onMergingResponseData,
    super.onReloadResetResponseData,
  });
}

/// Base class for pagination service implement with bloc architecture.
///
/// Each [PaginationServiceBloc] should create a unique event class extending
/// [PaginationServiceRequested]
///
/// Each [PaginationServiceBloc] should only return a single base type as
/// response type.
abstract class PaginationServiceBloc<
        PaginationServiceRequestedEvent extends PaginationServiceRequested,
        ResponseData,
        PageType>
    extends ServiceBloc<PaginationServiceRequestedEvent, ResponseData> {
  /// Constructor for creating [PaginationServiceBloc].
  ///
  /// Parameter [eventTransformer] can be used for handing complex concurrent
  /// event with different handling strategies.
  /// Check out [bloc_concurrency](https://pub.dev/packages/bloc_concurrency)
  /// for more detail.
  PaginationServiceBloc({
    required Pagination<PageType, ResponseData> pagination,
    required PaginationResponseData<ResponseData> paginationResponseData,
    super.eventTransformer,
  })  : _pagination = pagination,
        _paginationResponseData = paginationResponseData;

  /// Pagination which is used to handle page store, modify and reset.
  final Pagination<PageType, ResponseData> _pagination;

  /// Getter for pagination.
  Pagination<PageType, ResponseData> get pagination => _pagination;

  /// Pagination response data which is used to handle response data
  /// store, migration and reset.
  final PaginationResponseData<ResponseData> _paginationResponseData;

  /// Getter for pagination response data.
  PaginationResponseData<ResponseData> get paginationResponseData =>
      _paginationResponseData;

  /// Is first loaded boolean flag which is useful for page incrementation when
  /// [PaginationServiceRequested] is added. This is the committed value.
  bool _committedIsFirstLoaded = true;

  /// In-flight overlay value for [isFirstLoaded] reported while a reload request
  /// is in progress (a reload behaves like a first load). Discarded (set to
  /// `null`) to roll back to [_committedIsFirstLoaded].
  bool? _pendingIsFirstLoaded;

  /// Getter for is first loaded boolean flag
  bool get isFirstLoaded => _pendingIsFirstLoaded ?? _committedIsFirstLoaded;

  /// Monotonically increasing token of the most recently started request.
  ///
  /// [Emitter.isDone] is only reliable when the event transformer cancels the
  /// emitter of a superseded event (which `bloc_concurrency`'s `restartable`
  /// does). Comparing against this token additionally protects against
  /// transformers which keep a previous handler running, and against a newer
  /// request committing while this one is awaiting a user supplied
  /// asynchronous merge / reset callback.
  int _requestVersion = 0;

  /// Overrode [add] function from [Bloc] to prevent
  ///
  /// * A [StateError] will be thrown if non [PaginationReload]
  /// events is getting added when [hasNextPage] is false.
  @override
  void add(PaginationServiceRequestedEvent event) {
    // if request is not a reload request and there is no more data in server.
    if (event is! PaginationReload && !_pagination.hasNextPage) {
      final eventType = event.runtimeType;
      throw StateError(
        '''add($eventType) was called when hasNextPage is false.\n'''
        '''Make sure to request next page when hasNextPage is true''',
      );
    }

    super.add(event);
  }

  /// Function for handling reset data or page increment before request.
  @override
  @mustCallSuper
  FutureOr<void> onPreRequest(
      PaginationServiceRequestedEvent event, Emitter<ServiceState> emit) async {
    if (event is PaginationReload) {
      await onReloadReset();
    } else if (!_committedIsFirstLoaded) {
      // Increment: base on committed data and prepare the next page as an
      // overlay. Dropping any stale reload overlay ensures a cancelled reload is
      // correctly superseded by appending to the committed data.
      _paginationResponseData._clearResetOverlay();
      _pagination._beginIncrement(_paginationResponseData._committedData);
      _pendingIsFirstLoaded = null;
    } else {
      // First load: nothing to reset or increment, but make sure no stale
      // overlay from a previously cancelled request leaks into this request.
      _paginationResponseData._clearResetOverlay();
      _pagination._clearPending();
      _pendingIsFirstLoaded = null;
    }

    return super.onPreRequest(event, emit);
  }

  /// Function for preparing the overlay state for a reset when event is
  /// [PaginationReload]. The reset is only committed when the request succeeds,
  /// so a cancelled or failed reload rolls back to the previous state.
  @mustCallSuper
  FutureOr<void> onReloadReset() {
    _pagination._beginReload();
    _paginationResponseData._beginResetOverlay();
    _pendingIsFirstLoaded = true;
  }

  /// Function for handling pagination request.
  @override
  @protected
  FutureOr<void> onRequest(
      PaginationServiceRequestedEvent event, Emitter<ServiceState> emit) async {
    // Capture the page and reload flag for THIS invocation. The page reports the
    // prepared overlay (increment target / reset page) or, for a first load, the
    // committed page.
    final requestedPage = _pagination.page;
    final isReload = event is PaginationReload;

    // Token identifying this invocation. Starting a newer request bumps the
    // version, so this request can detect that it was superseded even after an
    // `await` and even when the transformer does not cancel the emitter.
    final version = ++_requestVersion;

    bool isStillCurrent() => version == _requestVersion && !emit.isDone;

    try {
      final responseData = await onPaginationRequest(event, requestedPage);

      // A newer event superseded this one (e.g. `bloc_concurrency`'s
      // `restartable` transformer), or the bloc was closed. Discard the result
      // and leave every overlay and committed value untouched: the replacement
      // request owns them, so a cancelled request never advances the page,
      // merges data, or resets previously loaded data.
      if (!isStillCurrent()) return;

      // Evaluate every user supplied callback before committing anything: the
      // merge callback may be asynchronous, so a newer request can commit while
      // this one awaits it, and either callback may throw. Committing only after
      // the second check keeps the page, its data and `hasNextPage` advancing
      // together: a superseded request can neither append stale data nor
      // advance the page without its data.
      final hasNextPage = _pagination._nextHasNextPage(responseData);
      final mergedData = isReload
          ? await _paginationResponseData._mergedReloadReset(responseData)
          : await _paginationResponseData._mergedWith(responseData);

      if (!isStillCurrent()) return;

      _paginationResponseData._commit(mergedData);
      _pagination._commitPage(requestedPage, hasNextPage);
      _committedIsFirstLoaded = false;
      _pendingIsFirstLoaded = null;

      emit(ServiceLoadSuccess<PaginationServiceRequestedEvent, ResponseData>(
          event: event, data: _paginationResponseData.mergedData));
    } catch (error) {
      // A request that failed while still current: discard every prepared
      // overlay so all exposed values fall back to the committed (previous)
      // state, and the request can be retried with the same page.
      if (!isStillCurrent()) return;
      _pagination._clearPending();
      _paginationResponseData._clearResetOverlay();
      _pendingIsFirstLoaded = null;
      emit(ServiceLoadFailure<PaginationServiceRequestedEvent>(
          event: event, error: error));
    }
  }

  /// Function for implementation of handling event process. All request must be
  /// call or complete within this function.
  FutureOr<ResponseData> onPaginationRequest(
      PaginationServiceRequestedEvent event, PageType page);
}

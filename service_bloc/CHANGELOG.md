## 4.0.2

* fix: handle cancelled requests for **all** pagination requests (first load, next
  page and reload) when using `bloc_concurrency`'s `restartable` (or any cancelling)
  transformer. Pagination state is now only committed when a request succeeds: a
  cancelled next-page request no longer skips a page forever, and a cancelled or
  failed reload rolls back to the previously loaded data instead of wiping it. The
  in-progress (`ServiceLoadInProgress`) view still reflects the pending page / reset
  as before.
* fix: the guarantee above also holds when `onMergingResponseData` is
  asynchronous. A page number, its `hasNextPage` value and its data are committed
  together and only after the merge completes, so a superseded request can neither
  append stale data on top of a newer page nor advance the page without its data.
  (`onReloadResetResponseData` is always invoked synchronously.)
* note: overlapping event transformers such as `bloc_concurrency`'s `concurrent`
  are not supported by `PaginationServiceBloc`; two events in flight at the same
  time resolve to the same next page. Use `droppable` (the default), `sequential`
  or `restartable` instead.

## 4.0.1

* [#4] on reload reset should use initial page

## 4.0.0+1

* update dependencies

## 3.0.1

* migrate to dart 3.0 syntax

## 3.0.0+1

* service bloc isFirstLoaded getter remove visibleForTesting annotation

## 3.0.0 (breaking change)

* (breaking change) refactor object and list pagination object, number and cursor base pagination
  with [bridge design pattern](https://refactoring.guru/design-patterns/bridge)

## 2.0.0 (breaking change)

* (breaking change) changed mergedData from covariant parameter initialization parameter
* (breaking change) changed the initial mergedData fit from the type which is provided by user

## 1.0.0 (breaking change)

* (breaking change) rename responseData to mergedData
* remove parameter isFirstPage
* fixed incorrect page number due to page number added 1 after request

## 0.1.0

* add overridable updateNextPageNumber method to base pagination bloc, allowing to override the next page flow

## 0.0.1+3

* update README.md
* update example

## 0.0.1+2

* update example

## 0.0.1+1

* add test
* add documentation

## 0.0.1

* initial release

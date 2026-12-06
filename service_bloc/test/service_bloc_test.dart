import 'dart:async';

import 'package:bloc/src/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:equatable/equatable.dart';
import 'package:service_bloc/service_bloc.dart';
import 'package:test/expect.dart';
import 'package:test/scaffolding.dart';

// ignore_for_file: prefer_const_constructors

void main() {
  final firstPageResponse = [
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];

  final secondPageResponse = [
    '10',
    '11',
    '12',
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
  ];

  group('service bloc', () {
    group('service bloc object equatable', () {
      test('service bloc ServiceInitial state equatable', () {
        expect(ServiceInitial() == ServiceInitial(), true);
      });

      test('service bloc ServiceLoadInProgress state equatable', () {
        expect(
            ServiceLoadInProgress(
                    event: SampleServiceSuccessRequested('test')) ==
                ServiceLoadInProgress(
                    event: SampleServiceSuccessRequested('test')),
            true);
      });

      test('service bloc ServiceLoadSuccess state equatable', () {
        expect(
            ServiceLoadSuccess(
                    event: SampleServiceSuccessRequested('test'), data: null) ==
                ServiceLoadSuccess(
                    event: SampleServiceSuccessRequested('test'), data: null),
            true);
      });

      test('service bloc ServiceLoadFailure state equatable', () {
        expect(
            ServiceLoadFailure(
                    event: SampleServiceSuccessRequested('test'),
                    error: ServiceError()) ==
                ServiceLoadFailure(
                    event: SampleServiceSuccessRequested('test'),
                    error: ServiceError()),
            true);
      });
    });

    test('service bloc initial state', () {
      final serviceBloc = SampleServiceBloc();
      expect(serviceBloc.state, const ServiceInitial());
    });

    test('service bloc initial data', () {
      final serviceBloc = SampleServiceBloc();
      expect(serviceBloc.data, null);
      expect(serviceBloc.hasData, false);
    });

    test('service bloc data', () async {
      final serviceBloc = SampleServiceBloc();
      serviceBloc.add(const SampleServiceSuccessRequested('para'));
      await for (final state in serviceBloc.stream) {
        if (state is! ServiceResponseState) continue;
        expect(serviceBloc.data, 'string');
        expect(serviceBloc.hasData, true);
        break;
      }
    });

    blocTest<SampleServiceBloc, ServiceState>(
      'service bloc requested success',
      build: () => SampleServiceBloc(),
      act: (bloc) => bloc.add(const SampleServiceSuccessRequested('test')),
      expect: () => [
        const ServiceLoadInProgress<SampleServiceRequestedBase>(
            event: SampleServiceSuccessRequested('test')),
        const ServiceLoadSuccess<SampleServiceRequestedBase, String>(
            event: SampleServiceSuccessRequested('test'), data: 'string'),
      ],
    );

    blocTest<SampleServiceBloc, ServiceState>(
      'service bloc requested failure',
      build: () => SampleServiceBloc(),
      act: (bloc) => bloc.add(const SampleServiceFailureRequested()),
      expect: () => [
        const ServiceLoadInProgress<SampleServiceRequestedBase>(
            event: SampleServiceFailureRequested()),
        ServiceLoadFailure<SampleServiceRequestedBase>(
            event: const SampleServiceFailureRequested(),
            error: ServiceError()),
      ],
    );
  });

  group('number based pagination service', () {
    test('number based pagination initial page', () async {
      // page 0
      final serviceBloc =
          SamplePageBasedPaginationListServiceBloc(initialPage: 1);
      expect(serviceBloc.pagination.page, 1);
      serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, 1);
          continue;
        }

        if (state is! ServiceResponseState) continue;
        break;
      }
      expect(serviceBloc.pagination.page, 1);

      // page 1
      serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, 2);
          continue;
        }

        if (state is! ServiceResponseState) continue;
        break;
      }
      expect(serviceBloc.pagination.page, 2);

      // reload
      serviceBloc.add(const SampleServicePaginationReloadRequested('param'));

      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, 1);
          continue;
        }

        if (state is! ServiceResponseState) continue;
        expect(state, isA<ServiceLoadSuccess>());
        break;
      }
      expect(serviceBloc.pagination.page, 1);
    });

    group('number based pagination list service bloc', () {
      test('number based pagination list service bloc initial state', () {
        final serviceBloc = SamplePageBasedPaginationListServiceBloc();
        expect(serviceBloc.state, ServiceInitial());
      });

      test('number based pagination list service bloc initial data', () {
        final serviceBloc = SamplePageBasedPaginationListServiceBloc();
        expect(serviceBloc.data, null);
        expect(serviceBloc.hasData, false);
        expect(serviceBloc.paginationResponseData.mergedData, []);
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, true);
      });

      test('number based pagination list service bloc data', () async {
        // page 0
        final serviceBloc = SamplePageBasedPaginationListServiceBloc();
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, []);
            expect(serviceBloc.pagination.page, 0);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: firstPageResponse));
          break;
        }
        expect(serviceBloc.data, firstPageResponse);
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData, firstPageResponse);
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 1
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData,
                firstPageResponse);
            expect(serviceBloc.pagination.page, 1);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ]));
          break;
        }
        expect(serviceBloc.data, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.pagination.page, 1);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 2 (empty array)
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, [
              ...firstPageResponse,
              ...secondPageResponse,
            ]);
            expect(serviceBloc.pagination.page, 2);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ]));
          break;
        }
        expect(serviceBloc.data, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.pagination.page, 2);
        expect(serviceBloc.pagination.hasNextPage, false);
        expect(serviceBloc.isFirstLoaded, false);

        expect(
            () => serviceBloc
                .add(const SampleServicePaginationSuccessRequested('param')),
            throwsStateError);
        // reload
        serviceBloc.add(const SampleServicePaginationReloadRequested('param'));

        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, []);
            expect(serviceBloc.pagination.page, 0);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(state, isA<ServiceLoadSuccess>());
          break;
        }
        expect(serviceBloc.data, firstPageResponse);
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData, firstPageResponse);
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);
      });

      blocTest<SamplePageBasedPaginationListServiceBloc, ServiceState>(
        'number based pagination list service bloc requested success',
        build: () => SamplePageBasedPaginationListServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationSuccessRequested('param')),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationSuccessRequested('param')),
          ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                  List<String>>(
              event: SampleServicePaginationSuccessRequested('param'),
              data: firstPageResponse),
        ],
      );

      blocTest<SamplePageBasedPaginationListServiceBloc, ServiceState>(
        'number based pagination list service bloc requested failure',
        build: () => SamplePageBasedPaginationListServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationFailureRequested()),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationFailureRequested()),
          ServiceLoadFailure<SampleServicePaginationRequestedBase>(
              event: const SampleServicePaginationFailureRequested(),
              error: ServiceError()),
        ],
      );
    });

    group('number based pagination object service bloc', () {
      test('number based pagination object service bloc initial state', () {
        final serviceBloc = SamplePageBasedPaginationObjectServiceBloc();
        expect(serviceBloc.state, ServiceInitial());
      });

      test('number based pagination object service bloc initial data', () {
        final serviceBloc = SamplePageBasedPaginationObjectServiceBloc();
        expect(serviceBloc.data, null);
        expect(serviceBloc.hasData, false);
        expect(serviceBloc.paginationResponseData.mergedData, null);
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, true);
      });

      test('number based pagination object service bloc data', () async {
        // page 0
        final serviceBloc = SamplePageBasedPaginationObjectServiceBloc();
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, null);
            expect(serviceBloc.pagination.page, 0);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject(firstPageResponse, firstPageResponse)));
          break;
        }
        expect(serviceBloc.data,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 1
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData,
                SampleObject(firstPageResponse, firstPageResponse));
            expect(serviceBloc.pagination.page, 1);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject([
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ], [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ])));
          break;
        }
        expect(
            serviceBloc.data,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.pagination.page, 1);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 2
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(
                serviceBloc.paginationResponseData.mergedData,
                SampleObject([
                  ...firstPageResponse,
                  ...secondPageResponse,
                ], [
                  ...firstPageResponse,
                  ...secondPageResponse,
                ]));
            expect(serviceBloc.pagination.page, 2);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject([
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ], [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ])));
          break;
        }
        expect(
            serviceBloc.data,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.pagination.page, 2);
        expect(serviceBloc.pagination.hasNextPage, false);
        expect(serviceBloc.isFirstLoaded, false);

        expect(
            () => serviceBloc
                .add(const SampleServicePaginationSuccessRequested('param')),
            throwsStateError);
        // reload
        serviceBloc.add(const SampleServicePaginationReloadRequested('param'));

        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, null);
            expect(serviceBloc.pagination.page, 0);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(state, isA<ServiceLoadSuccess>());
          break;
        }
        expect(serviceBloc.data,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.pagination.page, 0);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);
      });

      blocTest<SamplePageBasedPaginationObjectServiceBloc, ServiceState>(
        'number based pagination object service bloc requested success',
        build: () => SamplePageBasedPaginationObjectServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationSuccessRequested('param')),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationSuccessRequested('param')),
          ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                  SampleObject?>(
              event: SampleServicePaginationSuccessRequested('param'),
              data: SampleObject(firstPageResponse, firstPageResponse)),
        ],
      );

      blocTest<SamplePageBasedPaginationObjectServiceBloc, ServiceState>(
        'number based pagination object service bloc requested failure',
        build: () => SamplePageBasedPaginationObjectServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationFailureRequested()),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationFailureRequested()),
          ServiceLoadFailure<SampleServicePaginationRequestedBase>(
              event: const SampleServicePaginationFailureRequested(),
              error: ServiceError()),
        ],
      );
    });
  });

  group('cursor based pagination service', () {
    test('cursor based pagination initial page', () async {
      // page 0
      final serviceBloc =
          SampleCursorBasedPaginationListServiceBloc(initialPage: '1');
      serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, '1');
          continue;
        }

        if (state is! ServiceResponseState) continue;
        break;
      }
      expect(serviceBloc.pagination.page, '1');

      // page 1
      serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, '2');
          continue;
        }

        if (state is! ServiceResponseState) continue;
        break;
      }
      expect(serviceBloc.pagination.page, '2');

      // reload
      serviceBloc.add(const SampleServicePaginationReloadRequested('param'));

      await for (final state in serviceBloc.stream) {
        if (state is ServiceLoadInProgress) {
          expect(serviceBloc.pagination.page, '1');
          continue;
        }

        if (state is! ServiceResponseState) continue;
        break;
      }
      expect(serviceBloc.pagination.page, '1');
    });

    group('cursor based pagination list service bloc', () {
      test('cursor based pagination list service bloc initial state', () {
        final serviceBloc = SampleCursorBasedPaginationListServiceBloc();
        expect(serviceBloc.state, ServiceInitial());
      });

      test('cursor based pagination list service bloc initial data', () {
        final serviceBloc = SampleCursorBasedPaginationListServiceBloc();
        expect(serviceBloc.data, null);
        expect(serviceBloc.hasData, false);
        expect(serviceBloc.paginationResponseData.mergedData, []);
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, true);
      });

      test('cursor based pagination list service bloc data', () async {
        // page 0
        final serviceBloc = SampleCursorBasedPaginationListServiceBloc();
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, []);
            expect(serviceBloc.pagination.page, null);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: firstPageResponse));
          break;
        }
        expect(serviceBloc.data, firstPageResponse);
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData, firstPageResponse);
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 1
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData,
                firstPageResponse);
            expect(serviceBloc.pagination.page, '1');
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ]));
          break;
        }
        expect(serviceBloc.data, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.pagination.page, '1');
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 2 (empty array)
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, [
              ...firstPageResponse,
              ...secondPageResponse,
            ]);
            expect(serviceBloc.pagination.page, '2');
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      List<String>>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ]));
          break;
        }
        expect(serviceBloc.data, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData, [
          ...firstPageResponse,
          ...secondPageResponse,
        ]);
        expect(serviceBloc.pagination.page, '2');
        expect(serviceBloc.pagination.hasNextPage, false);
        expect(serviceBloc.isFirstLoaded, false);

        expect(
            () => serviceBloc
                .add(const SampleServicePaginationSuccessRequested('param')),
            throwsStateError);

        // reload
        serviceBloc.add(const SampleServicePaginationReloadRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, []);
            expect(serviceBloc.pagination.page, null);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(state, isA<ServiceLoadSuccess>());
          break;
        }
        expect(serviceBloc.data, firstPageResponse);
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData, firstPageResponse);
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);
      });

      blocTest<SampleCursorBasedPaginationListServiceBloc, ServiceState>(
        'cursor based pagination list service bloc requested success',
        build: () => SampleCursorBasedPaginationListServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationSuccessRequested('param')),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationSuccessRequested('param')),
          ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                  List<String>>(
              event: SampleServicePaginationSuccessRequested('param'),
              data: firstPageResponse),
        ],
      );

      blocTest<SampleCursorBasedPaginationListServiceBloc, ServiceState>(
        'cursor based pagination list service bloc requested failure',
        build: () => SampleCursorBasedPaginationListServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationFailureRequested()),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationFailureRequested()),
          ServiceLoadFailure<SampleServicePaginationRequestedBase>(
              event: const SampleServicePaginationFailureRequested(),
              error: ServiceError()),
        ],
      );
    });

    group('cursor based pagination object service bloc', () {
      test('cursor based pagination object service bloc initial state', () {
        final serviceBloc = SampleCursorBasedPaginationObjectServiceBloc();
        expect(serviceBloc.state, ServiceInitial());
      });

      test('cursor based pagination object service bloc initial data', () {
        final serviceBloc = SampleCursorBasedPaginationObjectServiceBloc();
        expect(serviceBloc.data, null);
        expect(serviceBloc.hasData, false);
        expect(serviceBloc.paginationResponseData.mergedData, null);
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, true);
      });

      test('cursor based pagination object service bloc data', () async {
        // page 0
        final serviceBloc = SampleCursorBasedPaginationObjectServiceBloc();
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, null);
            expect(serviceBloc.pagination.page, null);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject(firstPageResponse, firstPageResponse)));
          break;
        }
        expect(serviceBloc.data,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 1
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData,
                SampleObject(firstPageResponse, firstPageResponse));
            expect(serviceBloc.pagination.page, '1');
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject([
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ], [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ])));
          break;
        }
        expect(
            serviceBloc.data,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.pagination.page, '1');
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);

        // page 2
        serviceBloc.add(const SampleServicePaginationSuccessRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(
                serviceBloc.paginationResponseData.mergedData,
                SampleObject([
                  ...firstPageResponse,
                  ...secondPageResponse,
                ], [
                  ...firstPageResponse,
                  ...secondPageResponse,
                ]));
            expect(serviceBloc.pagination.page, '2');
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, false);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(
              state,
              ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                      SampleObject?>(
                  event: SampleServicePaginationSuccessRequested('param'),
                  data: SampleObject([
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ], [
                    ...firstPageResponse,
                    ...secondPageResponse,
                  ])));
          break;
        }
        expect(
            serviceBloc.data,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.hasData, true);
        expect(
            serviceBloc.paginationResponseData.mergedData,
            SampleObject([
              ...firstPageResponse,
              ...secondPageResponse,
            ], [
              ...firstPageResponse,
              ...secondPageResponse,
            ]));
        expect(serviceBloc.pagination.page, '2');
        expect(serviceBloc.pagination.hasNextPage, false);
        expect(serviceBloc.isFirstLoaded, false);
        expect(
            () => serviceBloc
                .add(const SampleServicePaginationSuccessRequested('param')),
            throwsStateError);

        // reload
        serviceBloc.add(const SampleServicePaginationReloadRequested('param'));
        await for (final state in serviceBloc.stream) {
          if (state is ServiceLoadInProgress) {
            expect(serviceBloc.data, null);
            expect(serviceBloc.hasData, false);
            expect(serviceBloc.paginationResponseData.mergedData, null);
            expect(serviceBloc.pagination.page, null);
            expect(serviceBloc.pagination.hasNextPage, true);
            expect(serviceBloc.isFirstLoaded, true);
            continue;
          }

          if (state is! ServiceResponseState) continue;
          expect(state, isA<ServiceLoadSuccess>());
          break;
        }
        expect(serviceBloc.data,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.hasData, true);
        expect(serviceBloc.paginationResponseData.mergedData,
            SampleObject(firstPageResponse, firstPageResponse));
        expect(serviceBloc.pagination.page, null);
        expect(serviceBloc.pagination.hasNextPage, true);
        expect(serviceBloc.isFirstLoaded, false);
      });

      blocTest<SampleCursorBasedPaginationObjectServiceBloc, ServiceState>(
        'cursor based pagination object service bloc requested success',
        build: () => SampleCursorBasedPaginationObjectServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationSuccessRequested('param')),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationSuccessRequested('param')),
          ServiceLoadSuccess<SampleServicePaginationRequestedBase,
                  SampleObject?>(
              event: SampleServicePaginationSuccessRequested('param'),
              data: SampleObject(firstPageResponse, firstPageResponse)),
        ],
      );

      blocTest<SampleCursorBasedPaginationObjectServiceBloc, ServiceState>(
        'cursor based pagination object service bloc requested failure',
        build: () => SampleCursorBasedPaginationObjectServiceBloc(),
        act: (bloc) =>
            bloc.add(const SampleServicePaginationFailureRequested()),
        expect: () => [
          const ServiceLoadInProgress<SampleServicePaginationRequestedBase>(
              event: SampleServicePaginationFailureRequested()),
          ServiceLoadFailure<SampleServicePaginationRequestedBase>(
              event: const SampleServicePaginationFailureRequested(),
              error: ServiceError()),
        ],
      );
    });
  });

  group('restartable cancellation', () {
    /// Lets the pending microtasks of the bloc (request, merge, emit) settle.
    Future<void> flush() => pumpEventQueue(times: 20);

    test('cancelled request does not skip a page', () async {
      final bloc = RestartablePaginationBloc();

      // 1) first page commits normally
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.pagination.page, 0); // in-progress target
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      expect(bloc.pagination.page, 0); // committed page 0
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);
      expect(bloc.isFirstLoaded, false);

      // 2) request page 1 ...
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.pagination.page, 1);

      // 3) ... supersede it before it completes (restartable cancels #1)
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 1, 1]); // replacement re-requests page 1
      expect(bloc.pagination.page, 1); // pending preserved by the live request

      // 4) completing the cancelled request must not merge stale data / advance
      bloc.completeRequest(1, const ['stale']);
      await flush();
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);
      expect(bloc.pagination.page, 1);

      // 5) completing the live request commits page 1
      bloc.completeRequest(2, secondPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);
      expect(bloc.pagination.page, 1);
      expect(bloc.isFirstLoaded, false);

      // 6) the next request continues at page 2 — nothing is skipped forever
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 1, 1, 2]);
      expect(bloc.pagination.page, 2);

      bloc.completeRequest(3, const []);
      await flush();
      await bloc.close();
    });

    test('cancelled first load restarts from the first page', () async {
      final bloc = RestartablePaginationBloc();

      // first load in flight
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0]);
      expect(bloc.pagination.page, 0);

      // supersede it before it completes; still a first load -> page 0 again
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 0]);

      // completing the cancelled request must be ignored
      bloc.completeRequest(0, const ['stale']);
      await flush();
      expect(bloc.paginationResponseData.mergedData, isEmpty);
      expect(bloc.isFirstLoaded, true);

      // completing the live request commits the first page exactly once
      bloc.completeRequest(1, firstPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);
      expect(bloc.pagination.page, 0);
      expect(bloc.isFirstLoaded, false);

      await bloc.close();
    });

    test('cancelled reload keeps data and continues pagination', () async {
      final bloc = RestartablePaginationBloc();

      // load two pages
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(1, secondPageResponse);
      await flush();
      expect(bloc.pagination.page, 1);
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);

      // start a reload; it shows the reset overlay while in progress
      bloc.add(const SampleServicePaginationReloadRequested('param'));
      await flush();
      final reloadIndex = bloc.requestedPages.length - 1;
      expect(bloc.requestedPages.last, 0); // reload requests the reset page
      expect(bloc.pagination.page, 0); // reset page overlay
      expect(bloc.paginationResponseData.mergedData,
          isEmpty); // reset data overlay
      expect(bloc.isFirstLoaded, true); // reload behaves like a first load

      // supersede the reload with a normal page request before it completes
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      final pageRequestIndex = bloc.requestedPages.length - 1;
      // the reload is rolled back: pagination continues from committed page 1
      expect(bloc.requestedPages.last, 2);
      expect(bloc.pagination.page, 2);
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]); // data preserved
      expect(bloc.isFirstLoaded, false);

      // completing the cancelled reload must be ignored (no reset, no merge)
      bloc.completeRequest(reloadIndex, const ['should-be-ignored']);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);

      // completing the live page request commits page 2
      bloc.completeRequest(pageRequestIndex, const ['20', '21']);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse, '20', '21']);
      expect(bloc.pagination.page, 2);

      await bloc.close();
    });

    test('failed reload rolls back to the committed state', () async {
      final bloc = RestartablePaginationBloc();

      // load two pages
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(1, secondPageResponse);
      await flush();
      expect(bloc.pagination.page, 1);

      // start a reload and fail it (no superseding event)
      bloc.add(const SampleServicePaginationReloadRequested('param'));
      await flush();
      expect(bloc.pagination.page, 0); // reset overlay while in progress
      expect(bloc.paginationResponseData.mergedData, isEmpty);

      bloc.failRequest(bloc.requestedPages.length - 1, Exception('boom'));
      await flush();

      // rolled back to the previously loaded state
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);
      expect(bloc.pagination.page, 1); // committed page restored
      expect(bloc.isFirstLoaded, false);
      expect(bloc.state, isA<ServiceLoadFailure>());

      await bloc.close();
    });

    test('failed increment rolls back and retries the same page', () async {
      final bloc = RestartablePaginationBloc();

      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      expect(bloc.pagination.page, 0);

      // the increment to page 1 fails while it is still the current request
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.pagination.page, 1); // in-progress target
      bloc.failRequest(1, Exception('boom'));
      await flush();

      // rolled back to the committed page and data, nothing is skipped
      expect(bloc.pagination.page, 0);
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);
      expect(bloc.pagination.hasNextPage, true);
      expect(bloc.isFirstLoaded, false);
      expect(bloc.state, isA<ServiceLoadFailure>());

      // retrying requests the same page again
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 1, 1]);
      expect(bloc.pagination.page, 1);

      bloc.completeRequest(2, secondPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);
      expect(bloc.pagination.page, 1);

      await bloc.close();
    });

    test('increment after a successful reload continues from the reset page',
        () async {
      final bloc = RestartablePaginationBloc();

      // load two pages
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(1, secondPageResponse);
      await flush();
      expect(bloc.pagination.page, 1);

      // reload replaces the data and resets the page
      bloc.add(const SampleServicePaginationReloadRequested('param'));
      await flush();
      expect(bloc.pagination.page, 0); // reset page overlay
      bloc.completeRequest(2, firstPageResponse);
      await flush();
      expect(bloc.pagination.page, 0);
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);

      // the next increment continues from the reset page, not from page 1
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 1, 0, 1]);
      expect(bloc.pagination.page, 1);

      bloc.completeRequest(3, secondPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);
      expect(bloc.pagination.page, 1);

      await bloc.close();
    });

    test('superseded request with an async merge never appends stale data',
        () async {
      final mergeGate = MergeGate();
      final bloc = RestartablePaginationBloc(
        responseData: GatedMergeListResponseData(mergeGate),
      );

      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);

      // page 1 resolves, but its merge is held open
      mergeGate.hold();
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.pagination.page, 1); // in-progress target

      bloc.completeRequest(1, secondPageResponse);
      await flush();
      // the merge is still pending, so page 1 is not committed yet
      expect(bloc.paginationResponseData.mergedData, firstPageResponse);
      expect(bloc.pagination.page, 1); // still the overlay

      // supersede it while the merge is pending: page 1 is retried, not skipped
      // (the gate is one-shot, so the replacement merge completes normally)
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 1, 1]);
      expect(bloc.pagination.page, 1);

      bloc.completeRequest(2, const ['20', '21']);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, '20', '21']);

      // releasing the discarded merge must not append its stale data
      mergeGate.release();
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, '20', '21']);
      expect(bloc.pagination.page, 1);
      expect(bloc.pagination.hasNextPage, true);

      await bloc.close();
    });

    test('superseded reload with an async merge keeps the committed data',
        () async {
      final mergeGate = MergeGate();
      final bloc = RestartablePaginationBloc(
        responseData: GatedMergeListResponseData(mergeGate),
      );

      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      bloc.completeRequest(0, firstPageResponse);
      await flush();

      // reload: the reset overlay is visible, but its merge is held open
      mergeGate.hold();
      bloc.add(const SampleServicePaginationReloadRequested('param'));
      await flush();
      expect(bloc.pagination.page, 0); // reset page overlay
      expect(bloc.paginationResponseData.mergedData,
          isEmpty); // reset overlay data
      expect(bloc.isFirstLoaded, true);

      bloc.completeRequest(1, secondPageResponse);
      await flush();
      expect(
          bloc.paginationResponseData.mergedData, isEmpty); // not committed yet

      // supersede it with a page request while the reload merge is pending
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [0, 0, 1]); // reset page, then the next page
      expect(bloc.pagination.page, 1);
      expect(bloc.isFirstLoaded, false);

      bloc.completeRequest(2, secondPageResponse);
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);

      // releasing the discarded reload merge must not replace the data with the
      // reset data
      mergeGate.release();
      await flush();
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);
      expect(bloc.pagination.page, 1);

      await bloc.close();
    });

    test(
        'cursor based pagination keeps a null cursor across cancelled requests',
        () async {
      final bloc = RestartableCursorPaginationBloc();

      // first load requests the `null` initial cursor
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [null]);
      expect(bloc.pagination.page, null);

      // supersede it: still a first load, so the cursor stays `null`
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages, [null, null]);
      expect(bloc.pagination.page, null);

      bloc.completeRequest(0, const ['stale']);
      await flush();
      expect(bloc.paginationResponseData.mergedData, isEmpty);

      bloc.completeRequest(1, firstPageResponse);
      await flush();
      expect(bloc.pagination.page, null); // committed cursor
      expect(bloc.isFirstLoaded, false);

      // the next request advances the cursor instead of restarting it
      bloc.add(const SampleServicePaginationSuccessRequested('param'));
      await flush();
      expect(bloc.requestedPages.last, '1');
      expect(bloc.pagination.page, '1'); // in-progress target

      bloc.completeRequest(2, secondPageResponse);
      await flush();
      expect(bloc.pagination.page, '1');
      expect(bloc.paginationResponseData.mergedData,
          [...firstPageResponse, ...secondPageResponse]);

      await bloc.close();
    });
  });
}

class ServiceError extends Error with EquatableMixin {
  @override
  List<Object?> get props => [];
}

class SampleObject extends Equatable {
  const SampleObject(this.data1, this.data2);

  final List<String> data1;

  final List<String> data2;

  @override
  List<Object?> get props => [
        data1,
        data2,
      ];
}

abstract class SampleServiceRequestedBase extends ServiceRequested {
  const SampleServiceRequestedBase();
}

class SampleServiceSuccessRequested extends SampleServiceRequestedBase {
  const SampleServiceSuccessRequested(this.param);

  final String param;

  @override
  List<Object?> get props => [];
}

class SampleServiceFailureRequested extends SampleServiceRequestedBase {
  const SampleServiceFailureRequested();

  @override
  List<Object?> get props => [];
}

class SampleServiceBloc
    extends ServiceBloc<SampleServiceRequestedBase, String> {
  @override
  FutureOr<void> onRequest(
      SampleServiceRequestedBase event, Emitter<ServiceState> emit) {
    if (event is SampleServiceSuccessRequested) {
      return onSampleServiceSuccessRequested(event, emit);
    }

    if (event is SampleServiceFailureRequested) {
      return onSampleServiceFailureRequested(event, emit);
    }

    emit(ServiceLoadFailure<SampleServiceRequestedBase>(
        event: event, error: UnimplementedError()));
  }

  FutureOr<void> onSampleServiceSuccessRequested(
      SampleServiceSuccessRequested event, Emitter<ServiceState> emit) {
    emit(ServiceLoadSuccess<SampleServiceRequestedBase, String>(
        event: event, data: 'string'));
  }

  FutureOr<void> onSampleServiceFailureRequested(
      SampleServiceFailureRequested event, Emitter<ServiceState> emit) {
    emit(ServiceLoadFailure<SampleServiceRequestedBase>(
        event: event, error: ServiceError()));
  }
}

abstract class SampleServicePaginationRequestedBase
    extends PaginationServiceRequested {
  const SampleServicePaginationRequestedBase();
}

class SampleServicePaginationSuccessRequested
    extends SampleServicePaginationRequestedBase {
  const SampleServicePaginationSuccessRequested(this.param);

  final String param;

  @override
  List<Object?> get props => [param];
}

class SampleServicePaginationFailureRequested
    extends SampleServicePaginationRequestedBase {
  const SampleServicePaginationFailureRequested();

  @override
  List<Object?> get props => [];
}

class SampleServicePaginationReloadRequested
    extends SampleServicePaginationSuccessRequested with PaginationReload {
  const SampleServicePaginationReloadRequested(super.param);
}

class SamplePageBasedPaginationListServiceBloc extends PaginationServiceBloc<
    SampleServicePaginationRequestedBase, List<String>, num> {
  SamplePageBasedPaginationListServiceBloc({num initialPage = 0})
      : super(
          pagination: NumberBasedPagination(
            initialPage: initialPage,
            onUpdateHasNextPage: (responseData) => responseData.isNotEmpty,
          ),
          paginationResponseData: PaginationListResponseData(),
        );

  @override
  FutureOr<List<String>> onPaginationRequest(
      SampleServicePaginationRequestedBase event, num page) {
    if (event is SampleServicePaginationSuccessRequested) {
      return onSampleServicePaginationSuccessRequested(event, page.toInt());
    }

    if (event is SampleServicePaginationFailureRequested) {
      return onSampleServicePaginationFailureRequested(event, page.toInt());
    }

    throw UnimplementedError();
  }

  FutureOr<List<String>> onSampleServicePaginationSuccessRequested(
      SampleServicePaginationSuccessRequested event, int page) {
    if (page == 2) return <String>[];
    return List.generate(10, (index) => (index + (10 * page)).toString());
  }

  FutureOr<List<String>> onSampleServicePaginationFailureRequested(
      SampleServicePaginationFailureRequested event, int page) {
    throw ServiceError();
  }
}

class SamplePageBasedPaginationObjectServiceBloc extends PaginationServiceBloc<
    SampleServicePaginationRequestedBase, SampleObject?, num> {
  SamplePageBasedPaginationObjectServiceBloc({num initialPage = 0})
      : super(
          pagination: NumberBasedPagination(
            initialPage: initialPage,
            onUpdateHasNextPage: (responseData) =>
                responseData != null &&
                (responseData.data1.isNotEmpty ||
                    responseData.data2.isNotEmpty),
          ),
          paginationResponseData: PaginationObjectResponseData(
            initialData: null,
            onMergingResponseData: (previousResponseData, responseData) {
              if (previousResponseData == null) {
                return responseData;
              }

              if (responseData == null) {
                return previousResponseData;
              }

              return SampleObject(
                  [...previousResponseData.data1, ...responseData.data1],
                  [...previousResponseData.data2, ...responseData.data2]);
            },
          ),
        );

  @override
  FutureOr<SampleObject?> onPaginationRequest(
      SampleServicePaginationRequestedBase event, num page) {
    if (event is SampleServicePaginationSuccessRequested) {
      return onSampleServicePaginationSuccessRequested(event, page.toInt());
    }

    if (event is SampleServicePaginationFailureRequested) {
      return onSampleServicePaginationFailureRequested(event, page.toInt());
    }

    throw UnimplementedError();
  }

  FutureOr<SampleObject?> onSampleServicePaginationSuccessRequested(
      SampleServicePaginationSuccessRequested event, int page) {
    if (page == 2) {
      return SampleObject(const [], const []);
    }

    return SampleObject(
      List.generate(10, (index) => (index + (10 * page)).toString()),
      List.generate(10, (index) => (index + (10 * page)).toString()),
    );
  }

  FutureOr<SampleObject?> onSampleServicePaginationFailureRequested(
      SampleServicePaginationFailureRequested event, int page) {
    throw ServiceError();
  }
}

class SampleCursorBasedPaginationListServiceBloc extends PaginationServiceBloc<
    SampleServicePaginationRequestedBase, List<String>, String?> {
  SampleCursorBasedPaginationListServiceBloc({String? initialPage})
      : super(
          pagination: CursorBasedPagination(
            initialPage: initialPage,
            onIncreasePage: (previousPage, responseData) =>
                ((int.tryParse(previousPage ?? '0') ?? 0) + 1).toString(),
            onUpdateHasNextPage: (responseData) => responseData.isNotEmpty,
          ),
          paginationResponseData: PaginationListResponseData(),
        );

  @override
  FutureOr<List<String>> onPaginationRequest(
      SampleServicePaginationRequestedBase event, String? page) {
    if (event is SampleServicePaginationSuccessRequested) {
      return onSampleServicePaginationSuccessRequested(event, page);
    }

    if (event is SampleServicePaginationFailureRequested) {
      return onSampleServicePaginationFailureRequested(event, page);
    }

    throw UnimplementedError();
  }

  FutureOr<List<String>> onSampleServicePaginationSuccessRequested(
      SampleServicePaginationSuccessRequested event, String? page) {
    final integerPage = int.tryParse(page ?? '0') ?? 0;
    if (integerPage == 2) return <String>[];
    return List.generate(
        10, (index) => (index + (10 * integerPage)).toString());
  }

  FutureOr<List<String>> onSampleServicePaginationFailureRequested(
      SampleServicePaginationFailureRequested event, String? page) {
    throw ServiceError();
  }
}

class SampleCursorBasedPaginationObjectServiceBloc
    extends PaginationServiceBloc<SampleServicePaginationRequestedBase,
        SampleObject?, String?> {
  SampleCursorBasedPaginationObjectServiceBloc({String? initialPage})
      : super(
          pagination: CursorBasedPagination(
            initialPage: initialPage,
            onIncreasePage: (previousPage, responseData) =>
                ((int.tryParse(previousPage ?? '0') ?? 0) + 1).toString(),
            onUpdateHasNextPage: (responseData) =>
                responseData != null &&
                (responseData.data1.isNotEmpty ||
                    responseData.data2.isNotEmpty),
          ),
          paginationResponseData: PaginationObjectResponseData(
            initialData: null,
            onMergingResponseData: (previousResponseData, responseData) {
              if (previousResponseData == null) {
                return responseData;
              }

              if (responseData == null) {
                return previousResponseData;
              }

              return SampleObject(
                  [...previousResponseData.data1, ...responseData.data1],
                  [...previousResponseData.data2, ...responseData.data2]);
            },
          ),
        );

  @override
  FutureOr<SampleObject?> onPaginationRequest(
      SampleServicePaginationRequestedBase event, String? page) {
    if (event is SampleServicePaginationSuccessRequested) {
      return onSampleServicePaginationSuccessRequested(event, page);
    }

    if (event is SampleServicePaginationFailureRequested) {
      return onSampleServicePaginationFailureRequested(event, page);
    }

    throw UnimplementedError();
  }

  FutureOr<SampleObject?> onSampleServicePaginationSuccessRequested(
      SampleServicePaginationSuccessRequested event, String? page) {
    final integerPage = int.tryParse(page ?? '0') ?? 0;
    if (integerPage == 2) {
      return SampleObject(const [], const []);
    }

    return SampleObject(
      List.generate(10, (index) => (index + (10 * integerPage)).toString()),
      List.generate(10, (index) => (index + (10 * integerPage)).toString()),
    );
  }

  FutureOr<SampleObject?> onSampleServicePaginationFailureRequested(
      SampleServicePaginationFailureRequested event, String? page) {
    throw ServiceError();
  }
}

/// Test bloc whose pagination requests only complete when the test explicitly
/// completes them. Combined with [restartable] it deterministically reproduces
/// a superseding event cancelling an in-flight page request.
class RestartablePaginationBloc extends PaginationServiceBloc<
    SampleServicePaginationRequestedBase, List<String>, num> {
  RestartablePaginationBloc({
    PaginationResponseData<List<String>>? responseData,
  }) : super(
          pagination: NumberBasedPagination(
            onUpdateHasNextPage: (responseData) => responseData.isNotEmpty,
          ),
          paginationResponseData: responseData ?? PaginationListResponseData(),
          eventTransformer: restartable<SampleServicePaginationRequestedBase>(),
        );

  /// Pages that [onPaginationRequest] was called with, in call order.
  final requestedPages = <num>[];

  final _pending = <Completer<List<String>>>[];

  @override
  FutureOr<List<String>> onPaginationRequest(
      SampleServicePaginationRequestedBase event, num page) {
    requestedPages.add(page);
    final completer = Completer<List<String>>();
    _pending.add(completer);
    return completer.future;
  }

  /// Completes the request at [index] (see [requestedPages] order).
  void completeRequest(int index, List<String> data) =>
      _pending[index].complete(data);

  /// Fails the request at [index] (see [requestedPages] order).
  void failRequest(int index, Object error) =>
      _pending[index].completeError(error);
}

/// One-shot gate for holding an asynchronous merge open in a test.
///
/// [hold] arms the gate, the next [wait] takes it, and [release] lets that merge
/// complete. Later merges are not gated, so a replacement request can commit
/// while the held merge is still in flight. Nothing depends on wall-clock time.
class MergeGate {
  Completer<void>? _armed;
  Completer<void>? _taken;

  /// Holds the next merge that runs.
  void hold() => _armed = Completer<void>();

  /// Completes when the held merge is released, or immediately when the gate is
  /// not armed.
  Future<void> wait() {
    final armed = _armed;
    if (armed == null) return Future<void>.value();
    _armed = null; // one-shot: only the first merge is held
    _taken = armed;
    return armed.future;
  }

  /// Releases the held merge, if there is one.
  void release() {
    final taken = _taken;
    _taken = null;
    if (taken != null && !taken.isCompleted) taken.complete();
  }
}

/// [PaginationResponseData] whose merge callback awaits a [MergeGate], so a test
/// can keep a merge in flight deterministically.
class GatedMergeListResponseData extends PaginationResponseData<List<String>> {
  GatedMergeListResponseData(this.mergeGate)
      : super(
          initialData: const [],
          onMergingResponseData: (previousResponseData, responseData) async {
            await mergeGate.wait();
            return [...previousResponseData, ...responseData];
          },
        );

  /// Gate which controls when a merge completes.
  final MergeGate mergeGate;
}

/// [RestartablePaginationBloc] equivalent for cursor based pagination, using a
/// `null` initial cursor.
class RestartableCursorPaginationBloc extends PaginationServiceBloc<
    SampleServicePaginationRequestedBase, List<String>, String?> {
  RestartableCursorPaginationBloc()
      : super(
          pagination: CursorBasedPagination(
            initialPage: null,
            onIncreasePage: (previousPage, responseData) =>
                ((int.tryParse(previousPage ?? '0') ?? 0) + 1).toString(),
            onUpdateHasNextPage: (responseData) => responseData.isNotEmpty,
          ),
          paginationResponseData: PaginationListResponseData(),
          eventTransformer: restartable<SampleServicePaginationRequestedBase>(),
        );

  /// Cursors that [onPaginationRequest] was called with, in call order.
  final requestedPages = <String?>[];

  final _pending = <Completer<List<String>>>[];

  @override
  FutureOr<List<String>> onPaginationRequest(
      SampleServicePaginationRequestedBase event, String? page) {
    requestedPages.add(page);
    final completer = Completer<List<String>>();
    _pending.add(completer);
    return completer.future;
  }

  /// Completes the request at [index] (see [requestedPages] order).
  void completeRequest(int index, List<String> data) =>
      _pending[index].complete(data);
}

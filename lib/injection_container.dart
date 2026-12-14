import 'dart:io';

import 'package:dio/dio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:punto_venta_app/core/database/database_helper.dart';
import 'package:punto_venta_app/core/network/dio_client.dart';
import 'package:punto_venta_app/core/utils/shared_preferences_bootstrap.dart';
import 'package:punto_venta_app/features/customer_display/data/android_customer_display_service.dart';
import 'package:punto_venta_app/features/customer_display/data/noop_customer_display_service.dart';
import 'package:punto_venta_app/features/customer_display/data/windows_customer_display_service.dart';
import 'package:punto_venta_app/features/customer_display/domain/customer_display_service.dart';
import 'package:punto_venta_app/features/app_update/data/datasources/firestore_update_datasource.dart';
import 'package:punto_venta_app/features/app_update/data/datasources/update_downloader.dart';
import 'package:punto_venta_app/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:punto_venta_app/features/app_update/domain/repositories/app_update_repository.dart';
import 'package:punto_venta_app/features/app_update/domain/usecases/check_for_update_usecase.dart';
import 'package:punto_venta_app/features/app_update/domain/usecases/download_and_install_update_usecase.dart';
import 'package:punto_venta_app/features/app_update/domain/usecases/track_comprobante_and_maybe_check_update_usecase.dart';
import 'package:punto_venta_app/core/services/remote_config_service.dart';
import 'package:punto_venta_app/features/app_update/presentation/cubit/app_update_cubit.dart';
import 'package:punto_venta_app/features/app_update/presentation/cubit/play_flexible_update_cubit.dart';
import 'package:punto_venta_app/core/services/mercado_pago_service.dart';
import 'package:punto_venta_app/core/services/pvs_service.dart';
import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/features/auth/data/datasources/google_auth_datasource.dart';
import 'package:punto_venta_app/features/auth/data/datasources/firestore_user_datasource.dart';
import 'package:punto_venta_app/features/auth/data/datasources/user_api_datasource.dart';
import 'package:punto_venta_app/features/auth/data/repositories/auth_repositories_impl.dart';
import 'package:punto_venta_app/features/auth/domain/usecases/authenticate_user_usecase.dart';
import 'package:punto_venta_app/features/auth/domain/usecases/change_chashier_usecase.dart';
import 'package:punto_venta_app/features/auth/domain/usecases/refresh_companies_usecase.dart';
import 'package:punto_venta_app/features/auth/prensetation/bloc/auth_bloc.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_firestore_datasource.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_storage_datasource.dart';
import 'package:punto_venta_app/features/pvs_registration/data/repositories/pvs_registration_repository_impl.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/services/pvs_document_ocr_validator.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/services/pvs_location_service.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/delete_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/list_pvs_registrations_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/preload_pvs_registration_fiscal_data_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/submit_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_bloc.dart';
import 'package:punto_venta_app/features/pos/data/datasources/client_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/client_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/mercado_pago_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/mercado_pago_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/qr_order_id_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/mercado_pago_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/pvs_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/mercado_pago_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/pvs_repository.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/annul_ticket_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/bootstrap_mercado_pago_credentials_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/bootstrap_pvs_credentials_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/mercado_pago_qr/mercado_pago_qr_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pvs_qr/pvs_qr_bloc.dart';
import 'package:punto_venta_app/features/pos/data/datasources/price_list_types_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/price_list_types_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/tax_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/tax_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/vat_category_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/vat_category_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/fiscal_issuer_data_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/fiscal_issuer_data_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/branch_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/completed_orders_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/completed_orders_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/return_reason_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/returns_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/refunds_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/stock_dispose_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/returns_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/refunds_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/stock_dispose_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/returns_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/refunds_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/stock_dispose_repository.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/refunds/refunds_cubit.dart';
import 'package:punto_venta_app/features/pos/data/datasources/invoice_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/ticket_config_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/ticket_config_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_method_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/price_list_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/printer_builtin_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/printer_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/pdv_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/pdv_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/printer_socket_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/product_remote_data_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/saved_orders_local_dasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/client_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/price_list_types_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/tax_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/vat_category_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/fiscal_issuer_data_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/completed_orders_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/invoice_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/ticket_config_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/pdv_config_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/payment_method_repository_impl.dart';
import 'package:punto_venta_app/features/pos/data/repositories/printer_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/client_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/price_list_types_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/tax_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/vat_category_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/fiscal_issuer_data_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/completed_orders_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/ticket_config_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/pdv_config_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/printer_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/product_repository.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/saved_orders_repository.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/add_client_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/complete_order_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_client_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_branches_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_price_list_types_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_ticket_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_pdv_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/save_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_method_card_types_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/update_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_payment_installment_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/update_payment_installment_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_payment_installment_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/patch_payment_method_local_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_return_reasons_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_returns_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/generate_credit_note_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/process_partial_return_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/process_stock_dispose_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_dispose_reason_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_dispose_reason_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_dispose_reasons_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_clients_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_taxes_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_vat_categories_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_ticket_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_reports_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/load_ordes_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/print_ticket_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/send_invoice_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/update_ticket_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/calculate_order_taxes_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/run_payment_method_cycle_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout/checkout_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_method_cards_admin/payment_method_cards_admin_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/pdv_config/pdv_config_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/price_list_types/price_list_types_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/printer/printer_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/reports/reports_bloc.dart';
import 'package:punto_venta_app/features/stock/data/datasources/stock_local_datasource.dart';
import 'package:punto_venta_app/features/stock/data/repositories/stock_repository_impl.dart';
import 'package:punto_venta_app/features/stock/domain/repositories/stock_repository.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/add_stock_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/adjust_stock_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/create_product_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/delete_product_usecase.dart';

import 'package:punto_venta_app/features/stock/domain/usecases/get_all_products_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/get_product_stock_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/get_stock_movements_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/remove_stock_usecase.dart';
import 'package:punto_venta_app/features/stock/domain/usecases/update_product_usecase.dart';
import 'package:punto_venta_app/features/stock/presentation/bloc/stock_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:punto_venta_app/features/pos/data/datasources/printer_web_datasource.dart';
import 'package:uuid/uuid.dart';

import 'features/splash/presentation/bloc/splash_bloc.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/login_with_google_usecase.dart';
import 'features/auth/domain/usecases/login_with_email_usecase.dart';
import 'features/auth/domain/usecases/select_company_usecase.dart';
import 'features/auth/domain/usecases/logout_usecase.dart';
import 'features/pos/data/repositories/product_repository_impl.dart';
import 'features/pos/data/repositories/product_images_repository.dart';

import 'package:punto_venta_app/features/pos/data/datasources/supplier_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/supplier_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/supplier_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/supplier_repository.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_suppliers_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/make_supplier_payment_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/supplier_payments/supplier_payments_bloc.dart';
import 'features/pos/data/repositories/saved_orders_repository_impl.dart';
import 'features/pos/domain/usecases/get_products_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/cash_register_repository.dart';
import 'package:punto_venta_app/features/pos/data/repositories/cash_register_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_cash_register_status_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/open_cash_register_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/close_cash_register_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cash_register/cash_register_cubit.dart';
import 'features/pos/domain/usecases/manage_cart_usecase.dart';
import 'features/pos/domain/usecases/save_order_usecase.dart';
import 'features/pos/presentation/bloc/product/product_bloc.dart';
import 'features/pos/presentation/bloc/cart/cart_bloc.dart';
import 'features/pos/presentation/bloc/ui/ui_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/saved_orders/saved_orders_bloc.dart';
import 'package:punto_venta_app/features/pos/data/datasources/settlements_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/repositories/settlements_repository_impl.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/settlements_repository.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/get_settlements_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/settlements/settlements_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  //! Features - App Update
  sl.registerLazySingleton<FirestoreUpdateDatasource>(
    () => FirestoreUpdateDatasourceImpl(),
  );
  sl.registerLazySingleton<UpdateDownloader>(() => UpdateDownloaderImpl());
  sl.registerLazySingleton<AppUpdateRepository>(
    () => AppUpdateRepositoryImpl(firestoreDatasource: sl(), downloader: sl()),
  );
  sl.registerLazySingleton(() => CheckForUpdateUseCase(sl()));
  sl.registerLazySingleton(() => DownloadAndInstallUpdateUseCase(sl()));
  sl.registerFactory(() => AppUpdateCubit(downloadAndInstallUpdate: sl()));
  // Android Play Store flexible update (Remote Config + InAppUpdate)
  sl.registerLazySingleton(() => RemoteConfigService());
  sl.registerLazySingleton(() => PlayFlexibleUpdateCubit());

  //! Features - Splash
  sl.registerFactory(() => SplashBloc(checkForUpdate: sl()));

  //! Features - Auth
  // Bloc
  sl.registerFactory(
    () => AuthBloc(
      loginWithGoogleUsecase: sl(),
      loginWithEmailUsecase: sl(),
      selectCompanyUsecase: sl(),
      authenticateUserUseCase: sl(),
      logoutUsecase: sl(),
      changeCashierUseCase: sl(),
      refreshCompaniesUseCase: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => LoginWithGoogleUsecase(sl()));
  sl.registerLazySingleton(() => LoginWithEmailUsecase(sl()));
  sl.registerLazySingleton(() => SelectCompanyUseCase(sl()));
  sl.registerLazySingleton(() => AuthenticateUserUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUsecase(sl()));
  sl.registerLazySingleton(() => ChangeCashierUseCase(sl()));
  sl.registerLazySingleton(() => RefreshCompaniesUseCase(sl()));

  // Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      localDataSource: sl(),
      googleAuthDataSource: sl(),
      firestoreUserDataSource: sl(),
      userApiDataSource: sl(),
      priceListLocalDataSource: sl(),
      productImagesRepository: sl(),
      productRepository: sl(),
      mercadoPagoLocalDataSource: sl(),
      pvsRepository: sl(),
    ),
  );

  // Data sources
  sl.registerLazySingleton<GoogleAuthDataSource>(
    () => GoogleAuthDataSourceImpl(),
  );
  sl.registerLazySingleton<FirestoreUserDataSource>(
    () => FirestoreUserDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<MercadoPagoLocalDataSource>(
    () => MercadoPagoLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<QrOrderIdLocalDataSource>(
    () => QrOrderIdLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton(() => MercadoPagoService());
  sl.registerLazySingleton<MercadoPagoRemoteDataSource>(
    () => MercadoPagoRemoteDataSourceImpl(
      firestore: FirebaseFirestore.instance,
      mercadoPagoService: sl(),
    ),
  );
  sl.registerLazySingleton<MercadoPagoRepository>(
    () => MercadoPagoRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton(() => PvsService());
  sl.registerLazySingleton<PvsRepository>(
    () =>
        PvsRepositoryImpl(mercadoPagoRemoteDataSource: sl(), pvsService: sl()),
  );

  // Alta usuario PVS (Storage + Firestore)
  sl.registerLazySingleton<PvsRegistrationStorageDataSource>(
    () => PvsRegistrationStorageDataSourceImpl(),
  );
  sl.registerLazySingleton<PvsRegistrationFirestoreDataSource>(
    () => PvsRegistrationFirestoreDataSourceImpl(),
  );
  sl.registerLazySingleton<PvsRegistrationRepository>(
    () => PvsRegistrationRepositoryImpl(
      storageDataSource: sl(),
      firestoreDataSource: sl(),
      authLocalDataSource: sl(),
    ),
  );
  sl.registerLazySingleton(() => SubmitPvsRegistrationUsecase(sl()));
  sl.registerLazySingleton(() => ListPvsRegistrationsUsecase(sl()));
  sl.registerLazySingleton(() => DeletePvsRegistrationUsecase(sl()));
  sl.registerLazySingleton(
    () => PreloadPvsRegistrationFiscalDataUsecase(
      fiscalIssuerDataRepository: sl(),
      authLocalDataSource: sl(),
    ),
  );
  sl.registerLazySingleton(() => PvsDocumentOcrValidator());
  sl.registerLazySingleton(() => PvsLocationService());
  sl.registerFactory(
    () => PvsRegistrationBloc(
      preloadPvsRegistrationFiscalDataUsecase: sl(),
      listPvsRegistrationsUsecase: sl(),
      submitPvsRegistrationUsecase: sl(),
      deletePvsRegistrationUsecase: sl(),
    ),
  );
  sl.registerLazySingleton<UserApiService>(() => UserApiService(sl()));
  sl.registerLazySingleton<UserApiDataSource>(() => UserApiDataSourceImpl());
  sl.registerLazySingleton<PrinterLocalDataSource>(
    () => PrinterLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<PdvLocalDataSource>(
    () => PdvLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<PaymentAdjustmentDisplayLocalDataSource>(
    () => PaymentAdjustmentDisplayLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<PdvService>(() => PdvService(sl()));
  sl.registerLazySingleton<PdvRemoteDataSource>(
    () => PdvRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PriceListTypesService>(
    () => PriceListTypesService(sl()),
  );
  sl.registerLazySingleton<PriceListTypesRemoteDataSource>(
    () => PriceListTypesRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PriceListTypesLocalDataSource>(
    () => PriceListTypesLocalDataSourceImpl(sharedPreferences: sl()),
  );

  //! Features - POS
  // Bloc
  sl.registerFactory(
    () => CashRegisterCubit(
      getStatusUseCase: sl(),
      openUseCase: sl(),
      closeUseCase: sl(),
    ),
  );
  sl.registerFactory(
    () => ProductBloc(
      getProductsUsecase: sl(),
      priceListLocalDataSource: sl(),
      fetchBranchesUsecase: sl(),
      fetchReturnReasonsUsecase: sl(),
      getTaxesUsecase: sl(),
    ),
  );
  sl.registerFactory(
    () => CartBloc(manageCartUsecase: sl(), sharedPreferences: sl()),
  );
  sl.registerFactory(() => UiBloc());
  sl.registerFactory(
    () => SavedOrdersBloc(
      saveOrderUsecase: sl(),
      loadSavedOrdersUsecase: sl(),
      sharedPreferences: sl(),
    ),
  );
  sl.registerFactory(
    () => RefundsCubit(
      repository: sl(),
      authLocalDataSource: sl(),
      fiscalIssuerDataRepository: sl(),
      branchLocalDataSource: sl(),
    ),
  );
  sl.registerFactory(
    () => ReportsBloc(getReportsUsecase: sl(), annulTicketUsecase: sl()),
  );
  sl.registerFactory(() => SettlementsBloc(getSettlementsUsecase: sl()));
  sl.registerFactory(
    () => ClientsBloc(
      getClients: sl(),
      addClient: sl(),
      deleteClient: sl(),
      priceListLocalDataSource: sl(),
      pdvLocalDataSource: sl(),
    ),
  );
  sl.registerFactory(
    () => SupplierPaymentsBloc(getSuppliers: sl(), makePayment: sl()),
  );
  sl.registerFactory(
    () => PaymentMethodsBloc(
      fetchPaymentMethods: sl(),
      fetchPaymentMethodsConfig: sl(),
      savePaymentMethodsConfig: sl(),
      adjustmentDisplayLocalDataSource: sl(),
    ),
  );
  sl.registerFactory(
    () => PaymentMethodCardsAdminBloc(
      fetchCardTypes: sl(),
      createCardType: sl(),
      updateCardType: sl(),
      deleteCardType: sl(),
      createInstallment: sl(),
      updateInstallment: sl(),
      deleteInstallment: sl(),
      patchLocalConfig: sl(),
    ),
  );
  sl.registerLazySingleton(
    () =>
        PriceListTypesBloc(fetchPriceListTypesUsecase: sl(), repository: sl()),
  );
  sl.registerLazySingleton(
    () => PdvConfigBloc(
      fetchPdvConfigUsecase: sl(),
      fetchBranchesUsecase: sl(),
      getVatCategoriesUsecase: sl(),
      repository: sl(),
    ),
  );
  sl.registerFactory(
    () => CheckoutBloc(
      authLocalDataSource: sl(),
      pdvLocalDataSource: sl(),
      priceListLocalDataSource: sl(),
      branchLocalDataSource: sl(),
      vatCategoryLocalDataSource: sl(),
      fiscalIssuerDataRepository: sl(),
      completeOrderUsecase: sl(),
      getTicketConfigUsecase: sl(),
      sendInvoiceUseCase: sl(),
      processPartialReturnUseCase: sl(),
      processStockDisposeUseCase: sl(),
      calculateOrderTaxesUseCase: sl(),
      trackComprobanteAndMaybeCheckUpdate: sl(),
      sharedPreferences: sl(),
      qrOrderIdLocalDataSource: sl(),
    ),
  );

  sl.registerLazySingleton(() => const ApplyPaymentMethodDiscountUseCase());
  sl.registerLazySingleton(() => const RunPaymentMethodCycleUseCase());
  sl.registerLazySingleton(
    () => CalculateOrderTaxesUseCase(
      pdvLocalDataSource: sl(),
      branchLocalDataSource: sl(),
      vatCategoryLocalDataSource: sl(),
    ),
  );

  // sl.registerFactory(() => PrinterBloc(printTicketUsecase: sl()));

  // Use cases
  sl.registerLazySingleton(() => ProductImagesRepository());
  sl.registerLazySingleton(() => GetProductsUsecase(sl(), sl(), sl()));
  sl.registerLazySingleton(() => ManageCartUsecase());
  sl.registerLazySingleton(() => SaveOrderUsecase(sl()));
  sl.registerLazySingleton(() => LoadSavedOrdersUsecase(sl()));
  sl.registerLazySingleton(() => CompleteOrderUsecase(sl()));
  sl.registerLazySingleton(() => GetReportsUsecase(sl()));
  sl.registerLazySingleton(() => GetSettlementsUsecase(sl()));
  sl.registerLazySingleton(() => GetClientsUsecase(sl()));
  sl.registerLazySingleton(() => AddClientUsecase(sl()));
  sl.registerLazySingleton(() => DeleteClientUsecase(sl()));
  sl.registerLazySingleton(() => GetSuppliersUsecase(sl()));
  sl.registerLazySingleton(() => MakeSupplierPaymentUsecase(sl()));
  sl.registerLazySingleton(() => GetTaxesUsecase(sl()));
  sl.registerLazySingleton(() => GetVatCategoriesUsecase(sl()));
  sl.registerLazySingleton(() => SendInvoiceUseCase(sl()));
  sl.registerLazySingleton(() => GetTicketConfigUsecase(sl()));
  sl.registerLazySingleton(() => FetchTicketConfigUsecase(sl()));
  sl.registerLazySingleton(() => UpdateTicketConfigUsecase(sl()));
  sl.registerLazySingleton(() => FetchPaymentMethodsUsecase(sl()));
  sl.registerLazySingleton(() => FetchPaymentMethodsConfigUsecase(sl()));
  sl.registerLazySingleton(() => SavePaymentMethodsConfigUsecase(sl()));
  sl.registerLazySingleton(() => FetchPaymentMethodCardTypesUsecase(sl()));
  sl.registerLazySingleton(() => CreatePaymentCardTypeUsecase(sl()));
  sl.registerLazySingleton(() => UpdatePaymentCardTypeUsecase(sl()));
  sl.registerLazySingleton(() => DeletePaymentCardTypeUsecase(sl()));
  sl.registerLazySingleton(() => CreatePaymentInstallmentUsecase(sl()));
  sl.registerLazySingleton(() => UpdatePaymentInstallmentUsecase(sl()));
  sl.registerLazySingleton(() => DeletePaymentInstallmentUsecase(sl()));
  sl.registerLazySingleton(() => PatchPaymentMethodLocalConfigUsecase(sl()));
  sl.registerLazySingleton(() => FetchPdvConfigUsecase(sl()));
  sl.registerLazySingleton(() => GetCashRegisterStatusUseCase(sl()));
  sl.registerLazySingleton(() => OpenCashRegisterUseCase(sl()));
  sl.registerLazySingleton(() => CloseCashRegisterUseCase(sl(), sl()));
  sl.registerLazySingleton(() => FetchPriceListTypesUsecase(sl()));
  sl.registerLazySingleton(() => FetchBranchesUsecase(sl()));
  sl.registerLazySingleton(() => FetchReturnReasonsUsecase(sl()));
  sl.registerLazySingleton(() => FetchDisposeReasonsUsecase(sl()));
  sl.registerLazySingleton(() => CreateDisposeReasonUsecase(sl()));
  sl.registerLazySingleton(() => DeleteDisposeReasonUsecase(sl()));
  sl.registerLazySingleton(() => FetchReturnsUsecase(sl()));
  sl.registerLazySingleton(
    () => GenerateCreditNoteUsecase(
      returnsRepository: sl(),
      completedOrdersRepository: sl(),
    ),
  );
  sl.registerLazySingleton(() => ProcessStockDisposeUseCase(sl()));
  sl.registerLazySingleton(
    () => AnnulTicketUsecase(
      generateCreditNoteUsecase: sl(),
      mercadoPagoService: sl(),
      mercadoPagoRepository: sl(),
      pvsRepository: sl(),
      returnsRepository: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => ProcessPartialReturnUseCase(
      returnsRepository: sl(),
      completedOrdersRepository: sl(),
    ),
  );
  sl.registerLazySingleton(() => BootstrapMercadoPagoCredentialsUsecase(sl()));
  sl.registerLazySingleton(() => BootstrapPvsCredentialsUsecase(sl()));
  sl.registerFactory(
    () => MercadoPagoQrBloc(
      mercadoPagoService: sl(),
      mercadoPagoRepository: sl(),
      authLocalDataSource: sl(),
      pdvConfigRepository: sl(),
    ),
  );
  sl.registerFactory(
    () => PvsQrBloc(
      pvsRepository: sl(),
      authLocalDataSource: sl(),
      pdvConfigRepository: sl(),
    ),
  );

  // sl.registerLazySingleton(() => PrintTicketUsecase(sl()));

  // Repository
  sl.registerLazySingleton<CashRegisterRepository>(
    () => CashRegisterRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<SavedOrdersRepository>(
    () => SavedOrdersRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<ReturnsRepository>(
    () => ReturnsRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
  );
  sl.registerLazySingleton<RefundsRepository>(
    () => RefundsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<SettlementsRepository>(
    () => SettlementsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<CompletedOrdersRepository>(
    () => CompletedOrdersRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
      branchLocalDataSource: sl(),
      vatCategoryLocalDataSource: sl(),
      clientLocalDataSource: sl(),
      taxLocalDataSource: sl(),
      paymentMethodRepository: sl(),
      taxRepository: sl(),
      qrOrderIdLocalDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<ClientRepository>(
    () => ClientRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );
  sl.registerLazySingleton<SupplierRepository>(
    () => SupplierRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );
  sl.registerLazySingleton<TaxRepository>(
    () => TaxRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );
  sl.registerLazySingleton<VatCategoryRepository>(
    () => VatCategoryRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<FiscalIssuerDataRepository>(
    () => FiscalIssuerDataRepositoryImpl(
      remoteDatasource: sl(),
      localDatasource: sl(),
    ),
  );
  sl.registerLazySingleton<InvoiceRepository>(
    () => InvoiceRepositoryImpl(remote: sl()),
  );
  sl.registerLazySingleton<TicketConfigRepository>(
    () => TicketConfigRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<PaymentMethodRepository>(
    () => PaymentMethodRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<PdvConfigRepository>(
    () => PdvConfigRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
      branchLocalDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<PriceListTypesRepository>(
    () => PriceListTypesRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
    ),
  );

  // ===== PRINTER =====
  if (kIsWeb) {
    // Datasource para Web
    sl.registerLazySingleton<PrinterWebDatasource>(
      () => PrinterWebDatasourceImpl(proxyUrl: 'http://localhost:3000'),
    );

    // Repository para Web
    sl.registerLazySingleton<PrinterRepository>(
      () => PrinterRepositoryImpl(webDatasource: sl()),
    );
  } else {
    // Datasource para Desktop/Mobile
    sl.registerLazySingleton<PrinterSocketDatasource>(
      () => PrinterSocketDatasourceImpl(),
    );
    // Térmica integrada PTA0130 (Android); en otras plataformas isAvailable=false.
    sl.registerLazySingleton<PrinterBuiltinDatasource>(
      () => PrinterBuiltinDatasource(),
    );

    // Repository para Desktop/Mobile
    sl.registerLazySingleton<PrinterRepository>(
      () => PrinterRepositoryImpl(
        printerDatasource: sl(),
        builtinDatasource: sl(),
      ),
    );
  }

  // UseCase (compartido)
  sl.registerLazySingleton(() => PrintTicketUsecase(sl()));

  // Bloc (compartido)
  sl.registerFactory(
    () => PrinterBloc(printTicketUsecase: sl(), printerLocalDataSource: sl()),
  );

  // Data sources
  sl.registerLazySingleton<ProductService>(() => ProductService(sl()));
  sl.registerLazySingleton<ProductRemoteDataSource>(
    () => ProductRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SavedOrdersLocalDataSource>(
    () => SavedOrdersLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<CompletedOrdersLocalDataSource>(
    () => CompletedOrdersLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<ReturnsService>(() => ReturnsService(sl()));
  sl.registerLazySingleton<ReturnsRemoteDataSource>(
    () => ReturnsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<StockDisposeService>(
    () => StockDisposeService(sl()),
  );
  sl.registerLazySingleton<StockDisposeRemoteDataSource>(
    () => StockDisposeRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<StockDisposeRepository>(
    () => StockDisposeRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<RefundsService>(() => RefundsService(sl()));
  sl.registerLazySingleton<RefundsRemoteDataSource>(
    () => RefundsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SettlementsService>(() => SettlementsService(sl()));
  sl.registerLazySingleton<SettlementsRemoteDataSource>(
    () => SettlementsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<CompletedOrdersService>(
    () => CompletedOrdersService(sl()),
  );
  sl.registerLazySingleton<CompletedOrdersRemoteDataSource>(
    () => CompletedOrdersRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<ClientLocalDataSource>(
    () => ClientLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<ClientService>(() => ClientService(sl()));
  sl.registerLazySingleton<ClientRemoteDataSource>(
    () => ClientRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SupplierLocalDataSource>(
    () => SupplierLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<SupplierService>(() => SupplierService(sl()));
  sl.registerLazySingleton<SupplierRemoteDataSource>(
    () => SupplierRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<TaxLocalDataSource>(
    () => TaxLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<TaxService>(() => TaxService(sl()));
  sl.registerLazySingleton<TaxRemoteDataSource>(
    () => TaxRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<VatCategoryLocalDataSource>(
    () => VatCategoryLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<VatCategoryService>(() => VatCategoryService(sl()));
  sl.registerLazySingleton<VatCategoryRemoteDataSource>(
    () => VatCategoryRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<FiscalIssuerDataService>(
    () => FiscalIssuerDataService(sl()),
  );
  sl.registerLazySingleton<FiscalIssuerDataLocalDatasource>(
    () => FiscalIssuerDataLocalDatasourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<FiscalIssuerDataRemoteDatasource>(
    () => FiscalIssuerDataRemoteDatasourceImpl(),
  );
  sl.registerLazySingleton<BranchLocalDataSource>(
    () => BranchLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<ReturnReasonLocalDataSource>(
    () => ReturnReasonLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<InvoiceService>(() => InvoiceService(sl()));
  sl.registerLazySingleton<InvoiceRemoteDataSource>(
    () => InvoiceRemoteDataSourceImpl(taxRepository: sl()),
  );
  sl.registerLazySingleton<TicketConfigLocalDataSource>(
    () => TicketConfigLocalDataSourceImpl(dbHelper: sl()),
  );
  sl.registerLazySingleton<TicketConfigService>(
    () => TicketConfigService(sl()),
  );
  sl.registerLazySingleton<TicketConfigRemoteDataSource>(
    () => TicketConfigRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PriceListLocalDataSource>(
    () => PriceListLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<PaymentMethodService>(
    () => PaymentMethodService(sl()),
  );
  sl.registerLazySingleton<PaymentMethodRemoteDatasource>(
    () => PaymentMethodRemoteDatasourceImpl(),
  );

  //! Features - Stock
  // Bloc
  sl.registerFactory(
    () => StockBloc(
      getAllProductsUsecase: sl(),
      getProductStockUsecase: sl(),
      // createProductUsecase: sl(),
      // updateProductUsecase: sl(),
      // deleteProductUsecase: sl(),
      addStockUsecase: sl(),
      removeStockUsecase: sl(),
      adjustStockUsecase: sl(),
      getStockMovementsUsecase: sl(),
    ),
  );

  // Usecases
  sl.registerLazySingleton(() => CreateProductUsecase(sl()));
  sl.registerLazySingleton(() => UpdateProductUsecase(sl()));
  sl.registerLazySingleton(() => DeleteProductUsecase(sl()));

  sl.registerLazySingleton(() => GetProductStockUsecase(sl()));
  sl.registerLazySingleton(() => GetAllProductsUsecase(sl()));
  sl.registerLazySingleton(() => AddStockUsecase(sl()));
  sl.registerLazySingleton(() => RemoveStockUsecase(sl()));
  sl.registerLazySingleton(() => AdjustStockUsecase(sl()));
  sl.registerLazySingleton(() => GetStockMovementsUsecase(sl()));

  // Repository
  sl.registerLazySingleton<StockRepository>(
    () => StockRepositoryImpl(
      productRepository: sl(),
      localDatasource: sl(),
      uuid: sl(),
    ),
  );

  // Datasource
  sl.registerLazySingleton<StockLocalDatasource>(
    () => StockLocalDatasourceImpl(databaseHelper: sl(), uuid: sl()),
  );

  // Database
  sl.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper.instance);

  //! External
  final sharedPreferences = await SharedPreferencesBootstrap.load();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton<Uuid>(() => const Uuid());
  sl.registerLazySingleton<Dio>(() => DioClient.instance);

  //! Customer display (dual screen)
  sl.registerLazySingleton<CustomerDisplayService>(() {
    if (!kIsWeb && Platform.isWindows) {
      return WindowsCustomerDisplayService(sl());
    }
    if (!kIsWeb && Platform.isAndroid) {
      return AndroidCustomerDisplayService(sl());
    }
    return NoOpCustomerDisplayService(sl());
  });

  // HTTP client
  sl.registerLazySingleton(() => http.Client());

  // Depends on SharedPreferences + PdvLocalDataSource
  sl.registerLazySingleton(
    () => TrackComprobanteAndMaybeCheckUpdateUseCase(
      sharedPreferences: sl(),
      pdvLocalDataSource: sl(),
      checkForUpdate: sl(),
    ),
  );
}

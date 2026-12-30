import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/customers/data/datasources/customers_local_datasource.dart';
import '../../features/customers/data/repositories/customers_repository_impl.dart';
import '../../features/customers/domain/repositories/customers_repository.dart';
import '../../features/customers/presentation/cubit/customers_cubit.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/expenses/data/repo/expenses_repository_impl.dart';
import '../../features/expenses/domain/datasource/expenses_local_datasource.dart';
import '../../features/expenses/domain/repo/expenses_repository.dart';
import '../../features/expenses/presentation/cubit/expenses_cubit.dart';
import '../../features/inventory/data/datasources/inventory_local_datasource.dart';
import '../../features/inventory/data/repositories/inventory_repository_impl.dart';
import '../../features/inventory/domain/repositories/inventory_repository.dart';
import '../../features/inventory/presentation/cubit/inventory_cubit.dart';
// Invoices
import '../../features/invoices/data/datasources/bill_invoices_local_datasource.dart';
import '../../features/invoices/data/datasources/invoices_local_datasource.dart';
import '../../features/invoices/data/repositories/bill_invoices_repository_impl.dart';
import '../../features/invoices/data/repositories/invoices_repository_impl.dart';
import '../../features/invoices/domain/repositories/bill_invoices_repository.dart';
import '../../features/invoices/domain/repositories/invoices_repository.dart';
import '../../features/invoices/presentation/cubit/billing_cubit.dart';
import '../../features/invoices/presentation/cubit/invoices_cubit.dart';
// Payments
import '../../features/payments/data/datasources/payments_local_datasource.dart';
import '../../features/payments/data/repositories/payments_repository_impl.dart';
import '../../features/payments/domain/repositories/payments_repository.dart';
import '../../features/payments/presentation/cubit/payments_cubit.dart';
// ERP v17 - Products
import '../../features/products/data/datasources/products_local_datasource.dart';
import '../../features/products/data/repositories/products_repository_impl.dart';
import '../../features/products/domain/repositories/products_repository.dart';
import '../../features/products/presentation/cubit/products_cubit.dart';
// ERP v17 - Suppliers
import '../../features/suppliers/data/datasources/suppliers_local_datasource.dart';
import '../../features/suppliers/data/repositories/suppliers_repository_impl.dart';
import '../../features/suppliers/domain/repositories/suppliers_repository.dart';
import '../../features/suppliers/presentation/cubit/suppliers_cubit.dart';
// ERP v17 - Hubs
import '../../features/hubs/data/datasources/hubs_local_datasource.dart';
import '../../features/hubs/data/repositories/hubs_repository_impl.dart';
import '../../features/hubs/domain/repositories/hubs_repository.dart';
import '../../features/hubs/presentation/cubit/hubs_cubit.dart';
// ERP v17 - Purchases
import '../../features/purchases/data/datasources/purchases_local_datasource.dart';
import '../../features/purchases/data/repositories/purchases_repository_impl.dart';
import '../../features/purchases/domain/repositories/purchases_repository.dart';
import '../../features/purchases/presentation/cubit/purchases_cubit.dart';
// ERP v17 - Stock Transfers
import '../../features/stock_transfers/data/datasources/stock_transfers_local_datasource.dart';
import '../../features/stock_transfers/data/repositories/stock_transfers_repository_impl.dart';
import '../../features/stock_transfers/domain/repositories/stock_transfers_repository.dart';
import '../../features/stock_transfers/presentation/cubit/transfers_cubit.dart';
// ERP v17 - Supplier Payments
import '../../features/supplier_payments/data/datasources/supplier_payments_local_datasource.dart';
import '../../features/supplier_payments/data/repositories/supplier_payments_repository_impl.dart';
import '../../features/supplier_payments/domain/repositories/supplier_payments_repository.dart';
import '../../features/supplier_payments/presentation/cubit/supplier_payments_cubit.dart';
// ERP v17 - Inventory Movements
import '../../features/inventory_movements/data/datasources/movements_local_datasource.dart';
import '../../features/inventory_movements/data/repositories/inventory_movements_repository_impl.dart';
import '../../features/inventory_movements/domain/repositories/inventory_movements_repository.dart';
import '../database/database_service.dart';
import '../services/audit_service.dart';
import '../services/backup_service.dart';
import '../services/daily_backup_schedule.dart';
import '../services/google_drive_service.dart';
import '../services/inventory_service.dart';
import '../services/pdf_service.dart';
import '../services/reporting_service.dart';
import '../services/operations_service.dart';
import '../services/session_service.dart';
import '../services/user_service.dart';
import '../services/print_service.dart';
import '../services/treasury_service.dart';
import '../services/wac_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Services
  sl.registerLazySingleton<DatabaseService>(() => DatabaseService());
  // Who is signed in, shared by the login screen and the app shell.
  sl.registerLazySingleton<SessionService>(() => SessionService());
  sl.registerLazySingleton<UserService>(() => UserService(sl<DatabaseService>()));
  sl.registerLazySingleton<PdfService>(() => PdfService());
  sl.registerLazySingleton<PrintService>(() => PrintService());
  sl.registerLazySingleton<BackupService>(
    () => BackupService(sl<DatabaseService>()),
  );

  // Google Drive — singleton حتى يحتفظ بالـ session في الذاكرة
  sl.registerLazySingleton<GoogleDriveService>(() => GoogleDriveService());

  sl.registerLazySingleton<AuditService>(
    () => AuditService(sl<DatabaseService>()),
  );

  ////

  // NOTE: Replace the empty string below with your Google OAuth Client ID (Desktop app).
  // Example:
  // sl.registerLazySingleton<GoogleDriveService>(() => GoogleDriveService(clientId: '1234-abc.apps.googleusercontent.com'));

  sl.registerLazySingleton<DailyBackupScheduler>(() => DailyBackupScheduler());

  // Auth feature registrations
  sl.registerFactory(() => AuthLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthLocalDataSource>()),
  );
  sl.registerFactory(() => AuthCubit(sl<AuthRepository>(), sl<SessionService>()));
  // Customers
  sl.registerFactory(() => CustomersLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<CustomersRepository>(
    () => CustomersRepositoryImpl(sl<CustomersLocalDataSource>()),
  );
  sl.registerFactory(() => CustomersCubit(sl<CustomersRepository>()));
  // Inventory
  sl.registerFactory(() => InventoryLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<InventoryRepository>(
    () => InventoryRepositoryImpl(sl<InventoryLocalDataSource>()),
  );
  sl.registerFactory(() => InventoryCubit(sl<InventoryRepository>()));
  // Transactions
  // sl.registerFactory(() => TransactionsLocalDataSource(sl<DatabaseService>()));
  // sl.registerFactory<TransactionsRepository>(
  //   () => TransactionsRepositoryImpl(
  //     sl<TransactionsLocalDataSource>(),
  //     sl<DatabaseService>(),
  //   ),
  // );
  // sl.registerFactory(() => TransactionsCubit(sl<TransactionsRepository>(), sl<CustomersRepository>()));
  // Invoices
  sl.registerFactory(() => InvoicesLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<InvoicesRepository>(
    () =>
        InvoicesRepositoryImpl(sl<InvoicesLocalDataSource>(), sl<PdfService>()),
  );
  sl.registerFactory(() => InvoicesCubit(sl<InvoicesRepository>()));

  sl.registerFactory(() => BillInvoicesLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<BillInvoicesRepository>(
    () => BillInvoicesRepositoryImpl(sl<BillInvoicesLocalDataSource>()),
  );
  sl.registerFactory(() => BillInvoicesCubit(sl<BillInvoicesRepository>()));
  // Payments
  sl.registerFactory(() => PaymentsLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<PaymentsRepository>(
    () => PaymentsRepositoryImpl(sl<PaymentsLocalDataSource>()),
  );
  sl.registerFactory(() => PaymentsCubit(sl<PaymentsRepository>()));
  // Dashboard
  sl.registerLazySingleton<DashboardCubit>(() => DashboardCubit());

  // Expenses
  sl.registerFactory(() => ExpensesLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<ExpensesRepository>(
    () => ExpensesRepositoryImpl(sl<ExpensesLocalDataSource>()),
  );
  sl.registerFactory<ExpensesCubit>(
    () => ExpensesCubit(
      sl<ExpensesRepository>(),
      dashboardCubit: sl<DashboardCubit>(),
    ),
  );

  // ── ERP Services ──────────────────────────────────────────────────
  sl.registerLazySingleton<WacService>(() => WacService(sl<DatabaseService>()));
  sl.registerLazySingleton<InventoryService>(
    () => InventoryService(sl<DatabaseService>(), sl<WacService>()),
  );
  sl.registerLazySingleton<TreasuryService>(
    () => TreasuryService(sl<DatabaseService>()),
  );
  sl.registerLazySingleton<ReportingService>(
    () => ReportingService(sl<DatabaseService>()),
  );
  sl.registerLazySingleton<OperationsService>(
    () => OperationsService(
      sl<DatabaseService>(),
      sl<InventoryService>(),
      sl<TreasuryService>(),
      sl<ReportingService>(),
    ),
  );

  // ── ERP v17 Products ───────────────────────────────────────────────
  sl.registerFactory(() => ProductsLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<ProductsRepository>(
    () => ProductsRepositoryImpl(sl<ProductsLocalDataSource>()),
  );
  sl.registerFactory(() => ProductsCubit(sl<ProductsRepository>()));

  // ── ERP v17 Suppliers ──────────────────────────────────────────────
  sl.registerFactory(() => SuppliersLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<SuppliersRepository>(
    () => SuppliersRepositoryImpl(sl<SuppliersLocalDataSource>()),
  );
  sl.registerFactory(() => SuppliersCubit(sl<SuppliersRepository>()));

  // ── ERP v17 Hubs ───────────────────────────────────────────────────
  sl.registerFactory(() => HubsLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<HubsRepository>(
    () => HubsRepositoryImpl(sl<HubsLocalDataSource>()),
  );
  sl.registerFactory(() => HubsCubit(sl<HubsRepository>()));

  // ── ERP v17 Purchases ──────────────────────────────────────────────
  sl.registerFactory(
    () => PurchasesLocalDataSource(
      sl<DatabaseService>(),
      sl<WacService>(),
      sl<InventoryService>(),
    ),
  );
  sl.registerFactory<PurchasesRepository>(
    () => PurchasesRepositoryImpl(sl<PurchasesLocalDataSource>()),
  );
  sl.registerFactory(() => PurchasesCubit(sl<PurchasesRepository>()));

  // ── ERP v17 Stock Transfers ────────────────────────────────────────
  sl.registerFactory(
    () => StockTransfersLocalDataSource(
      sl<DatabaseService>(),
      sl<WacService>(),
      sl<InventoryService>(),
    ),
  );
  sl.registerFactory<StockTransfersRepository>(
    () => StockTransfersRepositoryImpl(sl<StockTransfersLocalDataSource>()),
  );
  sl.registerFactory(() => TransfersCubit(sl<StockTransfersRepository>()));

  // ── ERP v17 Supplier Payments ──────────────────────────────────────
  sl.registerFactory(() => SupplierPaymentsLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<SupplierPaymentsRepository>(
    () => SupplierPaymentsRepositoryImpl(sl<SupplierPaymentsLocalDataSource>()),
  );
  sl.registerFactory(
    () => SupplierPaymentsCubit(sl<SupplierPaymentsRepository>()),
  );

  // ── ERP v17 Inventory Movements ────────────────────────────────────
  sl.registerFactory(() => MovementsLocalDataSource(sl<DatabaseService>()));
  sl.registerFactory<InventoryMovementsRepository>(
    () => InventoryMovementsRepositoryImpl(sl<MovementsLocalDataSource>()),
  );
}

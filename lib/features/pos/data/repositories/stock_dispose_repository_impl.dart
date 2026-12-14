import 'package:punto_venta_app/features/pos/data/datasources/stock_dispose_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/models/create_dispose_reason_request_model.dart';
import 'package:punto_venta_app/features/pos/data/models/stock_dispose_request_model.dart';
import 'package:punto_venta_app/features/pos/data/models/stock_dispose_response_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/dispose_reason.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/stock_dispose_repository.dart';

class StockDisposeRepositoryImpl implements StockDisposeRepository {
  final StockDisposeRemoteDataSource remoteDataSource;
  List<DisposeReason>? _cachedReasons;

  StockDisposeRepositoryImpl({required this.remoteDataSource});

  @override
  List<DisposeReason>? get cachedDisposeReasons => _cachedReasons;

  @override
  Future<List<DisposeReason>> fetchDisposeReasons() async {
    final models = await remoteDataSource.getDisposeReasons();
    final reasons = models
        .where((m) => m.enabled)
        .map((m) => m.toEntity())
        .toList();
    _cachedReasons = reasons;
    return reasons;
  }

  @override
  Future<DisposeReason> createDisposeReason({
    required String code,
    required String description,
  }) async {
    final model = await remoteDataSource.createDisposeReason(
      CreateDisposeReasonRequestModel(code: code, description: description),
    );
    final created = model.toEntity();
    _cachedReasons = [...?_cachedReasons, created];
    return created;
  }

  @override
  Future<void> deleteDisposeReason(int reasonId) async {
    await remoteDataSource.deleteDisposeReason(reasonId);
    final cached = _cachedReasons;
    if (cached == null) return;
    _cachedReasons = cached.where((r) => r.id != reasonId).toList();
  }

  @override
  Future<StockDisposeResponseModel> disposeStock(
    StockDisposeRequestModel request,
  ) async {
    return remoteDataSource.disposeStock(request);
  }
}

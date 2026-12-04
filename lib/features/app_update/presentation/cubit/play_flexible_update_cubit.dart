import 'package:flutter_bloc/flutter_bloc.dart';

class PlayFlexibleUpdateCubit extends Cubit<bool> {
  PlayFlexibleUpdateCubit() : super(false);

  void markFlexibleDownloaded() => emit(true);

  void markFlexibleInstalled() => emit(false);
}

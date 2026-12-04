import 'package:flutter_bloc/flutter_bloc.dart';
import 'ui_event.dart';
import 'ui_state.dart';

class UiBloc extends Bloc<UiEvent, UiState> {
  UiBloc() : super(const UiLoaded()) {
    on<SetQuantity>(_onSetQuantity);
    on<ToggleDeleteMode>(_onToggleDeleteMode);
    on<ToggleBarcodeSearch>(_onToggleBarcodeSearch);
    on<SetBarcodeSearchEnabled>(_onSetBarcodeSearchEnabled);
    on<ResetQuantity>(_onResetQuantity);
    on<ResetUiState>(_onResetUiState);
    on<SetCartMode>(_onSetCartMode);
    on<OpenConfirmationPanel>(_onOpenConfirmationPanel);
    on<CloseConfirmationPanel>(_onCloseConfirmationPanel);
    on<SetMpQrActive>(_onSetMpQrActive);
  }

  void _onSetQuantity(SetQuantity event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(selectedQuantity: event.quantity));
    }
  }

  void _onToggleDeleteMode(ToggleDeleteMode event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(isDeleteMode: !currentState.isDeleteMode));
    }
  }

  void _onToggleBarcodeSearch(
      ToggleBarcodeSearch event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(
          isBarcodeSearchEnabled: !currentState.isBarcodeSearchEnabled));
    }
  }

  void _onSetBarcodeSearchEnabled(
    SetBarcodeSearchEnabled event,
    Emitter<UiState> emit,
  ) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      if (currentState.isBarcodeSearchEnabled == event.enabled) return;
      emit(currentState.copyWith(isBarcodeSearchEnabled: event.enabled));
    }
  }

  void _onResetQuantity(ResetQuantity event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(selectedQuantity: 1));
    }
  }

  void _onResetUiState(ResetUiState event, Emitter<UiState> emit) {
    emit(const UiLoaded());
  }

  void _onSetCartMode(SetCartMode event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(cartMode: event.mode));
    }
  }

  void _onOpenConfirmationPanel(
      OpenConfirmationPanel event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(showConfirmationPanel: true));
    }
  }

  void _onCloseConfirmationPanel(
      CloseConfirmationPanel event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      emit(currentState.copyWith(
        showConfirmationPanel: false,
        isMpQrActive: false,
      ));
    }
  }

  void _onSetMpQrActive(SetMpQrActive event, Emitter<UiState> emit) {
    if (state is UiLoaded) {
      final currentState = state as UiLoaded;
      if (currentState.isMpQrActive == event.isActive) return;
      emit(currentState.copyWith(isMpQrActive: event.isActive));
    }
  }
}

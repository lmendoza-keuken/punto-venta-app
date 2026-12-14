# Features map

## Modules (`lib/features/`)

| Feature | Rol |
|---------|-----|
| `splash` | Arranque: update check Windows (Firestore) / Android (Remote Config + Play) + → `/login` |
| `auth` | Google (+ email/password manual si `kAuthMockEnabled`) → empresas Firestore/mock → selección empresa → login cajero (`POST users/login-cashier` / mock); cambio rápido de cajero; bootstrap de config de empresa |
| `pos` | Feature monolítica: catálogo, carrito, checkout, QR MP/PVS, caja, reportes, liquidaciones, proveedores, etiquetas, impresión, config PDV |
| `pvs_registration` | Alta cuenta PVS: tipos Monotributista / RI / Sociedades; precarga email+domicilio (+ coords opcionales vía geocode/GPS + mapa); DNI+OCR; constancias con validación de emisión ≤3 meses; si hay docs en `pvsAccountRegistrations` lista todas las solicitudes (más reciente primero) y permite iniciar otra; Storage `{enterpriseId}/pvs_account_registrations/{id}` → Firestore `pointOfSale/{enterpriseId}/pvsAccountRegistrations`; sidebar |
| `stock` | Stock y movimientos locales (SQLite) |
| `customer_display` | Pantalla cliente sincronizada con carrito/QR/ads; en cobro muestra Total a cobrar (`adjustedTotal`) si hay desc./recargo de medios |
| `app_update` | Windows: Firestore + download/verify/launch installer. Android: Remote Config (`APP_UPDATE_DATA` / `pos`) + InAppUpdate flexible + banner INSTALAR |

## Routes (`go_router`)

Definidas en [`lib/app/routes/route_paths.dart`](../lib/app/routes/route_paths.dart) y [`lib/app/routes/app_router.dart`](../lib/app/routes/app_router.dart).

### Sin shell (auth / splash)

| Path | Page |
|------|------|
| `/` | `SplashPage` |
| `/login` | `LoginPage` |
| `/company-selection` | `CompanySelectionPage` |
| `/credentials` | `CredentialsPage` (`extra`: email, companyId, companyName) |

### Shell (`MainLayoutShell` + sidebar/drawer + customer display binder)

| Path | Page / notes |
|------|----------------|
| `/pos` | `PosMainPage` (+ `CashRegisterCubit.fetchStatus()` scoped) |
| `/stock` | `StockManagementPage` |
| `/reports` | `ReportsPage` (+ `ReportsBloc` scoped) |
| `/product-labels` | `ProductLabelsPage` |
| `/user-registration` | `UserRegistrationPage` + scoped `PvsRegistrationBloc` (`pvs_registration`; sidebar; gated by `FeatureFlags.showUserRegistration`) |
| `/pending-settlements` | `PendingSettlementsPage` (+ `SettlementsBloc`) |
| `/supplier-payments` | `SupplierPaymentsPage` (+ `SupplierPaymentsBloc` + load) |
| `/settings` | Placeholder “Próximamente” (settings reales vía dialogs desde sidebar/header) |

## POS domains (inside `features/pos`)

| Dominio | Presentation típica |
|---------|---------------------|
| Catálogo / búsqueda / categorías | `ProductBloc`, grid, category tabs |
| Carrito / órdenes guardadas | `CartBloc`, `SavedOrdersBloc` |
| Checkout / impuestos / pagos | `CheckoutBloc`, `CheckoutConfirmationCubit`, payment methods; `RunPaymentMethodCycleUseCase` (ciclo por método 1=N: base→%→ajustado→cash/vuelto) + `ApplyPaymentMethodDiscountUseCase`; en débito/crédito con `card_types` se elige marca + cuotas (`effectiveDiscount` = % de la cuota; días del % = días de esa cuota); `POST tickets/` y el ticket llevan `card_type` + `installments`; desc./recargo en ticket vía `PaymentAdjustmentDisplayMode` (`footer` \| `itemInline` \| `itemLevel`, preferencia **por medio** + días habilitados del medio o de la cuota; multi-método aplica varios modos a la vez). Reimpresión desde reportes (preview) restaura `baseTotal` / `paymentAdjustmentNet` / `paymentAdjustmentDisplayMode` y `originalUnitPrice` desde el payload. Detalle: [payment-method-adjustment-flow.md](payment-method-adjustment-flow.md) |
| QR Mercado Pago / PVS | `MercadoPagoQrBloc`, `PvsQrBloc` |
| Caja | `CashRegisterCubit` |
| Reembolsos / devoluciones | `RefundsCubit`, returns use cases |
| Reportes / tickets | `ReportsBloc`, `ReportsPage` |
| Liquidaciones pendientes | `SettlementsBloc`, `PendingSettlementsPage` |
| Pagos a proveedores | `SupplierPaymentsBloc` |
| Etiquetas | `ProductLabelsBloc`, `ProductLabelsPage` |
| Impresión | `PrinterBloc` + templates ESC/POS |
| Config PDV / listas de precio | `PdvConfigBloc`, `PriceListTypesBloc`, `PaymentMethodsBloc`; caja lee `%`, días y `discount_mode` de `GET payment_methods/` (método o cuota). Confirmación lista solo medios con `is_enabled` y sin `deleted_at`. Settings de medios: diálogo (GET/PUT `configuration/payment_methods/v2` con `%`, días, `discount_mode` del ticket, `is_enabled` y tarjetas/cuotas). Cada tarjeta tiene switch para habilitar; si hay `deleted_at`, se muestra en gris como dado de baja y el switch queda bloqueado. La sección de tarjetas/cuotas se muestra solo si `GET payment_methods/` trae `is_card: "S"`. Al agregar una cuota o tarjeta repetida, el aviso queda en el diálogo de alta. Sin cuotas, `%` y días en el método; con cuotas, `%` y días por cuota (se ocultan los del método). Al abrir, pinta catálogo + cache de config de la sesión y refresca en segundo plano; cada tarjeta arma el cuerpo al expandir. Cancelar avisa si hay cambios sin guardar |
| Motivos de mal estado | Diálogo admin `DisposeReasonSettingsDialog`: lista, alta y baja de `stock/dispose-reasons` |
| Clientes | `ClientsBloc` |

## BLoC / Cubit scope

**Globales** (aprox. en `main.dart` `MultiBlocProvider`): Theme, Splash, Auth, Product, Cart, Ui, SavedOrders, Reports, Clients, Printer, PaymentMethods, PdvConfig, Checkout, PlayFlexibleUpdate (Android).

**Scoped por ruta / árbol:** CashRegister (POS), Settlements, SupplierPayments, ProductLabels (page), Confirmation cubit, etc.

**Lazy singletons DI:** `PriceListTypesBloc`, `PdvConfigBloc`.

## Auth presentation path

Nota: carpeta `lib/features/auth/prensetation/` (typo histórico). No renombrar sin tarea dedicada.

## Cómo extender

Nueva pantalla o flujo: seguir [skills/view-flow/SKILL.md](skills/view-flow/SKILL.md) y actualizar esta tabla de rutas/dominios.

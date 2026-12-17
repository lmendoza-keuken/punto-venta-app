# Endpoints

## Base URL (POS backend)

No hay `.env` de URL del POS. Por empresa:

1. Firestore `enterprisesLicense/{enterpriseId}` → `pointOfSaleUrlList` (o legacy `pointOfSaleUrl`).
2. [`ApiConfig.updateCompanyConfig`](../lib/core/config/api_config.dart) setea lista + URL activa.
3. `DynamicBaseUrlInterceptor` aplica `ApiConfig.validatedBaseUrl` en cada request Dio.
4. `BaseUrlFailover` rota URL ante errores de conexión/timeout (solo en métodos marcados abajo).

Auth: `TokenInjectorInterceptor` → `Authorization: Bearer <token>`.

Helpers legacy de path también viven en `ApiConfig` (`productosUrl`, `loginUrl`, etc.); la fuente de verdad de contratos es Retrofit en los datasources.

## Failover (`BaseUrlFailover.runWithFailover`)

Usado hoy en:

| Área | Método / path |
|------|----------------|
| Auth | `POST users/login-cashier` |
| Invoice | `POST tickets/` |
| Returns | `POST returns/total`, `POST returns/partial` |
| Refunds | `POST refunds/cash` |
| Stock dispose | `POST/DELETE stock/dispose-reasons*`, `POST stock/dispose` |

Al agregar writes críticos, considerar el mismo wrapper (ver skill `add-endpoint`).

## Retrofit — POS / Auth

Paths relativos a la base URL de la empresa.

### Auth

| Method | Path | Service / file |
|--------|------|----------------|
| POST | `users/login-cashier` | `UserApiService` — `lib/features/auth/data/datasources/user_api_datasource.dart` |

### Products / catalog

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `articles/` | `ProductService` — `product_remote_data_datasource.dart` |
| GET | `articles/{article_id}` | idem |
| GET | `barcodes/` | idem |
| GET | `barcodes/{barcode_id}` | idem |
| GET | `prices_list/` | idem |
| GET | `categories/` | idem |

Queries típicas: `skip`, `limit`, `list_id`, `is_suspended_sale`.

### Tickets / invoice

| Method | Path | Service / file |
|--------|------|----------------|
| POST | `tickets/` | `InvoiceService` — `invoice_remote_datasource.dart` |
| GET | `tickets/` | `CompletedOrdersService` — `completed_orders_remote_datasource.dart` |
| GET | `tickets/{id}` | idem |

`POST tickets/` paymentMethods: `id`, `amount` (ajustado), `details` con `discount` (% medio), `discountMode` (`footer`\|`itemInline`\|`itemLevel`), `card_type` / `installments` si el cobro eligió tarjeta/cuotas, y campos opcionales (cheque/transferencia/QR). No se envía `discount` en la raíz del ticket ni `discount`/`discountMode`/`card_type`/`installments` en la raíz del medio. El % neto va en `items[].discount`. `total` = suma a cobrar. En `items[]`: `originalUnitPrice` (base), `unitPrice` (ajustado), `print_price` (impresión: `unitPrice` en `itemInline`/`itemLevel`, `originalUnitPrice` en `footer`), `discount` (% neto); impuestos × taxFactor. El ticket imprime marca y cuotas bajo el medio.

### Returns

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `returns/reasons` | `ReturnsService` — `returns_remote_datasource.dart` |
| GET | `returns/` | idem (`date`) |
| POST | `returns/total` | idem |
| POST | `returns/partial` | idem |
| POST | `returns/qr-refund` | idem |

### Refunds

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `refunds/reasons` | `RefundsService` — `refunds_remote_datasource.dart` |
| POST | `refunds/cash` | idem |

### Stock dispose

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `stock/dispose-reasons` | `StockDisposeService` — `stock_dispose_remote_datasource.dart` |
| POST | `stock/dispose-reasons` | idem |
| DELETE | `stock/dispose-reasons/{reason_id}` | idem |
| POST | `stock/dispose` | idem |

### Settlements

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `settlements/pending/collectors` | `SettlementsService` — `settlements_remote_datasource.dart` |
| GET | `settlements/pending/{collector_id}` | idem |
| GET | `settlements/pending/{collector_id}/canceled_items` | idem |
| GET | `settlements/pending/{collector_id}/disposed_items` | idem |

### PDV / cash / branches

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `configuration/` | `PdvService` — `pdv_remote_datasource.dart` (incl. `auto_camera_barcode_scan`) |
| PUT | `configuration/` | idem (body puede incluir `auto_camera_barcode_scan`) |
| GET | `branches/` | idem |
| GET | `cash-account/` | idem |
| PUT | `cash-account/` | idem |

### Payment methods

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `payment_methods/` | `PaymentMethodService` — `payment_method_remote_datasource.dart` |
| GET | `configuration/payment_methods/v2` | idem — settings: sucursales, `%`, QR, días, `discount_mode`, `is_enabled` y `card_types` con IDs |
| PUT | `configuration/payment_methods/v2` | idem — mismo shape; el backend sincroniza `%`, QR, `discount_mode`, `is_enabled` y tarjetas/cuotas |

`GET payment_methods/` — catálogo de caja. Front: `PaymentMethodModel` / entidad `PaymentMethod`.
Campos:
- `id`, `description`, `short_description`, `deleted_at`
- `is_enabled`: boolean. `false` oculta el medio en confirmación. `deleted_at` con valor pesa más: el medio está dado de baja.
- `is_card`: `"S"` \| `"N"`. Settings muestra tarjetas/cuotas solo si es `S`.
- `discount` (double?, % con signo del medio)
- `discount_enabled_weekdays`: `[1..7]` (`1`=lun … `7`=dom). Vacío `[]` = % nunca. En métodos **con cuotas** el backend manda `[]`; los días reales van en cada cuota.
- `discount_mode`: `footer` \| `itemInline` \| `itemLevel`. Caja lo usa para el ticket.
- `qr_type` opcional (`MP` \| `PVS`)
- `card_types` (solo si el método tiene tarjetas): lista de marcas **sin IDs**
  - `type` (`visa` \| `mastercard` \| `amex` \| `naranja` \| …), `description`
  - `installments[]`: `quantity` (cuotas), `discount` (% de esa cuota), `discount_enabled_weekdays` (`[1..7]`)

Caja usa este catálogo como fuente de `%`, días y `discount_mode`. Si una cuota llega sin `discount_enabled_weekdays`, se completan desde `GET configuration/payment_methods/v2`. Si el catálogo omite `discount_mode`, se usa el de v2.

Settings de tarjetas/cuotas: `GET`/`PUT configuration/payment_methods/v2`. El PUT envía `card_types` sin IDs (`type`, `description`, `installments[].quantity/discount/discount_enabled_weekdays`); el backend crea/actualiza/borra. El GET/response incluye `id` de tarjeta y cuota.

Ejemplo: [`docs/examples/payment_methods_response_example.json`](examples/payment_methods_response_example.json).

En cobro, si el medio tiene `card_types`, el PDV pide marca + cuota. El `%` efectivo es el de la cuota (`effectiveDiscount`). En `POST tickets/` cada medio puede llevar:
- `card_type` (`visa` \| …)
- `installments` (cantidad)
- `discount` = % efectivo de la cuota (o del medio si no hay cuota)

`GET`/`PUT configuration/payment_methods/v2` — cada ítem de `payment_methods_config` incluye:
- `payment_method_id`, `branches_selected`
- `discount` (% del medio; positivo descuento, negativo recargo)
- `qr_type` (`MP` \| `PVS` \| `null` para sacar el QR)
- `discount_enabled_weekdays` del **método** (sin cuotas: efectivo, transferencia, cuenta corriente, QR):
  - **PUT** y **GET**: `[1,2,3,4,5,6,7]` (`1`=lun … `7`=dom)
  - vacío `[]` = % nunca; omitido en GET viejo → default todos
- Si el método **tiene cuotas**, los días de verdad van en cada cuota. El campo del método puede ir `[]` (o default de UI). Front: `card_types` con cuotas → `installment.discount_enabled_weekdays`; si no → días del método.
- `card_types[]`:
  - **PUT**: `type`, `description` (siempre; si viene vacío se manda el `type`), `installments[{quantity, discount, discount_enabled_weekdays}]` (sin IDs; días en `[1..7]`)
  - **GET**: además `id` de tarjeta y de cada cuota; días de cuota en `[1..7]`
- `discount_mode`: cómo se muestra desc./recargo en el ticket (`footer` \| `itemInline` \| `itemLevel`). Viaja en GET y PUT. SharedPreferences queda como espejo local.
- `is_enabled`: boolean. Settings lo cambia con un switch. Caja oculta el medio si es `false`.

### Ticket config / clients / suppliers / taxes

| Method | Path | Service / file |
|--------|------|----------------|
| GET | `ticket_config/` | `TicketConfigService` — `ticket_config_remote_datasource.dart` |
| PUT | `ticket_config/` | idem |
| GET | `pdv/` | `ClientService` — `client_remote_datasource.dart` |
| GET | `suppliers/` | `SupplierService` — `supplier_remote_datasource.dart` |
| POST | `suppliers/reception/` | idem |
| GET | `taxes/` | `TaxService` — `tax_remote_datasource.dart` |
| GET | `vat-categories/` | `VatCategoryService` — `vat_category_remote_datasource.dart` |
| GET | `configuration/fiscal-data` | `FiscalIssuerDataService` — `fiscal_issuer_data_remote_datasource.dart` |
| GET | `price-list-types/` | `PriceListTypesService` — `price_list_types_remote_datasource.dart` |

Todos los datasources POS anteriores viven bajo `lib/features/pos/data/datasources/` salvo auth.

## Externos (no Retrofit POS)

### Mercado Pago — `lib/core/services/mercado_pago_service.dart`

Base: `https://api.mercadopago.com`

| Method | Path |
|--------|------|
| POST | `/v1/orders` |
| GET | `/v1/orders/{orderId}` |
| POST | `/v1/orders/{orderId}/cancel` |
| POST | `/v1/orders/{orderId}/refund` |
| POST | `/pos` |

Credenciales / POS config también tocan Firestore (`mercado_pago_remote_datasource.dart`, p. ej. `/distribution/{enterpriseId}`).

### PVS — `lib/core/services/pvs_service.dart`

Base: `https://api01.pvssa.com.ar`

| Method | Path |
|--------|------|
| POST | `/oauth2/token` |
| POST | `/external/connect/api/v1/qr/pvs` |
| GET | `/external/connect/api/v1/transactions/qrpvs/{qrId}` |
| POST | `/external/connect/api/v1/qr/pvs/reverse` |
| POST | `/qrhomo/v1/homo/payment` (mock homologación) |

### Firestore / Identity

- SDK `cloud_firestore` en plataformas no Windows.
- En **Windows**: REST (`firestore.googleapis.com`) + Identity Toolkit (workarounds C++ SDK). Ver datasources de auth y `app_update`.
- Update check Windows: colección/doc `appVersionsInfo/punto_venta` (ver feature `app_update`).
- Update check Android: Remote Config param `APP_UPDATE_DATA` → key `pos` (`minVersionCode` / `enterprises[]` / `updateUrl`) + Play In-App Update.

## Mantener este archivo

Cada endpoint Retrofit nuevo o path externo nuevo debe agregarse aquí en la misma PR/cambio.

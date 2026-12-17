# Flujo: descuento / recargo por medio de pago

Documento de referencia del comportamiento actual en confirmación de pago, ciclo por método, “Paga con”, multi-método, ticket e impuestos.

Código clave:

- `RunPaymentMethodCycleUseCase` — ciclo 1 = N
- `ApplyPaymentMethodDiscountUseCase` — fórmula `%` y factor de impuestos
- `CheckoutConfirmationCubit` — bases por método (sin autodistribuir) + emit de totales
- `CheckoutBloc` + templates de ticket — impresión / factura

---

## Resumen para explicar

### Idea central

Hay **dos montos distintos** por medio de pago:

1. **Porción de la venta (base)** — pedazo del Total venta que “cubre” ese medio.  
2. **Lo que se cobra (ajustado)** — esa base después del % del medio (descuento o recargo).

```text
ajustado = base × (1 − discount/100)
```

- `discount > 0` → descuento (se cobra menos)  
- `discount < 0` → recargo (se cobra más)  
- **“Paga con”** solo existe en efectivo y **no** entra en la fórmula del % (sirve para vuelto).

**Total a cobrar** = suma de lo ajustado de todos los medios.  
**Neto** = Total a cobrar − Total venta.

### Un solo método

- La base es todo el Total venta.  
- Se aplica el % → Total a cobrar.  
- Si es **efectivo**: aparece “Paga con” (recibido / vuelto).  
- Si es **tarjeta / transferencia / QR**: no hay “Paga con”; se cobra el ajustado completo.

### Varios métodos (flujo por saldo, sin autodistribuir)

Cada método guarda su propia base. Editar uno **no** reescribe los demás.

```text
base = cobrado / (1 − discount/100)   ← solo el método editado
Pendiente = Total venta − Σ bases
```

**UI método único:** efectivo = *Paga con* + Cambio/Falta; resto = *Monto a
cobrar*, para poder dejar un cobro **parcial** antes de agregar otro.

Al **quitar** medios y quedar uno: se conserva ese medio **y su monto** (Paga
con / cobrado). No se vuelve a forzar el Total venta ni se resetea el recibido.

Al **agregar** un método:

1. Se commitea el monto del input actual (persiste *Paga con* / parcial).  
2. Si el único medio tenía cobrado parcial → su base se fija y el **saldo**  
   (`Total venta − base`) precarga el nuevo. No se pisa el recibido de efectivo.  
3. Si no hay **Efectivo** en la lista → se agrega Efectivo directo (sin diálogo).  
4. Si ya hay Efectivo → diálogo para elegir el siguiente.  
5. Cadena de **saldo** al blur en multi:  
   `saldo = Total venta − Σ bases[0..i]` → medio `i+1`.

Ejemplo (Total venta **38.244**, efectivo −5,84%):

```text
1) Efectivo solo → Paga con $ 20.000 (parcial; a pagar completo sería ~36.010)
2) + Agregar → Efectivo conserva $ 20.000; 2º medio precarga saldo de venta
3) Blur en el 2º con solo una parte → saldo al 3º (o + Agregar)
```

El rótulo **Recargo/Descuento medios de pago** bajo Total a cobrar solo se muestra
cuando la asignación de bases está completa (evita un “descuento” falso por faltante).

**UI:** `Total venta` → métodos (input cobrado por fila) → resumen (`Total a cobrar`, asignado, pendiente, vuelto).

### Ejemplo rápido

Factura **38.244** · efectivo −0,31% · tarjeta +13,22% · tarjeta lleva **18.244** de base:

```text
Efectivo  base 20.000 → cobra 19.938
Tarjeta   base 18.244 → cobra 20.655,86   ← en el plástico
────────────────────────────────────────
Total a cobrar           40.593,86
Recargo neto              2.349,86
```

---

## 1. Conceptos

| Concepto | Significado |
|----------|-------------|
| **Total venta** (`baseTotal` / `state.totalAmount`) | Total de la venta con impuestos de carrito (IIBB, percepciones, etc.), **antes** del % del medio de pago. |
| **Monto a pagar** (`PaymentMethod.amount`) | Porción **base** asignada a ese método. En multi, la suma de bases debe cerrar el Total venta. |
| **`discount`** | % con signo desde backend: `> 0` descuento, `< 0` recargo, `0`/null sin ajuste. |
| **Monto ajustado** | `base * (1 - discount/100)` redondeado a 2 decimales. |
| **Total a cobrar** (`adjustedTotal`) | Suma de montos ajustados de todos los métodos. |
| **Neto** (`netAdjustment`) | `adjustedTotal - baseTotal` (`> 0` recargo neto, `< 0` descuento neto). |
| **Paga con** (`receivedAmount`) | Solo **efectivo**: lo que el cajero registra como recibido. **No** entra en la fórmula del `%`. |

---

## 2. Fórmula del %

```text
adjusted = round2(base * (1 - discount / 100))
```

Ejemplos:

- Base `20.000`, `discount = -10.92` (recargo) → `20.000 * 1.1092 = 22.184`
- Base `18.244`, `discount = 9.35` (descuento) → `18.244 * (1 - 0.0935) ≈ 16.547`

El `%` se aplica **siempre sobre la base (`amount`)**, nunca sobre “Paga con”.

---

## 3. Ciclo por un método (unidad)

```text
base (amount o Total venta si es único)
        │
        ▼
  apply % (discount)
        │
        ▼
    adjusted
        │
        ├── no efectivo → listo (sin receivedAmount)
        │
        └── efectivo → definir "Paga con" (preset o editado)
                         cambio local = max(0, received - adjusted)
```

Implementación: `RunPaymentMethodCycleUseCase.runOne`.

### Preset de “Paga con” (efectivo)

| Caso | Paga con (default) | Qué representa el vuelto |
|------|--------------------|---------------------------|
| **1 método + descuento** | Total a cobrar (ajustado) | Exacto → cambio 0; si recibe de más → vuelto |
| **1 método + recargo / 0%** | Monto ajustado | Exacto → cambio 0 |
| **Multi + efectivo** | Porción **ajustada** de ese efectivo | El % **no** es vuelto; solo exceso real |

Si el cajero edita “Paga con”, el ciclo respeta ese valor (`presetCashReceived: false`).

---

## 4. Varios métodos = mismo ciclo en loop (sin autodistribuir)

```text
1) Cada método tiene su base (amount). No hay esponja automática.
      Al agregar: nuevo.amount = max(Total venta − Σ bases, 0)
      Al editar: solo cambia ese índice (cobrado → baseFromAdjusted)

2) for each método:
      runOne(base = amount de ese método)

3) Totales (recalculo de suma, no de reparto):
      adjustedTotal  = sum(adjusted_i)
      netAdjustment = adjustedTotal - Total venta
      totalReceived  = sum(efectivo.received ?? adjusted) + sum(noEfectivo.adjusted)
      change global  = max(0, totalReceived - adjustedTotal)
      Pendiente      = Total venta − Σ bases   (si > 0)
```

Confirmar exige cobertura completa:
- **Multi:** `Σ bases ≈ Total venta` (excedente solo si es cambio de efectivo).
- **Efectivo único:** `Paga con ≥ Total a cobrar` (si no → Falta y Confirmar deshabilitado).
- **Otro medio único:** monto cobrado (ajustado) ≥ venta completa con el % de ese medio.

El banner **Falta** también se muestra encima de Confirmar / Cancelar.

### UI por fila (multi)

| Método | Campos |
|--------|--------|
| **No efectivo** | `Monto a cobrar` (ajustado editable) + badge % / porción venta |
| **Efectivo** | `Paga con (Recibido)` + helper a pagar / porción venta |

### Orden de pantalla

```text
Total venta
Métodos de pago (+ Agregar: Efectivo primero si falta)
Total a cobrar / neto / asignado / pendiente / vuelto
```

### ¿El segundo método “tiene en cuenta el saldo” del primero?

**Al agregarlo, sí como precarga:** recibe el faltante de venta en ese momento.  
**Al Cambiar (reemplazar) un medio, también:** la base del nuevo = `Total venta − Σ bases de los demás` (mismo criterio que al agregar). No se arrastra el “Monto a cobrar” ajustado del medio anterior (con otro % eso deformaba la porción).  
**Al editar montos después, no:** cambiar el monto del primero no reescribe el segundo (queda pendiente o sobrante hasta que el cajero ajuste / blur con cadena de saldo).

**No “hereda” el % del primero:** cada medio aplica solo su `discount` sobre su base.

---

## 5. “Paga con” y el cálculo del %

Pregunta: ¿se usa “Paga con” para calcular descuento/recargo?

**No.**

```text
%  →  f(base = Monto a pagar / amount)
Paga con  →  solo efectivo, para vuelto / validar cobro
```

- En **tarjeta / transferencia / QR**: no hay “Paga con”; aportan su `adjusted` al total cobrado. En multi editan `Monto a cobrar` (ajustado → base inversa).
- En **efectivo multi**: “Paga con” default = ajustado de su base; si pone de más → vuelto. Editar cobrado ≤ ajustado cambia la base de ese efectivo solamente.
- En **efectivo único**: “Paga con” default = Total a cobrar (ajustado), igual que el monto de los demás medios; la base del método sigue siendo el Total venta.

El segundo método **no** recibe el “Paga con” del primero; al agregarlo solo se precarga el **faltante de base** en ese instante.

---

## 6. Flujo de pantalla (confirmación)

```text
Cart / impuestos locales
        │
        ▼
Total venta (arriba)
        │
        ├── 1 método  → ciclo una vez (base = Total venta)
        │                 + Agregar → Efectivo (si falta) o diálogo
        │
        └── N métodos → cada base independiente; ciclo por cada uno
                │         (nuevo = precarga faltante; sin redistribuir)
                ▼
        Total a cobrar = sum(adjusted)   ← resumen debajo de métodos
        Neto / Asignado / Pendiente / Vuelto
```

Logs: buscar `PaymentCycle:` en `AppLogger` (`source=` indica quién disparó el batch: `addPaymentMethod`, `updatePaymentCollectedAmount`, etc.).

---

## 7. Ticket e impuestos

El factor es siempre `Total a cobrar / Total venta` cuando el neto ≠ 0 (sirve para **descuento y recargo**):

```text
taxFactor = adjustedTotal / baseTotal
IVA' / IIBB' / percepciones / interno  × taxFactor
```

**Días habilitados:** default todos; lista vacía = nunca.

- Método **sin cuotas** (efectivo, transferencia, cuenta corriente, QR): los días siguen en el método (`payment_method_configs.discount_enabled_weekdays`).
- Método **con cuotas**: cada cuota tiene `discount_enabled_weekdays`. El % de esa cuota aplica solo esos días. El campo del método puede ir vacío o usarse como default de UI al crear una cuota; la fuente de verdad de tarjeta es la cuota.

Front: si `card_types` tiene cuotas → `installment.discount_enabled_weekdays`; si no → `payment_method.discount_enabled_weekdays`.

Persistencia:
- **PUT** `configuration/payment_methods/v2` → `discount`, `qr_type`, `discount_enabled_weekdays`: `[1,2,…,7]` + `card_types` (cuotas con sus días)
- **GET** mismo path → `discount`, `qr_type`, `discount_enabled_weekdays`: `[1,2,…,7]` (`DateTime.weekday`) + `card_types` con IDs y días por cuota
- UI diálogo: etiquetas de 3 letras y orden según locale del dispositivo (`DateFormat.E` / `firstDayOfWeekIndex`). Con cuotas, el selector de días va en cada cuota (no en el método).
- **GET/PUT** `configuration/payment_methods/v2` también lleva `discount_mode` (`footer` \| `itemInline` \| `itemLevel`) y `is_enabled` (boolean) por medio
- **GET** `payment_methods/` también devuelve `discount_mode` e `is_enabled` por medio; caja usa el modo para el ticket y oculta el medio si está deshabilitado o dado de baja (`deleted_at`)
- Cache local (SharedPreferences) espejo de **modo ticket**; cobro usa `%`, días y modo de `GET payment_methods/` (método o cuota)

`PaymentMethod.effectiveDiscount()`:
- fuente del %: `selectedInstallment.discount` si hay cuota elegida; si no, `discount` del medio
- días: si hay cuota elegida, `selectedInstallment.discountEnabledWeekdays`; si no, días del medio
- si el día de hoy (`DateTime.weekday`, 1=lun…7=dom) **no** está habilitado → `% = 0`
- si está habilitado → usa ese %

Débito/crédito con `card_types` en el catálogo: al elegir el medio el PDV pide **marca** y **cuotas**. Payload: `card_type`, `installments`, `discount` (= % efectivo). El ticket y la reimpresión muestran esa marca y cantidad de cuotas bajo el medio.

En **Configurar Métodos de Pago** se administran en memoria y se persisten al Guardar con `PUT configuration/payment_methods/v2`:
- `%` (`discount`) del medio: en la UI se elige **Descuento** o **Recargo** y se carga el porcentaje en positivo; al guardar se envía con signo (`>0` desc., `<0` recargo). Si el método tiene cuotas, esa sección se oculta y el % se carga en cada cuota.
- tarjetas y cuotas (el backend sincroniza altas/bajas) solo si el catálogo marca `is_card: "S"`; cada cuota usa el mismo selector de desc./recargo y su propio selector de días
- `is_enabled` con un switch en la tarjeta. Si el medio tiene `deleted_at`, se muestra gris como dado de baja y el switch no se puede cambiar.

Caja lee el catálogo sin IDs de tarjeta (`GET payment_methods/`), con `%`, `discount_mode` y `discount_enabled_weekdays` del método y de cada cuota. Tras Guardar, `PaymentMethodsBloc` recarga ese catálogo.

Así badge, Total a cobrar, ticket y payload (`paymentMethods[].details.discount`) quedan alineados con el día / cuota.

**Descuento y recargo** usan el modo de impresión (`PaymentAdjustmentDisplayMode`, campo `discount_mode`) configurable **por medio de pago** en **Configurar Métodos de Pago**. En multi-método **cada medio aplica su modo a la vez** (no se elige un solo ganador):

| Modo | Ítems | Líneas |
|------|--------|--------|
| **`itemLevel`** (default) | Precios **base** | Desc./Recargo de **ese** medio prorrateado **debajo de cada ítem** (no va al desglose del pie) |
| **`itemInline`** | Absorbe el delta de **ese** medio en el precio | Sin líneas extra de ese medio |
| **`footer`** | No toca precios de ítem | Solo línea al pie de **ese** medio (no se repite bajo “Métodos de pago”) |

Al pie, si hay medios `footer`, el **Subtotal** = `TOTAL − Σ deltas footer` (equivale a la suma de ítems con `itemLevel`/`itemInline` ya aplicados).

Ejemplo: efectivo `itemLevel` (−$2.222,22) + tarjeta `footer` (+$2.403,27) → ítems con descuento; Subtotal $36.021,78; Recargo TARJETA; TOTAL $38.425,05.

| Situación | Impuestos en PrintJob |
|-----------|------------------------|
| **Descuento neto** | Escalados a la baja |
| **Recargo neto** | Escalados al alza |
| **Sin ajuste** | Base |

Impuestos siempre × `adjusted/base` cuando hay neto ≠ 0, para alinear con el Total a cobrar.

Payload `POST tickets/`:

| Campo | Valor |
|-------|--------|
| `paymentMethods[].amount` | **Ajustado** (ya con %) |
| `paymentMethods[].details.discount` | % del medio (`>0` desc., `<0` recargo) |
| `paymentMethods[].details.discountMode` | `footer` \| `itemInline` \| `itemLevel` (preferencia del medio) |
| `paymentMethods[].details.card_type` | Marca (`visa`, …) si aplica |
| `paymentMethods[].details.installments` | Cuotas si aplica |
| `discount` (root) | **No se envía** (legacy solo al leer tickets viejos) |
| `total` | Suma a cobrar (ajustada) |
| `items[].originalUnitPrice` | Precio **base** del producto |
| `items[].unitPrice` | Precio **ajustado**: `base × (1 − discount%/100)` |
| `items[].print_price` | Precio de **impresión**: `unitPrice` si el modo es `itemInline`/`itemLevel`; `originalUnitPrice` si es `footer` |
| `items[].discount` | `netDiscountPercent = -neto/base×100` (% neto de la venta) |
| `items[].taxes` / `totalTax` IVA | Sobre la base × taxFactor. IIBB / percep. / interno ya vienen escalados del PrintJob. |

Cada envío guarda un dump local del JSON (y lo loguea en `ConfirmSale: ticket payload dump ok paths=...`):
- **Android:** `Android/data/<package>/files/ticket_payloads/` (Device File Explorer → `files/ticket_payloads`)
- **iOS/desktop:** documentos de la app / `ticket_payloads/` bajo cwd si escribible
- Ejemplo de forma: [`docs/examples/ticket_payload_example.json`](examples/ticket_payload_example.json)

---

## 8. Pantalla cliente (extra / LCD)

En **carrito** se muestra Total venta (`totalConIva`).

En **cobro** (`CustomerDisplayMode.payment`) el número grande es **Total a cobrar**
(`adjustedTotal` / `amountDue`), sincronizado desde `CheckoutConfirmationCubit`
vía `syncCustomerDisplayPayment`. Debajo del QR se muestra el monto del cobro QR
(`qrAmount`, puede ser parcial).

`CustomerDisplayPaymentTotalsBridge` conserva el ajuste cuando el sync de QR (MP/PVS)
vuelve a empujar el snapshot sin pasar por el cubit.

### Reimpresión (reportes / preview)

Al leer el ticket (`InvoicePayload` → `CompletedOrder`):

- `% neto` (`discount` root legacy o `items[].discount`) + `total` → `baseTotal` / `paymentAdjustmentNet`
- `paymentMethods[].details.discountMode` → `paymentAdjustmentDisplayMode`
- `items[].originalUnitPrice` → precio de producto para el template (base)

La preview arma el `PrintJob` con esos campos para imprimir igual que la primera vez
(`footer` / `itemInline` / `itemLevel`).

---

## 9. Respuestas rápidas

1. **¿Monto a pagar sale de Total venta o Total a cobrar?**  
   De **Total venta** (bases). El badge muestra el paso a ajustado.

2. **¿Paga con alimenta el %?**  
   **No.** Solo el vuelto / cobro en efectivo.

3. **¿Multi: el segundo usa el saldo del primero?**  
   Al **agregar**, se precarga el faltante de venta. Después **no** se autodistribuye: editar uno no mueve al otro (queda Pendiente si no cierran).

4. **¿Efectivo multi trata el descuento como vuelto?**  
   **No.** En multi, Paga con preset = porción ajustada; el descuento no es cambio.

# necro-go-cost

Restaura el costo acumulado de la sesión en el panel lateral para cuentas
OpenCode Go (plan plano).

## Síntoma

Con `opencode-go/*`, el sidebar muestra `Context` con tokens y cache, pero la
línea de costo nunca aparece o queda en `$0.00` en toda la conversación. Las
sesiones históricas (antes de la actualización del servicio) sí tienen costo.

## Causa raíz

Desde OpenCode 2.2.0 el costo que informa el proveedor es autoritativo y un
cero reportado es definitivo:

- `packages/core/src/session/usage.ts`: "What an endpoint says it charged beats
  the catalog... A reported zero is authoritative."
- `QX(usage, model.cost)` usa `usage.cost` cuando existe y sólo cae al precio
  del catálogo cuando el campo está ausente.

El gateway de OpenCode Go responde con:

```json
"usage": {
  "cost": 0,
  "opencode": {
    "billing_source": "go",
    "list_cost": 0.0024813,
    "allowance": 0.00148878
  }
}
```

`cost` es 0 porque el consumo se descuenta del plan, no del saldo. El precio
real de lista está en `opencode.list_cost` y lo consumido del plan en
`opencode.allowance`. OpenCode no lee ninguno de los dos, por eso el sidebar
queda en cero.

Referencias upstream: #58562 (cambio), #59861, #61712, #59653, #53044.

## Qué hace el plugin

Hook `http.response` del servidor, limitado a `providerID: "opencode-go"`.
Cuando la respuesta trae `usage.cost <= 0` y `usage.opencode.list_cost > 0`,
reescribe `usage.cost` con ese valor. Soporta respuestas SSE (streaming) y JSON,
tanto de Chat Completions (`usage` de primer nivel) como de la Responses API
(`response.usage` en eventos `response.completed`). No toca respuestas con
costo positivo.

Nota: el transporte WebSocket no pasa por `http.response`; el módulo de Nix
fuerza `providers.opencode-go.settings.transport = "http"` para que el hook
vea todas las respuestas.

Resultado: vuelve el `$X spent` que se veía antes de 2.2.0, calculado con el
precio de lista real del gateway (incluye multiplicadores de hora pico y
contexto largo).

## Opciones

```jsonc
{
  "plugins": [
    {
      "package": "/ruta/al/plugin",
      "options": { "mode": "list" } // o "allowance"
    }
  ]
}
```

- `list` (default): dólares a precio de lista, comparable con otros proveedores.
- `allowance`: dólares descontados del límite mensual del plan Go.

## Verificación

```bash
opencode --standalone run -m opencode-go/deepseek-v4.1-flash "Reply with exactly: ok"
opencode api get /api/session | perl -MJSON::PP -e '...'  # ver cost > 0
```

El costo de cada mensaje debe ser
`(input*price_in + (output+reasoning)*price_out + cache_read*price_cache_read) / 1e6`,
igual que `opencode.list_cost`.

## Limitaciones

- Es una estimación de visualización: el monto real facturado sigue siendo 0
  dentro del plan.
- Si OpenCode cambia el contrato del hook `http.response` o del campo
  `opencode.list_cost`, hay que ajustar el plugin.
- Al reiniciar el servicio, las sesiones viejas conservan su costo 0; sólo los
  mensajes nuevos se calculan.

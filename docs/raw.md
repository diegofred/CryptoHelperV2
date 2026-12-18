# Buda Arbitrage Monitor — Rails PoC

> Technical specification v1.0 · Simulation only · Ruby on Rails

Vamos a definir el PoC como una plataforma de análisis de oportunidades de arbitraje, inicialmente conectada a Buda.com, pero diseñada desde el comienzo para soportar múltiples exchanges.

Las decisiones funcionales quedan establecidas:

| Decisión | Selección |
| --- | --- |
| Estrategias | Arbitraje triangular + diferencias entre mercados |
| Monedas | Todos los mercados disponibles |
| Objetivo | Monitoreo + simulación |
| Ingesta | Híbrida: REST + WebSockets |
| Ejecución real | No habilitada |
| Exchange inicial | Buda.com |
| Persistencia | PostgreSQL |

## 1. Visión del producto

El sistema tendrá tres responsabilidades principales:

1. **Market Intelligence**: conocer el estado actual de los mercados, sus precios, liquidez y spreads.
2. **Arbitrage Detection**: detectar oportunidades potenciales entre mercados y dentro de un mismo exchange.
3. **Trading Simulation**: simular cuánto dinero se podría ganar o perder considerando capital, comisiones, liquidez y slippage.

Una decisión arquitectónica importante: el motor de arbitraje será independiente del proveedor de datos. Buda será nuestro primer adapter, no una dependencia del dominio.

## 2. Alcance funcional

### Market Intelligence (Core)

- Sincronización de mercados.
- Tickers y order books.
- Bid / Ask / Spread.
- Histórico de cotizaciones.
- Indicadores de liquidez.
- Estado y antigüedad de los datos.

### Arbitrage Detection (Core)

- Triangular arbitrage.
- Cross-market arbitrage.
- Detección de ciclos.
- Cálculo de rentabilidad.
- Detección de oportunidades expiradas.
- Filtros de rentabilidad mínima.

### Trading Simulation (Core)

- Capital configurable.
- Simulación de órdenes.
- Consumo de niveles del order book.
- Fees y slippage.
- Ganancia neta.
- Comparación estimado vs. simulado.

### Monitoring & Notifications (Complementario)

- Dashboard.
- Histórico de oportunidades.
- Gráficos de rentabilidad.
- Alertas configurables.
- Salud de las conexiones.

## 3. Estrategias de arbitraje

Hay una distinción técnica importante para implementar correctamente ambas estrategias.

### 3.1 Triangular arbitrage

Se buscan ciclos de tres monedas. El sistema calcula el resultado de convertir una cantidad inicial de A a través de los tres mercados. Por ejemplo, si el ciclo existe:

El cálculo debe contemplar:

- Precio Ask al comprar.
- Precio Bid al vender.
- Taker fee en cada operación.
- Profundidad del order book.
- Cantidad mínima y precisión permitida.
- Capital disponible para cada tramo.

La oportunidad solamente se considera rentable cuando el monto final es superior al inicial después de todos los costos.

### 3.2 Cross-market arbitrage

Aquí compararemos dos rutas de conversión para un mismo activo.

Ejemplo conceptual:

| Market | Par |
| --- | --- |
| Market A | BTC / ARS |
| Market B | BTC / USDT |
| Market C | USDT / ARS |

Podemos comparar el costo de comprar BTC directamente con ARS frente al costo de obtenerlo mediante USDT.

Para evitar duplicar la lógica, internamente representaría ambas estrategias como rutas dentro de un grafo de conversión.

> **Importante**: cross-market no significa necesariamente que exista una oportunidad ejecutable. Si una ruta requiere mover fondos entre cuentas o exchanges, los costos, tiempos de transferencia y riesgos operativos deben contemplarse. En el PoC inicial, las oportunidades entre mercados estarán limitadas a rutas ejecutables con los balances disponibles en el mismo entorno de fondos.

## 4. Integración técnica con Buda

He contrastado la propuesta con la documentación de la API de Buda. Hay algunos detalles que conviene incorporar desde el diseño inicial.

Documentación oficial: [Buda API Docs](https://api.buda.com/#la-api-de-buda-com).

### 4.1 REST API — Bootstrap y recuperación

| Endpoint | Uso |
| --- | --- |
| `GET /api/v2/markets` | Obtener todos los mercados y sus configuraciones. |
| `GET /api/v2/tickers` | Obtener cotizaciones generales. |
| `GET /api/v2/markets/:id/ticker` | Consultar un ticker individual. |
| `GET /api/v2/markets/:id/order_book` | Obtener el order book completo. |
| `POST /api/v2/markets/:id/quotations` | Consultar cotizaciones estimadas según el tamaño de una operación. |

La última API es especialmente interesante: permite contrastar nuestro simulador local con una cotización calculada por Buda a partir de su libro de órdenes. No debe confundirse con una ejecución garantizada.

### 4.2 WebSockets — Actualización en tiempo real

Endpoint:

```text
wss://realtime.buda.com/sub?channel=book%40btcclp
```

Canal:

```text
book@btcclp
```

Eventos relevantes:

- `book-sync`: snapshot completo del libro.
- `book-changed`: modificación de un nivel de precio.

Buda envía un snapshot completo cada cinco minutos para ayudar a mantener sincronizado el order book. Por eso el consumidor deberá poder reconstruir el libro aplicando los cambios y recuperarse ante desconexiones.

### 4.3 Estrategia híbrida

Implementaría el siguiente mecanismo:

1. REST obtiene mercados y configuración inicial.
2. REST obtiene un snapshot inicial de cada order book.
3. WebSocket mantiene actualizados los libros.
4. El sistema persiste snapshots periódicos.
5. Ante desconexión, invalida los datos afectados y vuelve a sincronizar mediante REST.
6. El motor de arbitraje procesa solamente libros sincronizados y vigentes.

No ejecutaría el análisis sobre un order book incompleto o desactualizado.

## 5. Arquitectura de aplicación

Propongo un monolito modular Rails con tres áreas bien separadas:

**Presentation Layer** — Rails Controllers · Views · Hotwire · Stimulus

**Domain Layer**

| Dominio | Responsabilidad |
| --- | --- |
| Market Domain | Markets, books, prices |
| Arbitrage Domain | Graphs, routes, cycles |
| Simulation Domain | Orders, fees, slippage |
| Monitoring Domain | Metrics, history, alerts |

**Infrastructure Layer** — Buda REST · Buda WebSocket · PostgreSQL · Solid Queue

### Decisión importante: separar el WebSocket del ciclo de vida de Rails

No pondría un WebSocket de larga duración dentro de un controller ni dentro de un job que pueda finalizar.

Tendremos dos procesos:

- `web`: aplicación Rails.
- `market_data`: consumidor WebSocket de Buda, con reconexión y sincronización.

Solid Queue manejará tareas periódicas, como sincronizar mercados, generar snapshots y ejecutar análisis programados.

El consumidor publicará el estado normalizado de los order books en PostgreSQL. Así el dashboard y el motor de arbitraje no dependerán de la memoria del proceso WebSocket.

Para la primera versión no necesitamos Redis.

## 6. Especificación funcional y técnica

Este es el documento base que utilizaría como `poc.md`.

## 7. Estructura inicial del repositorio

Para el proyecto real, usaría esta organización. No crearía una arquitectura excesivamente abstracta, pero sí dejaría límites claros entre los componentes.

```text
buda-arbitrage/
│
├── app/
│   ├── controllers/
│   │   ├── dashboard_controller.rb
│   │   ├── markets_controller.rb
│   │   ├── opportunities_controller.rb
│   │   └── simulations_controller.rb
│   │
│   ├── models/
│   │   ├── exchange.rb
│   │   ├── market.rb
│   │   ├── market_snapshot.rb
│   │   ├── order_book_snapshot.rb
│   │   ├── arbitrage_opportunity.rb
│   │   └── arbitrage_simulation.rb
│   │
│   ├── services/
│   │   ├── exchanges/
│   │   │   ├── base_adapter.rb
│   │   │   └── buda/
│   │   │       ├── client.rb
│   │   │       ├── markets.rb
│   │   │       ├── tickers.rb
│   │   │       ├── order_book.rb
│   │   │       ├── websocket_client.rb
│   │   │       └── normalizer.rb
│   │   │
│   │   ├── market_data/
│   │   │   ├── collector.rb
│   │   │   ├── synchronizer.rb
│   │   │   ├── order_book_manager.rb
│   │   │   └── freshness_validator.rb
│   │   │
│   │   ├── arbitrage/
│   │   │   ├── graph_builder.rb
│   │   │   ├── cycle_finder.rb
│   │   │   ├── opportunity_detector.rb
│   │   │   ├── profitability_calculator.rb
│   │   │   └── order_book_simulator.rb
│   │   │
│   │   └── simulations/
│   │       ├── create.rb
│   │       ├── runner.rb
│   │       └── report_builder.rb
│   │
│   ├── jobs/
│   │   ├── sync_markets_job.rb
│   │   ├── collect_tickers_job.rb
│   │   ├── persist_market_snapshot_job.rb
│   │   ├── detect_arbitrage_opportunities_job.rb
│   │   └── expire_opportunities_job.rb
│   │
│   ├── views/
│   │   ├── dashboard/
│   │   ├── markets/
│   │   ├── opportunities/
│   │   └── simulations/
│   │
│   └── javascript/
│       └── controllers/
│           ├── market_chart_controller.js
│           └── simulation_controller.js
│
├── config/
│   ├── routes.rb
│   ├── database.yml
│   └── recurring.yml
│
├── db/
│   ├── migrate/
│   └── seeds.rb
│
├── docs/
│   ├── POC_SPECIFICATION.md
│   ├── ARCHITECTURE.md
│   ├── ARBITRAGE_ALGORITHMS.md
│   └── BUDA_API_INTEGRATION.md
│
├── test/
│   ├── services/
│   │   ├── arbitrage/
│   │   └── market_data/
│   ├── integration/
│   ├── fixtures/
│   └── jobs/
│
├── bin/
│   └── market_data
│
├── .env.example
├── Gemfile
└── README.md
```

### Una consideración sobre el almacenamiento de order books

No guardaría cada evento `book-changed` como una fila en PostgreSQL.

Implementaría tres niveles:

- **Estado actual**: un registro por mercado con el libro normalizado actual.
- **Snapshots históricos**: registros periódicos en JSONB.
- **Eventos**: logs técnicos para diagnosticar desconexiones y errores.

Esto evita que el volumen de datos crezca innecesariamente.

## 8. Configuración inicial del proyecto

Partiría de Rails 8 y PostgreSQL.

```bash
rails new buda-arbitrage \
  --database=postgresql \
  --javascript=esbuild \
  --css=tailwind

cd buda-arbitrage
```

Dependencias iniciales sugeridas:

```ruby
# Gemfile

gem "faraday"
gem "websocket-client-simple"
gem "solid_queue"
gem "solid_cache"
```

Para testing utilizaría Minitest inicialmente, que viene integrado con Rails. No agregaría dependencias hasta que sean necesarias.

Crear los primeros modelos:

```bash
bin/rails generate model Exchange \
  name:string slug:string active:boolean

bin/rails generate model Market \
  exchange:references \
  market_id:string \
  base_currency:string \
  quote_currency:string \
  maker_fee:decimal \
  taker_fee:decimal \
  minimum_order_amount:decimal \
  active:boolean

bin/rails generate model MarketSnapshot \
  market:references \
  best_bid:decimal \
  best_ask:decimal \
  last_price:decimal \
  volume:decimal \
  captured_at:datetime

bin/rails generate model OrderBookSnapshot \
  market:references \
  bids:jsonb \
  asks:jsonb \
  captured_at:datetime \
  synchronized:boolean

bin/rails generate model ArbitrageOpportunity \
  exchange:references \
  strategy:string \
  cycle:jsonb \
  initial_currency:string \
  initial_amount:decimal \
  final_amount:decimal \
  gross_profit:decimal \
  total_fees:decimal \
  estimated_slippage:decimal \
  net_profit:decimal \
  net_roi:decimal \
  status:string \
  detected_at:datetime

bin/rails generate model ArbitrageSimulation \
  arbitrage_opportunity:references \
  initial_currency:string \
  initial_amount:decimal \
  final_amount:decimal \
  net_profit:decimal \
  net_roi:decimal \
  execution_details:jsonb \
  market_data_timestamp:datetime \
  status:string

bin/rails db:create db:migrate
```

Son esqueletos iniciales: agregaría índices, precisión decimal explícita, restricciones y validaciones antes de ejecutar las migraciones en una versión compartida.

## 9. Orden recomendado de desarrollo

No empezaría implementando el algoritmo de arbitraje.

Primero validaría que podemos obtener correctamente todos los mercados y reconstruir sus order books.

## 10. Decisiones que dejaría para después

Para evitar ampliar demasiado el alcance, excluiría inicialmente:

- Trading automático.
- Gestión de retiros y depósitos.
- Integración de múltiples exchanges.
- Machine learning para predicción de precios.
- Estrategias de market making.
- Optimización de estrategias con backtesting avanzado.

Una vez validado el motor de arbitraje, podremos evaluar estas funcionalidades.

## 11. Mi recomendación de implementación

Hay tres componentes que considero especialmente importantes:

1. **OrderBookManager**: debe mantener un estado consistente del libro y gestionar la recuperación de WebSockets.
2. **Arbitrage::GraphBuilder**: debe representar todas las rutas de conversión disponibles, sin depender de Buda.
3. **Arbitrage::OrderBookSimulator**: debe calcular cuánto se puede comprar o vender realmente, recorriendo los niveles de profundidad.

Si estos tres componentes están bien diseñados, el resto de la aplicación será considerablemente más sencillo de evolucionar.

## 12. Tres decisiones de diseño que quiero destacar

Antes de pasar a escribir código, haría tres ajustes importantes respecto de una implementación Rails convencional.

**A. No confundir oportunidades detectadas con oportunidades ejecutables.**

El motor puede encontrar un ciclo matemáticamente rentable, pero eso no implica que tengamos suficiente liquidez para recorrerlo. Guardaría ambos conceptos por separado.

**B. Simular el consumo completo del order book.**

No basta con multiplicar tres precios. Cada operación debe consumir los niveles disponibles y calcular el precio promedio efectivo.

**C. No mezclar frecuencia de actualización con frecuencia de análisis.**

Los WebSockets pueden actualizar continuamente los libros, mientras que el motor puede agrupar cambios y analizar los mercados afectados. Así evitamos recalcular todos los ciclos ante cada pequeño evento.

## 13. Próximo paso: construir el proyecto

Yo empezaría por generar el esqueleto funcional del repositorio, con una primera entrega ejecutable que tenga:

- Rails + PostgreSQL.
- Modelo Exchange y Market.
- Buda REST Client.
- Sincronización de mercados.
- Market Monitor.
- Fixtures y tests.

Después implementamos WebSockets y el motor de arbitraje sobre datos reales.

Una última decisión de producto: para la primera versión, utilizaría Buda como único exchange, pero permitiría configurar múltiples monedas de capital inicial (por ejemplo, CLP, COP o ARS si están disponibles). No asumiría que todas las monedas tienen mercados activos: el sistema debe descubrirlos dinámicamente.

Así evitamos acoplar el algoritmo a una moneda específica y dejamos preparado el camino para incorporar otros exchanges.

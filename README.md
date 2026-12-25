# GateKeeper

**A self-built, multi-tenant API gateway on Spring Boot microservices — dynamic routing, rate limiting and asynchronous analytics.**

![Java](https://img.shields.io/badge/Java-17-orange)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.1-brightgreen)
![MySQL](https://img.shields.io/badge/MySQL-config-blue)
![Flyway](https://img.shields.io/badge/Flyway-migrations-red)
![MongoDB](https://img.shields.io/badge/MongoDB-analytics-green)
![Redis](https://img.shields.io/badge/Redis-rate%20limiting-red)
![Kafka](https://img.shields.io/badge/Kafka-events-black)

GateKeeper sits in front of backend services. Every client request passes through the gateway, which checks it
against its route's policies and forwards it to the target service. Several organizations (tenants) share one
installation, each managing its own routes under its own path prefix, e.g. `/foodfast/orders/**`. Routes reach the
gateway at runtime without a restart, and every request is recorded asynchronously for analytics.

> **Status:** in development, currently at lecture 4. The design below is the target; the [Features](#features)
> table shows what's built.

## Architecture

![GateKeeper architecture](docs/architecture.png)

| Service | Port | Role | Responsibility | Data store |
|---|---|---|---|---|
| **Smart Gateway** | 8080 | Data plane | Single entry point: route matching, policies, proxying | Redis |
| **API Management** | 8081 | Control plane | Organizations, management users, routes and policies; versions and audit records | MySQL |
| **Analytics** | 8082 | Reporting | Consumes access events and serves API-usage statistics | MongoDB |

Kafka carries two event streams: `gateway-access-events` (gateway → analytics) and `gateway-configuration-events`
(API Management → gateway). Each service owns its data store; no service touches another's.

## Features

| | Feature |
|---|---|
| 🚧 | Dynamic API routing — API Management stores routes and serves the active ones; the gateway doesn't load them yet |
| ⏳ | Reverse proxying |
| 🚧 | Authentication and route-level authorization — API Management login issues role-based JWTs |
| ⏳ | Redis-based rate limiting |
| ⏳ | Correlation IDs across services |
| ⏳ | Route-level timeouts |
| ⏳ | Idempotent `POST` request processing |
| ⏳ | Request path and header transformation |
| ⏳ | Asynchronous access-event publishing through Kafka |
| ✅ | MySQL for structured configuration data — organizations, routes, versions and audit records; schema managed by Flyway |
| ⏳ | MongoDB for high-volume, flexible analytics events |
| ⏳ | Filters and interceptors |
| ⏳ | Global exception handling |
| 🚧 | AOP-based administrative auditing — organization and route changes are recorded with actor, action, duration and correlation ID; not AOP yet |
| ⏳ | Separation of the request-processing path from background processing |

✅ done · 🚧 in progress · ⏳ planned

## Design decisions

- **Control plane and data plane are separate services.** API Management decides what should happen; the gateway
  makes it happen. If API Management goes down, the gateway keeps serving the routes it already has.
- **Routes live in the gateway's memory.** Routing a request needs no database or service call. The gateway never
  reads MySQL; it loads routes from API Management at startup and on change.
- **Events signal, the gateway fetches.** On a route change, API Management publishes `ROUTE_CONFIGURATION_CHANGED`;
  the gateway then fetches the latest configuration from API Management. Duplicate or out-of-order events can't leave
  it with a stale route.
- **Tenant identity is explicit.** A route is identified by organization + route id, so two tenants can both have an
  `orders` route. Each organization has one tenant admin, who can only manage that organization's routes.
- **Management users are not customers.** Platform and tenant admins log into GateKeeper; a tenant's own customers
  never do, and their requests carry the tenant's credentials, not GateKeeper's.
- **History outlives the live route.** Every route change is saved as a new configuration version, and the history
  survives the route's deletion. Versions record *what* the configuration was; audit records record *who* changed it.
- **Analytics never slows a request.** The gateway publishes access events to Kafka without waiting for them to be
  stored.
- **Fail closed.** If Redis is unavailable, routes that need a Redis-backed policy are refused rather than let
  through unchecked.

**Out of scope:** service discovery and load balancing, circuit breakers and retries, response caching, body
transformation, WebSocket/gRPC/GraphQL, file streaming, TLS termination, API keys and billing.

## Getting started

**Prerequisites:** JDK 17+ · MySQL (for API Management)

1. Create the API Management database. Flyway creates the tables and seed data on first start.
   ```sql
   CREATE DATABASE gatekeeper_management;
   ```
   Connection settings are in `api-management-service/src/main/resources/application.properties`
   (default `root` / `password` on `localhost:3306`).
2. Start each service from its own folder:
   ```bash
   ./mvnw spring-boot:run        # Windows: .\mvnw spring-boot:run
   ```
3. Check it's up. The gateway and analytics answer with the service and its status:
   ```bash
   curl http://localhost:8080/health
   ```
   ```json
   {
     "serviceName": "Smart Gateway Service",
     "serviceDescription": "Custom API gateway for routing, security and traffic management",
     "appStatus": "UP"
   }
   ```
   API Management also reports its database connection and the time of the check:
   ```bash
   curl http://localhost:8081/health
   ```
   ```json
   {
     "serviceName": "API Management Service",
     "serviceDescription": "Management Service for users, routes and gateway policies",
     "serviceStatus": "Up",
     "dbStatus": "UP",
     "timestamp": "2026-12-05T21:40:12.345"
   }
   ```
4. Log in to API Management with a seeded demo account (`platform-admin` / `platform-admin123`, or
   `gateway-service` / `gateway-service123`):
   ```bash
   curl -X POST http://localhost:8081/api/auth/login \
        -H "Content-Type: application/json" \
        -d '{"username": "platform-admin", "password": "platform-admin123"}'
   ```
   ```json
   {
     "token": "eyJhbGciOiJIUzI1NiJ9...",
     "tokenType": "Bearer",
     "expiresInSeconds": 3600,
     "role": "PLATFORM_ADMIN",
     "organizationId": null
   }
   ```
   Send the token as `Authorization: Bearer <token>`. `/api/platform/**`, `/api/tenant/**` and `/api/gateway/**`
   each require the matching role.
5. As the platform admin, onboard an organization: create it, give it a tenant admin, then activate it. The tenant
   admin can log in only once the organization is `ACTIVE`.
   ```bash
   # with -H "Authorization: Bearer <token>" -H "Content-Type: application/json" on each call
   POST  /api/platform/organizations                      {"name": "FoodFast", "slug": "foodfast"}
   POST  /api/platform/organizations/1/tenant-admin       {"username": "foodfast-admin", "password": "foodfast123"}
   PATCH /api/platform/organizations/1/status             {"status": "ACTIVE"}
   ```
   The same path also lists, reads, updates and soft-deletes organizations, and reads, updates and deletes their
   tenant admin.
6. Log in as the tenant admin (`foodfast-admin` / `foodfast123`). Its token carries the organization id, so tenant
   endpoints only ever act on that organization:
   ```bash
   GET /api/tenant/organization                           # own organization
   PUT /api/tenant/organization                           {"name": "FoodFast Express"}   # rename; slug and status stay platform-controlled
   ```
7. Configure a route. The path must start with the organization's slug:
   ```bash
   POST /api/tenant/routes
   ```
   ```json
   {
     "routeId": "orders",
     "name": "FoodFast Orders",
     "pathPattern": "/foodfast/orders/**",
     "targetBaseUrl": "http://localhost:8093",
     "targetPathPrefix": "/orders",
     "allowedMethods": ["GET", "POST"],
     "requestsPerMinute": 100,
     "responseTimeoutMs": 3000,
     "idempotencyEnabled": true,
     "active": true,
     "headerRules": [
       { "direction": "REQUEST", "action": "ADD", "headerName": "X-Tenant-ID", "headerValue": "foodfast" }
     ]
   }
   ```
   Every change to a route saves a new version. Read them at `GET /api/tenant/route-versions/orders`, and the
   organization's audit trail at `GET /api/tenant/audit-records`. The gateway account reads all active routes of
   active organizations at `GET /api/gateway/routes`.

**Admin UI:** API Management also serves a browser UI at `http://localhost:8081/` for platform and tenant admins. It
covers organizations, routes, version history and audit records. For now, a new organization's first tenant admin has
to be created through the API (step 5).

## Tech stack

Java 17 · Spring Boot 4.1 (Web MVC, Security / OAuth2 Resource Server, Data JPA, Data MongoDB, Data Redis, Kafka) ·
MySQL · Flyway · MongoDB · Redis · Apache Kafka · Maven · Lombok

## Project structure

```
GateKeeper/
├── smart-gateway-service/     # dev.gatekeeper.gateway
├── api-management-service/    # dev.gatekeeper.management
│   └── src/main/resources/db/migration/   # Flyway migrations (V1 schema, V2 roles, V3 platform accounts)
└── analytics-service/         # dev.gatekeeper.analytics
```

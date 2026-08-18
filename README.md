# Ride Booking Platform

A distributed ride-booking system built as four independent Spring Boot microservices communicating over Kafka and REST — modeled after real-world ride-hailing platforms like Uber/Ola.

## Architecture

Four services, each with its own database, communicating only through defined contracts (Kafka events for workflow handoffs, REST for synchronous lookups):

| Service | Responsibility | Repo |
|---|---|---|
| **Ride Service** | Owns the ride lifecycle end-to-end | [ride-booking-service](https://github.com/Ish1805/ride-booking-service) |
| **Driver Service** | Driver availability, ride offers, accept/reject | [driver-service](https://github.com/Ish1805/driver-service) |
| **User Service** | Rider/driver accounts, auth (JWT + BCrypt) | [user-service](https://github.com/Ish1805/user-service) |
| **Payment Service** | Mocked payment processing | [payment-service](https://github.com/Ish1805/payment-service) |

### Flow
1. Rider requests a ride → Ride Service publishes `ride-requested`
2. Driver Service consumes it, offers the ride to an available driver
3. Driver accepts/rejects via REST → Driver Service publishes `ride-response`
   - Rejected → Driver Service automatically retries with the next available driver
   - Accepted → Ride Service updates status to `DRIVER_ASSIGNED`
4. Rider triggers payment → Ride Service calls Payment Service synchronously
   (wrapped in Resilience4j retry + circuit breaker) → ride marked `COMPLETED` on success

### Design decisions worth noting
- **Dedicated event DTOs, never raw JPA entities, over Kafka** — keeps services decoupled from each other's internal database models
- **Non-blocking Kafka retries** (`@RetryableTopic`, exponential backoff) for message-level failures, **Resilience4j** (`@Retry` + `@CircuitBreaker`) reserved for synchronous REST calls between services — each tool used where it's actually the right fit
- **Mocked payment processing has a genuine ~20% random failure rate** (not always-success), so the resilience code is demonstrably exercised, not just present but untested

## Tech Stack
Java 17, Spring Boot 3.2.5, Spring Kafka, Spring Data JPA, H2, Resilience4j, JWT, Docker Compose

## Running locally

**Prerequisites:** JDK 17, Docker Desktop, Maven (or use the included `mvnw`)

1. Clone all four service repos as sibling folders alongside this one
2. Start Kafka:
   ```
   docker-compose up -d
   ```
3. Run `start-all.bat` (Windows) to boot the H2 database server and all four services, or start each manually:
   ```
   cd ride-booking-service && mvnw spring-boot:run
   cd driver-service && mvnw spring-boot:run
   cd user-service && mvnw spring-boot:run
   cd payment-service && mvnw spring-boot:run
   ```

## API quick reference

| Method | Endpoint | Service | Description |
|---|---|---|---|
| POST | `/users/signup` | User (8083) | Register as rider or driver |
| POST | `/users/login` | User (8083) | Get a JWT |
| POST | `/rides/book` | Ride (8080) | Request a ride |
| GET | `/rides/{id}` | Ride (8080) | Get ride status |
| POST | `/rides/{id}/payment` | Ride (8080) | Trigger payment for a ride |
| POST | `/drivers` | Driver (8081) | Register a driver |
| POST | `/drivers/offers/{id}/respond?accept=true` | Driver (8081) | Accept/reject a ride offer |
| POST | `/payments` | Payment (8084) | (Internal — called by Ride Service) |

## What's left / roadmap
- API Gateway + service discovery (Eureka)
- JWT validation enforced across services (currently issued but not yet checked on protected endpoints)
- Integration tests with embedded Kafka
- Containerize the 4 services themselves (currently only Kafka runs in Docker)

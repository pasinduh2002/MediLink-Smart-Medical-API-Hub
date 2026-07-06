# MediLink - Smart Medical API Hub

[![Language: Ballerina](https://img.shields.io/badge/Language-Ballerina-green.svg)](https://ballerina.io/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Standards: FHIR HL7](https://img.shields.io/badge/Standards-FHIR%20HL7-blue.svg)](https://hl7.org/fhir/)
[![Security: JWT & Rate Limited](https://img.shields.io/badge/Security-JWT%20%26%20Rate%20Limited-red.svg)]()

MediLink is a cloud-native, orchestrator-based healthcare integration platform built with Ballerina and TypeScript. It acts as a centralized API gateway and integration hub that connects patients, diagnostic laboratories, and pharmacies. The hub ensures critical medical records flow securely and interoperably across modern, decentralized healthcare systems using **HL7 FHIR standards**.

---

## 🏗️ System Architecture

MediLink follows an **API Gateway & Microservice Orchestration** design pattern. The central gateway coordinates requests, validates tokens, enforces rate limits, aggregates data, and translates internal system schemas.

```mermaid
graph TD
    Client[Web Dashboard / Client Application] -->|1. Request with Bearer JWT| Gateway[Central Gateway - Port 9090]
    
    subgraph Security & Policy Enforcement
        Gateway -->|Verify JWT| Auth[JWT Authenticator Interceptor]
        Gateway -->|Check Client IP| RateLimiter[Rate Limiter Interceptor - Max 15 req/min]
    	Auth -->|Success| Orchestrator[Orchestration Engine]
    end

    subgraph Internal Microservices
        Orchestrator -->|2a. GET /patients| PatientService[Patient Microservice - Port 9091]
        Orchestrator -->|2b. GET /labs| LabService[Lab Microservice - Port 9092]
        Orchestrator -->|2c. GET /pharmacy| PharmacyService[Pharmacy Microservice - Port 9093]
    end

    subgraph Data Store Layer
        PatientService -->|FHIR JSON| DB[(JSON Database - data.json)]
        LabService -->|FHIR JSON| DB
        PharmacyService -->|FHIR JSON| DB
    end

    Orchestrator -->|3. Aggregate & Return Payload| Client
```

---

## ⚕️ Healthcare Interoperability: HL7 FHIR Standard

Fragmented legacy databases are a major blocker in healthcare. MediLink standardizes all data exchange payloads using **HL7 FHIR (Fast Healthcare Interoperability Resources)** JSON structures.

- **Patient Records (`/api/v1/hub/patients`)**: Aligned with the **FHIR Patient** resource type, capturing official names, active statuses, genders, and birth dates.
- **Diagnostics (`/api/v1/hub/labs`)**: Aligned with the **FHIR DiagnosticReport** resource type, containing LOINC test codes, reference subjects, collection timestamps, and clinician summaries.
- **Prescriptions (`/api/v1/hub/pharmacy`)**: Aligned with the **FHIR MedicationRequest** resource type, using RxNorm codes for medicines, order intents, and precise stock/dispense counts.

---

## 🔐 Built-in Cloud-Native Security

1. **Simulated JWT Authentication Interceptor**:
   - Access to `/api/v1/hub/*` requires a Bearer JWT Token in the request headers (`Authorization: Bearer medilink-jwt-token-example-12345`).
   - Returns `401 Unauthorized` for missing headers, and `403 Forbidden` for invalid tokens.
2. **Adaptive Rate Limiting Interceptor**:
   - Limits clients to **15 requests per minute** per remote IP address to defend against DDoS attacks.
   - Resets count automatically every 60 seconds using a thread-safe window accumulator.
   - Returns a descriptive `429 Too Many Requests` error when the rate limit is exceeded.
3. **API Versioning**:
   - API endpoints are version-controlled (`/api/v1/...`) to avoid breaking integrations with external hospital registries.

---

## 📂 Project Structure

```text
MediLink-Smart-Medical-API-Hub/
├── ballerina/
│   ├── Ballerina.toml         # Package definition
│   ├── Dockerfile             # Multi-stage optimized JRE Docker build
│   ├── main.bal               # API Gateway Hub (Port 9090)
│   ├── patient_service.bal    # Patient microservice (Port 9091)
│   ├── lab_service.bal        # Diagnostics microservice (Port 9092)
│   ├── pharmacy_service.bal   # Pharmacy microservice (Port 9093)
│   ├── data.json              # Central FHIR JSON database file
│   ├── modules/
│   │   ├── database/
│   │   │   └── database.bal   # Database connector & accessor methods
│   │   └── utils/
│   │       └── logger.bal     # Shared logging utility
│   └── tests/
│       └── main_test.bal      # Integration testing suite (bal test)
├── frontend/
│   ├── index.html             # Operations Cockpit with security toggles
│   ├── tsconfig.json          # TypeScript config
│   ├── styles.css             # Glassmorphic premium CSS dashboard styles
│   └── src/
│       └── main.ts            # Frontend TS orchestration & Fetch engine
├── scripts/
│   └── run-local.ps1          # Powershell setup assistant
├── README.md
└── LICENSE
```

---

## 🚀 Getting Started

### Prerequisites

- [Node.js](https://nodejs.org/) & `npm` (for frontend UI)
- [Ballerina](https://ballerina.io/) (v2201.8.0+ for running locally)
- [Docker](https://www.docker.com/) (optional, for containerization)

### Local Development Setup

1. **Clone the repository**:
   ```bash
   git clone https://github.com/PasinduW-sketch/MediLink-Smart-Medical-API-Hub
   cd MediLink-Smart-Medical-API-Hub
   ```

2. **Initialize and Build Frontend**:
   ```bash
   cd frontend
   npm install
   npm run build
   ```
   Open `dist/index.html` in your browser, or run a local Vite dev server:
   ```bash
   npm run dev
   ```

3. **Run the Ballerina API Package**:
   ```bash
   cd ../ballerina
   bal run
   ```
   *This starts the Gateway Hub on port 9090, Patient Service on port 9091, Lab Service on port 9092, and Pharmacy Service on port 9093 simultaneously!*

4. **Run Backend Integration Tests**:
   ```bash
   bal test
   ```

---

### Container Deployment (Docker)

This project features a **multi-stage, production-grade Dockerfile** that builds the Ballerina package to an optimized Java executable and runs it on a lightweight alpine container.

1. **Build the Docker Image**:
   ```bash
   docker build -t medilink-hub -f ballerina/Dockerfile .
   ```

2. **Run the Container**:
   ```bash
   docker run -p 9090:9090 -p 9091:9091 -p 9092:9092 -p 9093:9093 medilink-hub
   ```

---

## 🛡️ License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

Developed with 🩺 by **Pasindu Harsha**. Connecting legacy medical stacks with modern, cloud-native integrations.

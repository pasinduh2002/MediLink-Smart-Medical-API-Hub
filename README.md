# MediLink - Smart Medical API Hub

[![Language: Ballerina](https://img.shields.io/badge/Language-Ballerina-green.svg)](https://ballerina.io/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Status](https://img.shields.io/badge/Status-Active-brightgreen.svg)]()
[![Domain](https://img.shields.io/badge/Domain-Healthcare%20IT-red.svg)]()

MediLink is a cloud-native healthcare integration platform built with Ballerina. It acts as a centralized API hub that connects patients, diagnostic laboratories, and pharmacies so critical medical data can move smoothly across the healthcare ecosystem.

The current implementation includes a lightweight local database layer that powers the hub directly, so the API remains self-contained during development.

## The Problem

In modern healthcare, hospitals, labs, and pharmacies often operate in silos. Fragmented systems create delays and make it harder to coordinate care.

Common issues include:

- Delays in accessing patient history
- Manual errors when syncing lab results
- Difficulty checking real-time pharmacy inventory

## The Solution

MediLink solves this by unifying these services behind a single API layer. With Ballerina's integration-focused language features, the platform simplifies data access, improves interoperability, and helps healthcare teams respond faster.

## Key Features

- Patient record retrieval across connected departments
- Lab report synchronization between diagnostic systems and clinical records
- Real-time pharmacy inventory checks across connected networks
- A local database snapshot endpoint for inspecting the unified data store
- Secure endpoints with JWT-based authentication planned for future releases
- Cloud-native observability with logging and metrics for easier debugging

## Built With

- Ballerina for cloud-native service integration
- JSON and REST for standardized API communication
- JWT planned for future authentication and authorization

## Project Structure

```text
MediLink-Smart-Medical-API-Hub/
├── ballerina/
│   ├── main.bal
│   ├── database.bal
│   ├── services/
│   │   ├── patient_service.bal
│   │   ├── lab_service.bal
│   │   └── pharmacy_service.bal
│   └── utils/
│       └── logger.bal
├── docs/
├── frontend/
│   ├── index.html
│   ├── app.ts
│   ├── app.js
│   ├── tsconfig.json
│   └── styles.css
├── README.md
└── LICENSE
```

## Quick Start (10 minute setup)

1. Install prerequisites: `Node.js` (for frontend), `npm`, and optionally `Ballerina` and `Docker`.

2. Run the one-command helper on Windows PowerShell to build frontend and get run instructions for the backend:

```powershell
.\scripts\run-local.ps1
```

3. If you have Ballerina installed, run the API hub locally from the repo root:

```powershell
bal run ballerina
```

4. Or build and run the backend with Docker:

```powershell
docker build -t medilink-hub -f ballerina/Dockerfile .
docker run -p 9090:9090 medilink-hub
```

Notes:
- The repository contains a ready snapshot at `ballerina/data.json` used for quick local development.
- Frontend is scaffolded with Vite in the `frontend` folder; built assets are placed in `frontend/dist` and can be deployed to Netlify (see `netlify.toml`).


## Contributors

- Pasindu Harsha

## License

This project is licensed under the MIT License. See the LICENSE file for details.

Developed with love by Pasindu Harsha, connecting healthcare systems through intelligent integration.



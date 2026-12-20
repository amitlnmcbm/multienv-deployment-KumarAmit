# Multi-environment ticket management

**Kumar Amit · Local Docker Compose deployment · 20 December 2026**

One React dashboard displays tickets from two Flask services. Each service stores tickets in its own MongoDB database. The dashboard separates pending and completed tickets. Use the Flask pages to create, complete or delete a ticket.

[Original application](https://github.com/mohanDevOps-arch/MultienvApp) · [Compose configuration](docker-compose.yml) · [Build output](evidence/compose-build.txt) · [Submission details](submission/submission-info.txt)

![React homepage with development and production choices](screenshots/frontend-home.webp)

## Quick start on Windows

Install Git for Windows and Docker Desktop with Linux containers and Compose. Start Docker Desktop and open PowerShell. The local assessment used Docker 29.10.2 and Compose v5.8.1. Ports 3000, 3001 and 3002 must be available. Internet access is needed on the first build. No EC2 instance or security group is required.

## Prerequisites and Dependencies

- Infrastructure prerequisites — Git, Docker Desktop, Docker Compose, PowerShell and required ports.
- Backend dependencies — Flask, PyMongo, Flask-PyMongo, Flask-CORS and python-dotenv.
- Frontend dependencies — React, React DOM, React Router DOM, Axios, React Scripts, Node.js and Nginx.
Also Python, Node.js and MongoDB are provided through Docker images, so separate local installations are unnecessary.

Run these commands for a **fresh clone**. Existing installations can keep their local environment files.

```powershell
git clone https://github.com/amitlnmcbm/multienv-deployment-KumarAmit.git
Set-Location multienv-deployment-KumarAmit
docker version
docker compose version
Copy-Item backend/dev/.env.example backend/dev/.env
Copy-Item backend/prod/.env.example backend/prod/.env
docker volume create multienv-mongo-data
docker compose config --quiet
docker compose up -d --build
docker compose ps
```

The volume is external. Create it once before the first launch. An existing volume with that name retains its data. Never run two MongoDB servers against the same volume at the same time. Wait for MongoDB to show **healthy** and all four services to be up. On a fresh volume the ticket lists start empty.

## Access and test

| Purpose | Local address | Expected behaviour |
|---|---|---|
| Dashboard | [Home](http://localhost:3000/) | Select DEV or PROD |
| Development list | [DEV](http://localhost:3000/dev) | Display development tickets |
| Production list | [PROD](http://localhost:3000/prod) | Display production tickets |
| Manage DEV | [Port 3001](http://localhost:3001/) | Add or update a DEV ticket |
| Manage PROD | [Port 3002](http://localhost:3002/) | Add or update a PROD ticket |
| DEV API | [Development JSON](http://localhost:3001/api/tickets) | Environment is Development |
| PROD API | [Production JSON](http://localhost:3002/api/tickets) | Environment is Production |

1. Add a ticket titled `DEV-101` on port 3001. Leave it pending.
2. Add `PROD-201` on port 3002 and click **Complete**.
3. Refresh both React routes. DEV-101 should appear only under DEV pending and PROD-201 only under PROD completed.
4. In Chrome Developer Tools, select Network and Fetch/XHR. Reload each route and verify a 200 response from its corresponding API.
5. Run the checks below from the project root. The script compares API counts with the corresponding database and verifies both database names. Avoid changing tickets during this check.

```powershell
.\\evidence\\verify.ps1
docker compose logs --tail 10 backend-dev backend-prod frontend
```

If local script execution is restricted, inspect [the check commands](evidence/verify.ps1) and run them interactively in PowerShell.

## Architecture

```mermaid
flowchart TD
    B["Browser running React"]
    subgraph N["Compose bridge network"]
        W["Nginx serving React"]
        D["DEV Flask"]
        P["PROD Flask"]
        M["MongoDB 7.0"]
    end
    B -->|"3000 to 80"| W
    B -->|"3001 /api/tickets"| D
    B -->|"3002 /api/tickets"| P
    D -->|"tickets_dev.todos"| M
    P -->|"tickets_prod.todos"| M
    M -->|"/data/db"| V[("multienv-mongo-data")]
```

- **Frontend** uses [a two-stage build](frontend/Dockerfile). Node.js 22 compiles React. Nginx serves the static output on port 80. The [Nginx fallback](frontend/nginx.conf) returns index.html for direct requests to /dev and /prod.
- **Backends** use [DEV](backend/dev/Dockerfile) and [PROD](backend/prod/Dockerfile) Python images with separate dependency files. Both run python app.py. PROD has debug disabled. The React code runs in the browser and calls the published localhost API ports.
- **Database** listens on internal port 27017. Compose DNS resolves mongodb inside the network. Both services use the todos collection in separate databases.

| Local configuration file | MONGO_URI |
|---|---|
| backend/dev/.env | `mongodb://mongodb:27017/tickets_dev` |
| backend/prod/.env | `mongodb://mongodb:27017/tickets_prod` |

Compose loads the two files at runtime. Commit only the example files. MongoDB is checked every 10 seconds with a 5-second timeout, 10 retries and a 15-second startup grace period. The backends wait for database health. The frontend waits for backend startup. Check the APIs separately for readiness. All services use the unless-stopped restart policy.

## Deployment evidence

The [Compose build transcript](evidence/compose-build.txt) records all three image builds, network creation, healthy MongoDB and application startup. The screenshots below show earlier manual container and application tests. The DEV example changed between the API capture and the dashboard capture.

![Four manually started containers with port mappings](screenshots/all-running-containers-1.webp)

| DEV pending ticket | PROD completed ticket |
|---|---|
| ![DEV dashboard](screenshots/frontend-dev.webp) | ![PROD dashboard](screenshots/frontend-prod.webp) |

[DEV ticket form](screenshots/dev-application.webp) · [DEV API response](screenshots/dev-api-response.webp) · [All screenshots](screenshots/)

### Persistence check

Record the ticket titles and counts, recreate the Compose services, then compare both environments again. The commands below briefly interrupt local access. The external database volume remains attached to the deployment across recreations.

```powershell
docker compose down
docker compose up -d
docker compose ps
```

Once services are ready, repeat the API and dashboard checks. Stop the lab with `docker compose down`. Keep the external volume for subsequent runs.


| Test Scenario | Evidence |
|---|---|
| Docker Compose running services | [View Screenshot](screenshots/compose-running-services.png) |
| Database connectivity | [View Screenshot](screenshots/database-connectivity.png) |
| Application service logs | [View Screenshot](screenshots/application-service-logs.png) |
| Database record count | [View Screenshot](screenshots/after-compose-records.png) |
| Production application | [View Screenshot](screenshots/prod-application.png) |
| Production API | [View Screenshot](screenshots/prod-api-response.png) |


## Troubleshooting

| Observed error | Resolution used |
|---|---|
| no build stage in current context | Restored FROM node:22-alpine AS builder before the npm commands. |
| ESLint reported unknown jest/globals | Kept react-app and removed react-app/jest from the ESLint extensions. The build passed after the JSON correction. This workaround reduces Jest-specific lint coverage. |
| EJSONPARSE at line 22 | Restored the closing bracket of the extends array. Validate with `Get-Content frontend/package.json -Raw \| ConvertFrom-Json`. |

If a service exits, run `docker compose ps -a` and inspect its logs. For a missing external volume, run the volume creation command in Quick start. If a port is occupied, identify the owner with `docker ps` before stopping any old assignment containers. For an empty dashboard, compare the API response with the database and inspect the browser network request.

## Scope and limitations

This is a local assessment. The PROD label identifies a simulated environment using Flask's built-in server. Both databases share one unauthenticated MongoDB instance and one volume. Only the application ports are published on the loopback interface. Use fictional data. Browser API addresses assume the browser is on the Docker host. This setup does not provide independent database access controls or production-grade hosting.

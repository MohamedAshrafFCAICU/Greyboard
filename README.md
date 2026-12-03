<p align="center">
  <img src="https://img.shields.io/badge/.NET-8.0-512BD4?style=for-the-badge&logo=dotnet&logoColor=white" alt=".NET 8" />
  <img src="https://img.shields.io/badge/Angular-18-DD0031?style=for-the-badge&logo=angular&logoColor=white" alt="Angular 18" />
  <img src="https://img.shields.io/badge/SQL_Server-2022-CC2927?style=for-the-badge&logo=microsoft-sql-server&logoColor=white" alt="SQL Server" />
  <img src="https://img.shields.io/badge/RabbitMQ-3-FF6600?style=for-the-badge&logo=rabbitmq&logoColor=white" alt="RabbitMQ" />
  <img src="https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker" />
  <img src="https://img.shields.io/badge/License-Academic-green?style=for-the-badge" alt="License" />
</p>

<h1 align="center">📋 Greyboard LMS</h1>

<p align="center">
  <strong>A comprehensive Learning Management System built with Clean Architecture</strong>
  <br />
  <em>Faculty of Computers & Artificial Intelligence — Cairo University | Graduation Project 2026</em>
</p>

<p align="center">
  <a href="#-features">Features</a> •
  <a href="#%EF%B8%8F-architecture">Architecture</a> •
  <a href="#-tech-stack">Tech Stack</a> •
  <a href="#-getting-started">Getting Started</a> •
  <a href="#-api-reference">API Reference</a> •
  <a href="#-project-structure">Project Structure</a> •
  <a href="#-security">Security</a> •
  <a href="#-testing">Testing</a>
</p>

---

## 📖 Overview

**Greyboard** is a full-featured Learning Management System designed to digitize and streamline the academic experience for universities and educational institutions. It provides instructors with powerful course management tools — including automated grading, plagiarism detection, and real-time attendance tracking — while giving students an intuitive interface for coursework, quizzes, and collaboration.

The platform integrates with **external AI microservices** for plagiarism detection and quiz proctoring via an event-driven architecture, and supports **Single Sign-On (SSO)** through Google and Microsoft identity providers.

---

## ✨ Features

### 👨‍🏫 For Instructors
| Feature | Description |
|---|---|
| **Course Management** | Create courses with custom policies, enrollment rules, domain restrictions, waitlists, and cover images |
| **Assignments** | Create assignments with file attachments, configurable late-submission penalties, and due dates |
| **Quizzes** | Build MCQ, True/False, and Written quizzes with timed windows, question randomization, and auto-grading |
| **Plagiarism Detection** | Automated submission comparison via AI microservice with configurable risk thresholds |
| **Cheating Detection** | AI-powered proctoring that captures and analyzes violation evidence during quizzes |
| **QR Attendance** | Generate time-limited, capacity-capped QR codes for contactless attendance tracking |
| **Gradebook** | Centralized grade management with publishing controls, Excel import/export, and per-item reordering |
| **Course Materials** | Organize content into modules with drag-and-drop reordering and file management |
| **Calendar** | Course-scoped events with recurring schedules; auto-generated events from assignments and quizzes |
| **Announcements** | Post announcements with attachments, threaded comments, and pin/unpin support |

### 👩‍🎓 For Students
| Feature | Description |
|---|---|
| **Course Enrollment** | Join via invite code or browse public courses; waitlist support for full courses |
| **Assignment Submission** | Upload files with late-submission awareness and resubmission support |
| **Quiz Taking** | Full-screen, distraction-free exam interface with countdown timer and webcam recording |
| **QR Scanning** | Camera-based QR code scanning for instant attendance recording |
| **Personal Calendar** | Aggregated view merging all course events and personal schedule |
| **Notifications** | Real-time alerts for new assignments, quizzes, grades, deadlines, and announcements |
| **Grade Viewing** | Access published grades through a centralized gradebook |

### 🔧 For Administrators
| Feature | Description |
|---|---|
| **Dashboard Analytics** | Platform-wide statistics on users, courses, and enrollments |
| **User Management** | Full CRUD, role changes, account activation/deactivation, session revocation, and forced password resets |
| **Course Oversight** | Force archive/activate, ownership transfer, and deletion of any course |
| **System Announcements** | Platform-wide announcements with priority levels, role targeting, and expiration |
| **Audit Trail** | Immutable log of all administrative actions with old/new value tracking and IP addresses |

---

## 🏗️ Architecture

Greyboard follows **Onion (Clean) Architecture** with strict dependency inversion, ensuring the domain model has zero outward dependencies.

```
┌─────────────────────────────────────────────────────────────────┐
│                        API Layer                                │
│  Controllers • Middleware • Swagger • Program.cs                │
├─────────────────────────────────────────────────────────────────┤
│                    Infrastructure Layer                          │
│  Background Services • RabbitMQ • External Auth • Email • Files │
├─────────────────────────────────────────────────────────────────┤
│                     Persistence Layer                            │
│  EF Core • Repositories • Unit of Work • Migrations • Configs   │
├─────────────────────────────────────────────────────────────────┤
│                    Application Layer                             │
│  Service Implementations • Business Logic • Domain Events        │
├─────────────────────────────────────────────────────────────────┤
│                Application Abstraction Layer                     │
│  Service Interfaces • DTOs • Contracts                          │
├─────────────────────────────────────────────────────────────────┤
│                      Domain Layer                                │
│  Entities • Aggregate Roots • Value Objects • Repository Ifaces  │
└─────────────────────────────────────────────────────────────────┘
```

### System Architecture Diagram

```mermaid
graph TB
    subgraph Client["🌐 Client Layer"]
        FE["Angular 18 SPA<br/><small>Standalone Components</small>"]
    end

    subgraph API["⚡ API Gateway"]
        MW["Middleware Pipeline<br/><small>Correlation ID → Logging → Exception Handler</small>"]
        CTRL["REST Controllers<br/><small>Auth • Course • Classwork • Admin • Calendar</small>"]
    end

    subgraph Services["🔧 Application Services"]
        AUTH["Auth Service<br/><small>JWT + SSO</small>"]
        CRS["Course Service"]
        CW["Classwork Service<br/><small>Assignments + Quizzes</small>"]
        GRD["Grade Service"]
        ATT["Attendance Service"]
        NOT["Notification Service"]
    end

    subgraph Background["⏱️ Background Services"]
        BG1["Assignment Status<br/><small>Missing Submissions + Plagiarism Dispatch</small>"]
        BG2["Notification Engine<br/><small>Deadline Reminders</small>"]
        BG3["Course Archiver<br/><small>Auto-archive Inactive</small>"]
    end

    subgraph Data["💾 Data Layer"]
        DB[("SQL Server 2022<br/><small>EF Core + Migrations</small>")]
        FS["File Storage<br/><small>wwwroot/uploads</small>"]
    end

    subgraph AI["🤖 AI Microservices"]
        RMQ{{"RabbitMQ<br/><small>Message Broker</small>"}}
        PL["Plagiarism<br/>Detection Worker"]
        PE["ProctEngine<br/>Cheating Detector"]
    end

    FE <-->|HTTPS + JWT| MW
    MW --> CTRL
    CTRL --> Services
    Services --> DB
    Services --> FS
    Services --> RMQ
    Background --> DB
    Background --> RMQ
    RMQ <--> PL
    RMQ <--> PE

    style Client fill:#1a1a2e,stroke:#e94560,color:#fff
    style API fill:#16213e,stroke:#0f3460,color:#fff
    style Services fill:#0f3460,stroke:#533483,color:#fff
    style Background fill:#533483,stroke:#e94560,color:#fff
    style Data fill:#1a1a2e,stroke:#0f3460,color:#fff
    style AI fill:#2d1b69,stroke:#e94560,color:#fff
```

---

## 🛠 Tech Stack

### Backend
| Technology | Purpose |
|---|---|
| **ASP.NET Core 8** | Web API framework |
| **Entity Framework Core** | ORM with code-first migrations |
| **SQL Server 2022** | Relational database |
| **ASP.NET Core Identity** | Authentication & password management |
| **JWT Bearer** | Token-based authentication |
| **FluentValidation** | Request validation |
| **Serilog** | Structured logging (console + rolling files) |
| **RabbitMQ** | Message broker for AI microservice integration |
| **Swagger / OpenAPI** | API documentation |

### Frontend
| Technology | Purpose |
|---|---|
| **Angular 18** | SPA framework (standalone components) |
| **TypeScript 5.5** | Type-safe development |
| **RxJS 7.8** | Reactive state management |
| **Bootstrap 5** | Responsive UI framework |
| **FontAwesome 7** | Icon library |
| **@zxing/ngx-scanner** | Camera-based QR code scanning |
| **angularx-qrcode** | QR code generation |
| **Google Identity Services** | Google SSO |
| **MSAL.js** | Microsoft SSO |

### DevOps & Infrastructure
| Technology | Purpose |
|---|---|
| **Docker & Docker Compose** | Containerized deployment (6 services) |
| **Multi-stage Dockerfile** | Optimized production builds |
| **Nginx** | Frontend static file serving |

---

## 🚀 Getting Started

### Prerequisites

- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0)
- [Node.js 18+](https://nodejs.org/) & npm
- [SQL Server 2022](https://www.microsoft.com/en-us/sql-server) (or use Docker)
- [RabbitMQ 3](https://www.rabbitmq.com/) (or use Docker)
- [Angular CLI](https://angular.dev/tools/cli): `npm install -g @angular/cli`

### Option 1: Docker Compose (Recommended)

Spin up the entire platform with a single command:

```bash
# Clone the repository
git clone https://github.com/your-org/greyboard.git
cd greyboard

# Start all 6 services
docker compose -f infra/docker-compose.yml up -d
# Or via the root workspace script:
npm run docker:up
```

This launches:

| Service | URL | Description |
|---|---|---|
| **Frontend** | http://localhost:4200 | Angular SPA via Nginx |
| **Backend API** | http://localhost:5112 | .NET 8 REST API |
| **Swagger Docs** | http://localhost:5112/swagger | API documentation |
| **RabbitMQ Dashboard** | http://localhost:15672 | Message broker management |
| **SQL Server** | localhost:1433 | Database |
| **AI Workers** | — | Plagiarism + ProctEngine |

### Option 2: Manual Setup

<details>
<summary><strong>📦 Backend Setup</strong></summary>

```bash
cd services/api

# Restore NuGet packages
dotnet restore

# Update the connection string in appsettings.json if needed
# Default: Server=localhost;Database=GreyboardDB;Trusted_Connection=True;

# Run the API (auto-applies migrations and seeds on startup)
dotnet run --project FCAI.Greyboard.API
```

The API starts at `http://localhost:5112` with Swagger at `/swagger`.

</details>

<details>
<summary><strong>🎨 Frontend Setup</strong></summary>

```bash
cd apps/web

# Install dependencies
npm install --legacy-peer-deps

# Start the dev server
ng serve
```

The app starts at `http://localhost:4200`.

</details>

### Default Admin Credentials

> Seeded automatically on first startup:

```
Email:    admin@greyboard.com
Password: (check your seed configuration)
Role:     Admin
```

---

## 📡 API Reference

The API follows RESTful conventions with a consistent response envelope:

```json
{
  "statusCode": 200,
  "success": true,
  "message": "Operation completed successfully.",
  "data": { },
  "traceId": "00-abc123..."
}
```

### Core Endpoints

| Module | Base Route | Methods |
|---|---|---|
| **Auth** | `/api/auth` | Register, Login, SSO, Refresh, Logout, Password Reset |
| **User** | `/api/user` | Profile CRUD, Email Change, Password Change |
| **Course** | `/api/course` | Create, Join, Update, Archive, Enrolled/Public/Archived lists |
| **Enrollment** | `/api/course/{id}/enrollments` | Accept/Reject, Bulk, Manage, Waiting List |
| **Assignments** | `/api/course/{id}/assignments` | CRUD, Submit, Grade, Plagiarism Reports |
| **Quizzes** | `/api/course/{id}/quizzes` | CRUD, Submit, Grade, Cheating Reports |
| **Attendance** | `/api/course/{id}/attendance` | Generate QR, Scan, Manual Entry |
| **Grades** | `/api/course/{id}/grades` | Gradebook, Publish, Import/Export Excel |
| **Materials** | `/api/course/{id}/modules` | Module CRUD, Content Upload/Download/Reorder |
| **Calendar** | `/api/course/{id}/calendar` | Course Events + Personal Calendar |
| **Announcements** | `/api/course/{id}/announcements` | CRUD, Comments, Attachments, Pin |
| **Notifications** | `/api/notifications` | Retrieve, Mark Read |
| **Admin** | `/api/admin` | Dashboard, User/Course Mgmt, Audit Logs, System Announcements |

> 📘 Full interactive documentation available at `/swagger` when running in Development mode.

---

## 📁 Project Structure

```
Greyboard/
│
├── apps/
│   └── web/                                        # Angular 18 SPA
│       ├── src/app/
│       │   ├── core/                               # Auth, Guards, Interceptors, Services
│       │   ├── features/
│       │   │   ├── auth/                           # Login, Signup, Email Confirm, Password Reset
│       │   │   ├── course/                         # Course Hub (7 tabs)
│       │   │   ├── admin/                          # Admin Panel (4 tabs)
│       │   │   ├── user/                           # Profile, Settings
│       │   │   ├── calendar/                       # Personal Calendar
│       │   │   └── notifications/                  # Notification Popup
│       │   ├── shared/                             # Reusable Components, Models, Utils
│       │   └── layouts/                            # User Layout + Admin Layout shells
│       └── Dockerfile                              # Nginx-based production build
│
├── services/
│   ├── api/                                        # .NET 8 Clean Architecture API
│   │   ├── FCAI.Greyboard.API/                     # Controllers, Middleware, Program.cs
│   │   ├── FCAI.Greyboard.Application/             # Service implementations, Business logic
│   │   ├── FCAI.Greyboard.Application.Abstraction/ # Interfaces, DTOs, Contracts
│   │   ├── FCAI.Greyboard.Domain/                  # Entities, Aggregate Roots, Enums
│   │   ├── FCAI.Greyboard.Infrastructure/          # Background Jobs, RabbitMQ, Email, Auth
│   │   ├── FCAI.Greyboard.Infrastructure.Persistence/ # EF Core, Repos, Migrations
│   │   ├── FCAI.Greyboard.DI/                      # Composition Root (DI registration)
│   │   ├── FCAI.Greyboard.Database/                # SQL seeds
│   │   ├── test/                                   # Unit + Architecture tests
│   │   └── Dockerfile                              # Multi-stage production build
│   └── ai/                                         # AI Microservice Workers (Plagiarism + ProctEngine)
│
├── infra/
│   └── docker-compose.yml                          # Orchestrates all 6 services
│
├── docs/
│   └── api-documentation-template.md               # API documentation template
│
├── package.json                                    # Workspace root scripts & manifest
└── README.md                                       # ← You are here
```

---

## 🔐 Security

Greyboard implements security as a first-class concern across every layer:

```mermaid
graph LR
    A["🔑 Authentication"] --> B["🛡️ Authorization"]
    B --> C["📋 Audit Logging"]
    C --> D["🔍 Monitoring"]

    style A fill:#1a5276,stroke:#2e86c1,color:#fff
    style B fill:#1a5276,stroke:#2e86c1,color:#fff
    style C fill:#1a5276,stroke:#2e86c1,color:#fff
    style D fill:#1a5276,stroke:#2e86c1,color:#fff
```

| Layer | Implementation |
|---|---|
| **Authentication** | ASP.NET Core Identity (PBKDF2 + HMAC-SHA256), JWT access/refresh tokens, SSO via Google & Microsoft |
| **Authorization** | Dual-layer RBAC — 5 system roles + course-level roles enforced at controller and service layers |
| **Session Management** | IP + User-Agent tracking, admin session revocation, transparent token refresh with request queuing |
| **Input Validation** | FluentValidation on all DTOs, file extension whitelist, 50 MB upload limit |
| **Request Security** | HTTPS enforcement, strict CORS policies, Correlation IDs, header redaction in logs |
| **Error Handling** | Production error sanitization (no stack traces), structured error responses with trace IDs |
| **Audit Trail** | Immutable `AuditLog` records with who/what/when/where/old-new values |
| **Client Security** | Error payload sanitization, admin endpoint blocking, 5 route guards, secure storage cleanup |

---

## 🧪 Testing

```bash
# Run backend unit tests
cd services/api
dotnet test

# Run frontend tests
cd apps/web
ng test
```

| Suite | Framework | Focus |
|---|---|---|
| **Unit Tests** | xUnit + Moq | Service business logic, access control, error handling |
| **Architecture Tests** | xUnit + NetArchTest | Layer dependency enforcement |
| **Frontend Tests** | Jasmine + Karma | Component and service specs |

### Naming Convention
```
MethodName_Scenario_ExpectedResult
```
```csharp
// Example
CreateAssignment_WhenUserIsNotInstructor_ThrowsForbiddenException()
GetGradeBook_WhenGradesNotPublished_ReturnsEmptyForStudents()
JoinCourse_WhenCourseIsFull_PlacesUserOnWaitlist()
```

---

## 🔄 Background Services

Three hosted services run concurrently with the API:

| Service | Interval | Responsibility |
|---|---|---|
| **AssignmentStatusService** | 2 min | Creates `Missing` submission records after deadlines; dispatches plagiarism checks via RabbitMQ |
| **NotificationService** | 1 min | Sends deadline reminders (24h before) to students; alerts instructors when deadlines pass |
| **CourseArchivingService** | 24 hrs | Auto-archives courses inactive for 3+ months (no assignments, quizzes, announcements, attendance, or materials) |

---

## 🤖 AI Microservice Integration

Greyboard integrates with two external AI workers through RabbitMQ:

```mermaid
sequenceDiagram
    participant BE as Backend API
    participant MQ as RabbitMQ
    participant PL as Plagiarism Worker
    participant PE as ProctEngine Worker

    Note over BE,PE: Assignment Plagiarism Flow
    BE->>MQ: Publish to plagiarism-check-queue
    MQ->>PL: Consume job
    PL->>MQ: Publish to plagiarism-result-queue
    MQ->>BE: Consume results & update reports

    Note over BE,PE: Quiz Proctoring Flow
    BE->>MQ: Publish to cheating-detection-queue
    MQ->>PE: Consume job + video
    PE->>MQ: Publish to cheating-detection-result-queue
    MQ->>BE: Consume results & store violation captures
```

| Worker | Queue (In) | Queue (Out) | Function |
|---|---|---|---|
| **Plagiarism Detection** | `plagiarism-check-queue` | `plagiarism-result-queue` | Compares student submissions for similarity |
| **ProctEngine** | `cheating-detection-queue` | `cheating-detection-result-queue` | Analyzes webcam recordings for exam violations |

---

## 🐳 Docker Services

```bash
docker compose -f infra/docker-compose.yml up -d    # Start everything (or: npm run docker:up)
docker compose -f infra/docker-compose.yml down     # Stop everything (or: npm run docker:down)
docker compose -f infra/docker-compose.yml logs -f  # Follow all logs (or: npm run docker:logs)
```

| Container | Image | Port | Health Check |
|---|---|---|---|
| `greyboard-backend` | .NET 8 (multi-stage) | 5112 → 8080 | `GET /health` |
| `greyboard-frontend` | Angular + Nginx | 4200 → 80 | — |
| `greyboard-sqlserver` | SQL Server 2022 | 1433 | `sqlcmd SELECT 1` |
| `greyboard-rabbitmq` | RabbitMQ 3 + Management | 5672 / 15672 | `rabbitmq-diagnostics ping` |
| `greyboard-plagiarism-worker` | Python | — | — |
| `greyboard-proctengine-worker` | Python | — | — |

**Volumes:** `sqlserver-data`, `rabbitmq-data`, `uploads-data`, `violation-captures`

---

## 📊 Notification System

The platform generates **12 notification types** across the system:

| # | Type | Recipient | Trigger |
|---|---|---|---|
| 1 | Deadline Exceeded for Grading | Instructor | Assignment/Quiz deadline passes |
| 2 | Student Joined Waitlist | Instructor | Student enrolls in full course |
| 3 | New Announcement | Student | Instructor posts announcement |
| 4 | New Assignment | Student | Assignment created |
| 5 | New Quiz | Student | Quiz created |
| 6 | Assignment Deadline Reminder | Student | 24 hours before due date |
| 7 | New Content | Student | Material uploaded |
| 8 | Accepted in Course | Student | Accepted from waitlist |
| 9 | Grade Published | Student | Grade item published |
| 10 | External Grade Added | Student | External grade imported |
| 11 | Assigned as Instructor | Instructor | Added to a course |
| 12 | System Announcement | All / Role | Admin creates announcement |

---

## 👥 Team

> **Faculty of Computers & Artificial Intelligence — Cairo University**
> Graduation Project, Academic Year 2025–2026

---

## 📄 License

This project was developed as an academic graduation project at the Faculty of Computers and Artificial Intelligence, Cairo University. All rights reserved.

---

<p align="center">
  <strong>Built with ❤️ by the Greyboard Team</strong>
  <br />
  <sub>FCAI — Cairo University | 2026</sub>
</p>

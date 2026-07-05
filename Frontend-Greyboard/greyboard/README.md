# 🎓 Greyboard Frontend

A modern, highly interactive, and feature-rich Learning Management System (LMS) client-side application built with **Angular 18**, **Bootstrap 5**, and **RxJS**. Greyboard provides a seamless workspace for students, instructors, and administrators to manage courses, classwork, quizzes, grades, announcements, notifications, and QR-based attendance tracking.

---

## 🚀 Core Features

### 🔐 Authentication & SSO
- **Standard Auth**: Secure Login, SignUp, and multi-step Password Reset flows.
- **SSO (Single Sign-On)**: Native integration for **Google**  identity providers.
- **Role-based Access Control**: Guards to enforce route access controls for Admins, Users (Instructors/Students), and Guests.
- **Secure Sessions**: Interceptors that automatically attach JWT tokens to outbound requests and intercept 401/403 API responses.

### 👤 Profile & Settings
- Comprehensive User profile management.
- Double-verified Email Change flow and Password Change security features.

### 📚 Course Workspace
Within each course, users have access to dedicated tabs:
- **Announcements**: Interactive stream for real-time course updates.
- **Classwork**:
  - **Assignments**: Upload, view, and manage assignments with submission tracking.
  - **Quizzes**: Native quiz builder and interactive student quiz-taking interface with launch guards preventing unauthorized access.
- **Content**: Organized repository for course lecture files and resources.
- **People**: Directory of course instructors and classmates.
- **Calendar**: Integrated view of upcoming classwork, due dates, and custom schedules.
- **Grades**: Live grade tracking per student.
- **Attendance**: 
  - **QR Code Generator**: For instructors to generate secure, timed codes.
  - **QR Code Scanner**: For students to scan codes via camera feed to automatically log attendance.

### 🛠️ Admin Control Center
A dedicated dashboard layout for administrators:
- **Dashboard Analytics**: Real-time analytics, user registration counts, and activity graphs.
- **User Management**: Administrative CRUD controls for system users.
- **Course Oversight**: Manage courses, archiving, and instructor assignments.
- **System Announcements**: Broadcast global banners to all users.
- **Activity Logs**: Auditable list of system-wide logs and errors.

### 🔔 Global Notifications
- Real-time notification services with top-bar popups and persistent notifications count.

---

## 🛠️ Tech Stack & Dependencies

- **Framework**: Angular 18 (utilizing Standalone Components, Signal concepts, and lazy loading)
- **Styling & UI**: Bootstrap 5 + Vanilla CSS + FontAwesome Icons
- **QR Operations**: `@zxing/ngx-scanner` (built-in scanner) & `angularx-qrcode` (generator)
- **State Management**: Reactive RxJS streams for auth, profile, and notifications

---

## 📁 Repository Architecture

The codebase follows Angular's best-practice modular architecture:

```text
greyboard/src/app/
├── core/                  # Core singletons, routing strategies, guards, and interceptors
│   ├── auth/              # Authentication & SSO services
│   ├── guards/            # Navigation guards (Auth, Admin, Quiz guards)
│   ├── interceptors/      # Token injectors & global HTTP error handlers
│   └── services/          # Shared root-level services (Auto-refresh, Health check)
├── layouts/               # Shared global shells
│   ├── admin-layout/      # Admin navigation and container layout
│   └── user-layout/       # Standard user navigation, sidebar, and header layout
├── features/              # Feature modules (lazy-loaded components)
│   ├── admin/             # System Administration panels and charts
│   ├── auth/              # Auth pages (Login, SignUp, Password Recovery)
│   ├── calendar/          # FullCalendar integrations
│   ├── course/            # Course dashboards, navigation tabs, and actions
│   ├── notifications/     # Notification streams and components
│   └── user/              # Profile, password reset, and settings
└── shared/                # Globally available components, models, and utility files
    ├── components/        # Reusable UI widgets (modals, spin loaders, toasts)
    ├── models/            # Generic API type interfaces
    └── utils/             # Helper utilities (error parsers)
```

---

## ⚙️ Development Setup

### Prerequisites
- [Node.js](https://nodejs.org/) (Version 20.x recommended)
- [Angular CLI](https://angular.dev/tools/cli) installed globally:
  ```bash
  npm install -g @angular/cli
  ```

### Installation
Clone the repository, navigate to the folder, and install all dependencies:
```bash
cd Frontend-Greyboard/greyboard
npm install --legacy-peer-deps
```

### Local Development Server
Run the local dev server using:
```bash
npm start
```
Open [http://localhost:4200](http://localhost:4200) in your browser. The application will auto-reload when source code changes are saved.

### Environment Config
Configure your local API gateways and OAuth keys in the environment file:
* **File Location**: `src/environments/environment.ts`
* **Configuration Schema**:
```typescript
export const environment = {
    production: false,
    appName: "Greyboard",
    version: "1.0.0",
    apiUrl: "http://localhost:5112/api",      // Backend REST API url
    mediaUrl: "http://localhost:5112",         // Backend media server
    googleClientId: 'YOUR_GOOGLE_CLIENT_ID',
    microsoftClientId: 'YOUR_MS_CLIENT_ID',
    microsoftTenantId: 'common',
};
```

---

## 🧪 Testing & Linting

- **Linter**: ESLint is configured to check code style.
  ```bash
  npm run lint
  ```
- **Unit Tests**: Run tests via Karma:
  ```bash
  npm test
  ```

---

## 🐳 Docker Production Build

A multi-stage `Dockerfile` is provided for containerizing the application using Nginx.

### 1. Build the Docker Image
From the `greyboard` directory, run:
```bash
docker build -t greyboard-frontend .
```

### 2. Run the Container
```bash
docker run -d -p 8080:80 greyboard-frontend
```
The application will be accessible at `http://localhost:8080`.
*(Nginx is preconfigured via `nginx.conf` to route all HTML5 URLs back to `index.html` to enable Angular routing)*

# Real-Time Music Streaming Platform Backend

A production-ready, high-performance backend for a real-time group music streaming platform built in Swift using the **Vapor** web framework, **Fluent ORM**, **JWT**, and **SwiftNIO** (WebSockets).

---

## 🚀 Features

*   **⚡️ Non-Blocking I/O:** Powered by SwiftNIO for asynchronous networking and WebSocket communication.
*   **👥 Real-Time Synchronization:** Active synchronization rooms tracking track status, play/pause state, and playback elapsed time with network latency drift compensation.
*   **🔐 Third-Party Authentication:** Authenticates Google and Apple ID tokens by verifying JWT signatures against their public JWKS keys, automatically issuing a custom backend session JWT.
*   **🛡 Rate Limiting:** A custom, thread-safe global `RateLimiterMiddleware` utilizing a sliding window algorithm (default: 60 requests/min per User ID or IP) that returns HTTP `429 Too Many Requests`.
*   **🗄 Fluent ORM Schema:** Standardized migrations and models for `User`, `Track`, and `Room` (using SQLite locally; easily configure PostgreSQL).
*   **🎯 Strict Concurrency:** Structured under Swift 6's strict concurrency settings (`StrictConcurrency` and `DisableOutwardActorInference`) to guarantee thread safety.

---

## 🛠 Project Architecture

```
├── Package.swift
├── Sources
│   ├── Run
│   │   └── entrypoint.swift
│   └── App
│       ├── configure.swift
│       ├── routes.swift
│       ├── Controllers
│       │   ├── AuthController.swift
│       │   └── WebSocketController.swift
│       ├── Middlewares
│       │   ├── RateLimiterMiddleware.swift
│       │   └── UserAuthMiddleware.swift
│       ├── Migrations
│       │   ├── CreateRoom.swift
│       │   ├── CreateTrack.swift
│       │   └── CreateUser.swift
│       ├── Models
│       │   ├── Room.swift
│       │   ├── SyncMessage.swift
│       │   ├── Track.swift
│       │   ├── User.swift
│       │   └── UserPayload.swift
│       └── Services
│           ├── AppleAuthService.swift
│           ├── GoogleAuthService.swift
│           └── WebSocketManager.swift
└── Tests
    └── AppTests
        └── AppTests.swift
```

---

## 📥 Getting Started

### Prerequisites

*   **Swift 6.x** or higher (Xcode 16+ on macOS, or the Swift 6 toolchain on Linux).
*   **sqlite3** (pre-installed on macOS).

### Installation & Run

1.  **Clone the Repository** and navigate to the project folder.
2.  **Set Environment Variables** (Optional):
    ```bash
    export JWT_SECRET="your-development-jwt-secret-key"
    export GOOGLE_CLIENT_ID="your-google-oauth-client-id"
    export APPLE_CLIENT_ID="your-apple-app-bundle-id"
    ```
3.  **Build the Project:**
    ```bash
    swift build
    ```
4.  **Run the Server:**
    ```bash
    swift run
    ```
    By default, the server will start on `http://127.0.0.1:8080`.

---

## 🧪 Testing

To run the unit and integration test suite:

```bash
swift test
```

---

## 🔌 API Endpoints

### 1. HTTP Rest Endpoints

| Method | Endpoint | Description | Auth Required |
| :--- | :--- | :--- | :--- |
| `GET` | `/` | Base route (health check) | No |
| `POST` | `/api/auth/google` | Sign-in via Google ID Token | No |
| `POST` | `/api/auth/apple` | Sign-in via Apple ID Token | No |

*Google/Apple Auth Payload Format:*
```json
{
  "idToken": "eyJhbGciOiJSUzI1NiIsImtpZ..."
}
```

*Response:*
```json
{
  "token": "backend-signed-session-jwt-token...",
  "user": {
    "id": "UUID-string",
    "name": "User Name",
    "email": "user@example.com",
    "avatarURL": "https://...",
    "createdAt": "...",
    "updatedAt": "..."
  }
}
```

### 2. WebSocket Real-Time Synchronization

*   **URL:** `ws://127.0.0.1:8080/api/stream/sync?token=<SESSION_JWT_TOKEN>`
*   **Protocol:** JSON messages conforming to `SyncMessage`.

#### Event Types Supported:
*   `join_room` — Add user to a room.
*   `leave_room` — Remove user from the room.
*   `sync_track` — Update the active song being streamed.
*   `playback_state` — Sync play status, progress slider time, and client transaction timestamps (drift compensated).
*   `ping` / `pong` — Keep connection alive.

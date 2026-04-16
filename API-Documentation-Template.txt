# 📘 API Documentation Template

## 🔹 Overview

* Base URL: https://api.yourapp.com
* Version: v1
* Description: API for managing [users / products / orders]

---

## 🔹 Authentication

* Type: Bearer Token (JWT)
* Header:

```
Authorization: Bearer {access_token}
```

---

## 🔹 Global Rules

* Success → HTTP 2xx
* Client Error → HTTP 4xx
* Server Error → HTTP 5xx
* Content-Type: application/json

---

## 🔹 Standard Error Model

```json
{
  "status": 400,
  "message": "Validation error",
  "errors": {
    "fieldName": ["Error message"]
  },
  "traceId": "string"
}
```

---

## 🔹 Endpoint

### [METHOD] /api/[resource]/{id}

**Description:**
Short explanation of what this endpoint does.

---

### Request

**Headers**

* Authorization: Bearer token (if required)

**Path Params**

| Name | Type | Required | Description |
| ---- | ---- | -------- | ----------- |
| id   | int  | Yes      | Resource ID |

**Query Params**

| Name | Type | Required | Description |
| ---- | ---- | -------- | ----------- |
| page | int  | No       | Page number |

**Body**

```json
{
  "name": "string",
  "email": "string"
}
```

---

### Responses

**✅ 200 OK**

```json
{
  "id": 1,
  "name": "John Doe",
  "email": "john@mail.com"
}
```

**❌ 400 Bad Request**

```json
{
  "status": 400,
  "message": "Validation error",
  "errors": {
    "email": ["Invalid format"]
  }
}
```

**❌ 404 Not Found**

```json
{
  "status": 404,
  "message": "Resource not found"
}
```

---

## 🔹 Data Models

**User**

```json
{
  "id": number,
  "name": string,
  "email": string
}
```

---

## 🔹 Pagination (Optional)

```json
{
  "items": [],
  "page": 1,
  "pageSize": 10,
  "totalCount": 100
}
```

---

## 🔹 Example Flow

1. POST /api/auth/login → get token
2. Use token in Authorization header
3. Call protected endpoints

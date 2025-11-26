## Scol Backend

Spring Boot REST API that manages departments, classes, students, subjects, absences, and simple user auth for the Scol application.

### Stack
- Java 17, Spring Boot, Spring Data JPA
- H2 / configurable datasource (`src/main/resources/application.properties`)
- Maven build (`mvn spring-boot:run`)

### Running locally
1. Install Java 17+ and Maven.
2. From `scol-backend`, run `mvn spring-boot:run`.
3. REST base URL defaults to `http://localhost:8080`.

### REST endpoints
All endpoints except auth are under `/api`.

| Resource | Method | Path | Notes |
|----------|--------|------|-------|
| Classes | GET | `/api/classes` | All classes |
| | GET | `/api/classes/{id}` | Single class |
| | GET | `/api/classes/departement/{deptId}` | Filter by department |
| | POST | `/api/classes` | Create |
| Students | GET | `/api/etudiants` | All students |
| | GET | `/api/etudiants/{id}` | Single student |
| | GET | `/api/etudiants/classe/{classeId}` | Filter by class |
| | POST | `/api/etudiants` | Create |
| Departments | GET | `/api/departements` | All departments |
| | GET | `/api/departements/{id}` | Single department |
| | POST | `/api/departements` | Create |
| Subjects | GET | `/api/matieres` | All subjects |
| | GET | `/api/matieres/{id}` | Single subject |
| | POST | `/api/matieres` | Create |
| Absences | GET | `/api/absences` | All absences |
| | GET | `/api/absences/etudiant/{nce}` | For a student |
| | GET | `/api/absences/statistics/{nce}` | Student stats |
| | POST | `/api/absences` | Create |
| | PUT | `/api/absences/{id}` | Update |
| | DELETE | `/api/absences/{id}` | Delete |
| Auth | POST | `/register` | Register user |
| | POST | `/login` | Login user |

Use `Content-Type: application/json` for create/update requests. For entity relationships (e.g., linking a class to a department), include nested objects with the related `id`, e.g.

```json
{
  "nom": "GL2",
  "departement": { "id": 1 }
}
```

### Quick Postman reference
- `POST /api/classes`
  ```json
  {
    "nom": "GL2",
    "departement": { "id": 1 }
  }
  ```
- `POST /api/etudiants`
  ```json
  {
    "nce": 10001,
    "nom": "Ali",
    "prenom": "Ben",
    "email": "ali@example.com",
    "classe": { "id": 1 }
  }
  ```
- `POST /api/departements`
  ```json
  {
    "nom": "Informatique"
  }
  ```
- `POST /api/matieres`
  ```json
  {
    "nom": "Java",
    "coefficient": 2
  }
  ```
- `POST /api/absences`
  ```json
  {
    "dateAbsence": "2024-05-01",
    "nbHeures": 2,
    "motif": "Maladie",
    "etudiant": { "nce": 10001 },
    "matiere": { "id": 1 }
  }
  ```
- `PUT /api/absences/{id}`
  ```json
  {
    "dateAbsence": "2024-05-02",
    "nbHeures": 3,
    "motif": "Retard",
    "etudiant": { "nce": 10001 },
    "matiere": { "id": 1 }
  }
  ```
- `POST /register`
  ```json
  {
    "nom": "Admin",
    "email": "admin@example.com",
    "password": "secret"
  }
  ```
- `POST /login`
  ```json
  {
    "email": "admin@example.com",
    "password": "secret"
  }
  ```

### Sample data
`DataInitializer` seeds the database with departments, classes, subjects, a student, and an absence at startup to simplify testing.


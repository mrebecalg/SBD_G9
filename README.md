# RutasVenezuela - Equipo 9

Proyecto de Sistemas de Bases de Datos (INFO-02012). Aplicación web para la gestión de hitos turísticos, rutas, movilidad, experiencias promocionales, credenciales digitales y evaluaciones.

## Requisitos
- Python 3.10 o superior
- Node.js 18+ y npm
- Java 17+ (para generar los reportes PDF con JasperReports)
- PostgreSQL / Supabase

## Cómo ejecutar el proyecto

### 1. Base de datos
Correr los scripts SQL en PostgreSQL / Supabase en el siguiente orden:
1. `database/territorio/` (Módulo 1)
2. `database/usuarios/` (Módulo 3)
3. `database/movilidad/` (Módulo 2)
4. `database/seguridad/seguridad_general.sql` (roles, permisos y RLS)

### 2. Backend
Configurar el archivo `backend/.env` con las credenciales de conexión a la BD (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `JWT_SECRET`) y luego ejecutar:

```powershell
cd backend
pip install -r requirements.txt
python -m uvicorn main:app --reload --port 8000
```

### 3. Frontend
En otra terminal:

```powershell
cd frontend
npm install
npm run dev
```

Abrir `http://localhost:5173` en el navegador.

### 4. Reportes PDF
Para descargar las librerías de JasperReports 7 (solo se hace una vez):

```powershell
powershell -ExecutionPolicy Bypass -File reportes\generador\descargar_librerias.ps1
```

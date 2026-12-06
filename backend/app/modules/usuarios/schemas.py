from datetime import time
from decimal import Decimal
from typing import Any, Dict, List, Literal, Optional

from pydantic import BaseModel, Field


class LoginRequest(BaseModel):
    id_usuario: str = Field(..., min_length=1, max_length=100)
    contrasena: str = Field(..., min_length=1, max_length=255)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    id_usuario: str
    rol: str


class RegistroResponse(BaseModel):
    mensaje: str
    id_usuario: str
    rol: str


class PerfilUsuarioResponse(BaseModel):
    id_usuario: str
    rol: str
    perfil: Dict[str, Any]


class VisitanteRegistroRequest(BaseModel):
    documento_identidad: str = Field(..., min_length=3, max_length=100)
    contrasena: str = Field(..., min_length=6, max_length=255)
    nombre: str = Field(..., min_length=1, max_length=80)
    segundo_nombre: Optional[str] = Field(default=None, max_length=80)
    apellido: str = Field(..., min_length=1, max_length=80)
    segundo_apellido: Optional[str] = Field(default=None, max_length=80)
    pais_origen: str = Field(..., min_length=2, max_length=80)
    idioma_origen: str = Field(..., min_length=2, max_length=60)
    telefono_emergencia: str = Field(..., min_length=5, max_length=30)
    grupo_sanguineo: Literal["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"]
    accesibilidades: Optional[List[str]] = None


class GuiaRegistroRequest(BaseModel):
    rtn: str = Field(..., min_length=2, max_length=50)
    licencia: str = Field(..., min_length=2, max_length=50)
    contrasena: str = Field(..., min_length=6, max_length=255)
    nombre: str = Field(..., min_length=1, max_length=80)
    apellido: str = Field(..., min_length=1, max_length=80)
    acreditacion_oficial: str = Field(..., min_length=2, max_length=150)
    anios_trayectoria: int = Field(..., ge=0)
    tarifa_horaria: Decimal = Field(..., ge=0)
    zona_asignada: str = Field(..., min_length=2, max_length=120)
    idiomas: List[str] = Field(..., min_length=1)
    especialidades: List[str] = Field(..., min_length=1)


class ComercioRegistroRequest(BaseModel):
    rif: str = Field(..., min_length=5, max_length=20)
    contrasena: str = Field(..., min_length=6, max_length=255)
    razon_social: str = Field(..., min_length=2, max_length=150)
    aforo: int = Field(..., gt=0)
    categoria_comercial: str = Field(..., min_length=2, max_length=80)
    permiso_sanitario: str = Field(..., min_length=2, max_length=100)
    cuenta_bancaria: str = Field(..., min_length=5, max_length=40)
    hora_apertura: time
    hora_cierre: time


class InstitucionRegistroRequest(BaseModel):
    rif: str = Field(..., min_length=5, max_length=20)
    contrasena: str = Field(..., min_length=6, max_length=255)
    denominacion_oficial: str = Field(..., min_length=2, max_length=150)
    nivel_territorial: Literal["nacional", "estadal", "municipal"]
    funcionario_enlace: str = Field(..., min_length=2, max_length=120)
    decreto_adscripcion: str = Field(..., min_length=2, max_length=150)


class PerfilUpdateRequest(BaseModel):
    nueva_contrasena: Optional[str] = Field(default=None, max_length=255)

    # Visitante / Guia
    nombre: Optional[str] = Field(default=None, min_length=1, max_length=80)
    segundo_nombre: Optional[str] = Field(default=None, max_length=80)
    apellido: Optional[str] = Field(default=None, min_length=1, max_length=80)
    segundo_apellido: Optional[str] = Field(default=None, max_length=80)
    pais_origen: Optional[str] = Field(default=None, min_length=2, max_length=80)
    idioma_origen: Optional[str] = Field(default=None, min_length=2, max_length=60)
    telefono_emergencia: Optional[str] = Field(default=None, min_length=5, max_length=30)
    grupo_sanguineo: Optional[Literal["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"]] = None
    accesibilidades: Optional[List[str]] = None

    # Guia
    acreditacion_oficial: Optional[str] = Field(default=None, min_length=2, max_length=150)
    anios_trayectoria: Optional[int] = Field(default=None, ge=0)
    tarifa_horaria: Optional[Decimal] = Field(default=None, ge=0)
    zona_asignada: Optional[str] = Field(default=None, min_length=2, max_length=120)
    idiomas: Optional[List[str]] = None
    especialidades: Optional[List[str]] = None

    # Comercio
    razon_social: Optional[str] = Field(default=None, min_length=2, max_length=150)
    aforo: Optional[int] = Field(default=None, gt=0)
    categoria_comercial: Optional[str] = Field(default=None, min_length=2, max_length=80)
    permiso_sanitario: Optional[str] = Field(default=None, min_length=2, max_length=100)
    cuenta_bancaria: Optional[str] = Field(default=None, min_length=5, max_length=40)
    hora_apertura: Optional[time] = None
    hora_cierre: Optional[time] = None

    # Institucion
    denominacion_oficial: Optional[str] = Field(default=None, min_length=2, max_length=150)
    nivel_territorial: Optional[Literal["nacional", "estadal", "municipal"]] = None
    funcionario_enlace: Optional[str] = Field(default=None, min_length=2, max_length=120)
    decreto_adscripcion: Optional[str] = Field(default=None, min_length=2, max_length=150)


class GuiaDirectorioItem(BaseModel):
    id_usuario: str
    nombre: str
    apellido: str
    rtn: str
    licencia: str
    acreditacion_oficial: str
    anios_trayectoria: int
    tarifa_horaria: float
    zona_asignada: str
    idiomas: List[str]
    especialidades: List[str]
    municipios_rutas: List[str]
    costo_estimado: Optional[float] = None


class GuiasDirectorioResponse(BaseModel):
    items: List[GuiaDirectorioItem]
    total: int
    page: int
    page_size: int

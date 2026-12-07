from datetime import time
from decimal import Decimal
import re
from typing import Any, Dict, List, Literal, Optional

from pydantic import BaseModel, Field, field_validator, model_validator

MSG_CONTRASENA_SEGURA = (
    "La contraseña debe tener al menos 6 caracteres e incluir al menos un carácter especial."
)

RE_DOC_IDENTIDAD = re.compile(r"^(?:[VE]-\d{6,9}|P-[A-Z0-9]{6,12})$")
RE_TELEFONO_INTL = re.compile(r"^\+\d{1,3}-\d{2,4}-\d{5,8}$")
RE_SOLO_LETRAS = re.compile(r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?:[\s'-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$")
RE_RTN = re.compile(r"^RTN-\d{3,6}$")
RE_LICENCIA = re.compile(r"^LIC-\d{2,4}$")
RE_ID_GUIA = re.compile(r"^RTN-\d{3,6}LIC-\d{2,4}$")
RE_RIF_COMERCIO = re.compile(r"^J-\d{8}-\d$")
RE_RIF_INSTITUCION = re.compile(r"^G-\d{8}-\d$")
RE_CUENTA_BANCARIA = re.compile(r"^\d{20}$")


def _validar_contrasena_segura(valor: str) -> str:
    if not valor or len(valor) < 6 or not re.search(r"[^A-Za-z0-9\s]", valor):
        raise ValueError(MSG_CONTRASENA_SEGURA)
    return valor


def _validar_documento_identidad(valor: str) -> str:
    limpio = re.sub(r"\s+", "", (valor or "").strip()).upper()
    if not RE_DOC_IDENTIDAD.match(limpio):
        raise ValueError(
            "Documento de identidad inválido. Usa V- o E- seguido de 6 a 9 dígitos (ej. V-21456789), "
            "o P- seguido de 6 a 12 caracteres alfanuméricos (ej. P-COL773125)."
        )
    return limpio


def _validar_telefono_emergencia(valor: str) -> str:
    limpio = re.sub(r"\s+", "", (valor or "").strip())
    if RE_TELEFONO_INTL.match(limpio):
        return limpio

    # Normalizar si llega con un solo guión (+58-4121234567)
    m_uno = re.match(r"^(\+\d{1,3})-(\d{7,11})$", limpio)
    if m_uno:
        cc, num = m_uno.group(1), m_uno.group(2)
        limpio = f"{cc}-{num[:3]}-{num[3:]}"
        if RE_TELEFONO_INTL.match(limpio):
            return limpio

    # Normalizar si llega sin guiones (+584121234567)
    m_sin = re.match(r"^\+(\d{8,14})$", limpio)
    if m_sin:
        digs = m_sin.group(1)
        if digs.startswith("1") and len(digs) == 11:
            cc_len = 1
        elif len(digs) >= 11:
            cc_len = 2
        else:
            cc_len = 1
        cc = digs[:cc_len]
        num = digs[cc_len:]
        if len(num) >= 7:
            limpio = f"+{cc}-{num[:3]}-{num[3:]}"
            if RE_TELEFONO_INTL.match(limpio):
                return limpio

    raise ValueError(
        "Teléfono de emergencia inválido. Usa formato internacional con código de país "
        "(ej. +58-412-1234567 o +57-310-4567890)."
    )


def _validar_solo_letras(valor: str, etiqueta: str) -> str:
    limpio = re.sub(r"\s+", " ", (valor or "").strip())
    if not limpio or not RE_SOLO_LETRAS.match(limpio):
        raise ValueError(
            f"El campo {etiqueta} solo puede contener letras, espacios, tildes, guiones o apóstrofes (sin dígitos)."
        )
    return limpio


def _validar_solo_letras_opcional(valor: Optional[str], etiqueta: str) -> Optional[str]:
    if valor is None:
        return None
    limpio = re.sub(r"\s+", " ", valor.strip())
    if not limpio:
        return None
    if not RE_SOLO_LETRAS.match(limpio):
        raise ValueError(
            f"El campo {etiqueta} solo puede contener letras, espacios, tildes, guiones o apóstrofes (sin dígitos)."
        )
    return limpio


def _validar_cuenta_bancaria(valor: str) -> str:
    limpio = re.sub(r"[\s-]+", "", (valor or "").strip())
    if not RE_CUENTA_BANCARIA.match(limpio):
        raise ValueError(
            "La cuenta bancaria debe contener exactamente 20 dígitos numéricos."
        )
    return limpio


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
    contrasena: str = Field(..., max_length=255)
    nombre: str = Field(..., min_length=1, max_length=80)
    segundo_nombre: Optional[str] = Field(default=None, max_length=80)
    apellido: str = Field(..., min_length=1, max_length=80)
    segundo_apellido: Optional[str] = Field(default=None, max_length=80)
    pais_origen: str = Field(..., min_length=2, max_length=80)
    idioma_origen: str = Field(..., min_length=2, max_length=60)
    telefono_emergencia: str = Field(..., min_length=5, max_length=30)
    grupo_sanguineo: Literal["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"]
    accesibilidades: Optional[List[str]] = None

    @field_validator("documento_identidad")
    @classmethod
    def validar_documento(cls, v: str) -> str:
        return _validar_documento_identidad(v)

    @field_validator("telefono_emergencia")
    @classmethod
    def validar_telefono(cls, v: str) -> str:
        return _validar_telefono_emergencia(v)

    @field_validator("nombre")
    @classmethod
    def validar_nombre(cls, v: str) -> str:
        return _validar_solo_letras(v, "nombre")

    @field_validator("apellido")
    @classmethod
    def validar_apellido(cls, v: str) -> str:
        return _validar_solo_letras(v, "apellido")

    @field_validator("segundo_nombre")
    @classmethod
    def validar_segundo_nombre(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras_opcional(v, "segundo nombre")

    @field_validator("segundo_apellido")
    @classmethod
    def validar_segundo_apellido(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras_opcional(v, "segundo apellido")

    @field_validator("contrasena")
    @classmethod
    def validar_contrasena(cls, v: str) -> str:
        return _validar_contrasena_segura(v)


class GuiaRegistroRequest(BaseModel):
    rtn: str = Field(..., min_length=2, max_length=50)
    licencia: str = Field(..., min_length=2, max_length=50)
    contrasena: str = Field(..., max_length=255)
    nombre: str = Field(..., min_length=1, max_length=80)
    apellido: str = Field(..., min_length=1, max_length=80)
    acreditacion_oficial: str = Field(..., min_length=2, max_length=150)
    anios_trayectoria: int = Field(..., ge=0, le=70)
    tarifa_horaria: Decimal = Field(..., gt=0)
    zona_asignada: str = Field(..., min_length=2, max_length=120)
    idiomas: List[str] = Field(..., min_length=1)
    especialidades: List[str] = Field(..., min_length=1)

    @field_validator("rtn")
    @classmethod
    def validar_rtn(cls, v: str) -> str:
        limpio = re.sub(r"\s+", "", (v or "").strip()).upper()
        if not RE_RTN.match(limpio):
            raise ValueError("RTN inválido. Debe tener el formato RTN- seguido de 3 a 6 dígitos (ej. RTN-1001).")
        return limpio

    @field_validator("licencia")
    @classmethod
    def validar_licencia(cls, v: str) -> str:
        limpio = re.sub(r"\s+", "", (v or "").strip()).upper()
        if not RE_LICENCIA.match(limpio):
            raise ValueError("Licencia inválida. Debe tener el formato LIC- seguido de 2 a 4 dígitos (ej. LIC-01).")
        return limpio

    @model_validator(mode="after")
    def validar_id_guia_compuesto(self):
        compuesto = f"{self.rtn}{self.licencia}"
        if not RE_ID_GUIA.match(compuesto):
            raise ValueError("Identificador de guía inválido. Debe cumplir el formato RTN-XXXXLIC-XX (ej. RTN-1001LIC-01).")
        return self

    @field_validator("nombre")
    @classmethod
    def validar_nombre(cls, v: str) -> str:
        return _validar_solo_letras(v, "nombre")

    @field_validator("apellido")
    @classmethod
    def validar_apellido(cls, v: str) -> str:
        return _validar_solo_letras(v, "apellido")

    @field_validator("contrasena")
    @classmethod
    def validar_contrasena(cls, v: str) -> str:
        return _validar_contrasena_segura(v)


class ComercioRegistroRequest(BaseModel):
    rif: str = Field(..., min_length=5, max_length=20)
    contrasena: str = Field(..., max_length=255)
    razon_social: str = Field(..., min_length=2, max_length=150)
    aforo: int = Field(..., ge=1)
    categoria_comercial: str = Field(..., min_length=2, max_length=80)
    permiso_sanitario: str = Field(..., min_length=2, max_length=100)
    cuenta_bancaria: str = Field(..., min_length=5, max_length=40)
    hora_apertura: time
    hora_cierre: time

    @field_validator("rif")
    @classmethod
    def validar_rif_comercio(cls, v: str) -> str:
        limpio = re.sub(r"\s+", "", (v or "").strip()).upper()
        if not RE_RIF_COMERCIO.match(limpio):
            raise ValueError(
                "RIF comercial inválido. Debe cumplir el formato J-12345678-9 (ej. J-40258913-4)."
            )
        return limpio

    @field_validator("cuenta_bancaria")
    @classmethod
    def validar_cuenta(cls, v: str) -> str:
        return _validar_cuenta_bancaria(v)

    @model_validator(mode="after")
    def validar_horario(self):
        if self.hora_apertura >= self.hora_cierre:
            raise ValueError("La hora de apertura debe ser anterior a la hora de cierre.")
        return self

    @field_validator("contrasena")
    @classmethod
    def validar_contrasena(cls, v: str) -> str:
        return _validar_contrasena_segura(v)


class InstitucionRegistroRequest(BaseModel):
    rif: str = Field(..., min_length=5, max_length=20)
    contrasena: str = Field(..., max_length=255)
    denominacion_oficial: str = Field(..., min_length=2, max_length=150)
    nivel_territorial: Literal["nacional", "estadal", "municipal"]
    funcionario_enlace: str = Field(..., min_length=2, max_length=120)
    decreto_adscripcion: str = Field(..., min_length=2, max_length=150)

    @field_validator("rif")
    @classmethod
    def validar_rif_institucion(cls, v: str) -> str:
        limpio = re.sub(r"\s+", "", (v or "").strip()).upper()
        if not RE_RIF_INSTITUCION.match(limpio):
            raise ValueError(
                "RIF institucional inválido. Debe cumplir el formato G-12345678-9 (ej. G-20001234-5)."
            )
        return limpio

    @field_validator("funcionario_enlace")
    @classmethod
    def validar_enlace(cls, v: str) -> str:
        return _validar_solo_letras(v, "funcionario de enlace")

    @field_validator("contrasena")
    @classmethod
    def validar_contrasena(cls, v: str) -> str:
        return _validar_contrasena_segura(v)


class PerfilUpdateRequest(BaseModel):
    nueva_contrasena: Optional[str] = Field(default=None, max_length=255)

    @field_validator("nueva_contrasena")
    @classmethod
    def validar_nueva_contrasena(cls, v: Optional[str]) -> Optional[str]:
        if v is None or v.strip() == "":
            return None
        return _validar_contrasena_segura(v)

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
    anios_trayectoria: Optional[int] = Field(default=None, ge=0, le=70)
    tarifa_horaria: Optional[Decimal] = Field(default=None, gt=0)
    zona_asignada: Optional[str] = Field(default=None, min_length=2, max_length=120)
    idiomas: Optional[List[str]] = None
    especialidades: Optional[List[str]] = None

    # Comercio
    razon_social: Optional[str] = Field(default=None, min_length=2, max_length=150)
    aforo: Optional[int] = Field(default=None, ge=1)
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

    @field_validator("nombre")
    @classmethod
    def validar_nombre_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras(v, "nombre") if v is not None else None

    @field_validator("apellido")
    @classmethod
    def validar_apellido_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras(v, "apellido") if v is not None else None

    @field_validator("segundo_nombre")
    @classmethod
    def validar_segundo_nombre_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras_opcional(v, "segundo nombre")

    @field_validator("segundo_apellido")
    @classmethod
    def validar_segundo_apellido_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras_opcional(v, "segundo apellido")

    @field_validator("telefono_emergencia")
    @classmethod
    def validar_telefono_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_telefono_emergencia(v) if v is not None else None

    @field_validator("cuenta_bancaria")
    @classmethod
    def validar_cuenta_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_cuenta_bancaria(v) if v is not None else None

    @field_validator("funcionario_enlace")
    @classmethod
    def validar_enlace_opt(cls, v: Optional[str]) -> Optional[str]:
        return _validar_solo_letras(v, "funcionario de enlace") if v is not None else None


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
    rutas_asignadas: List[str] = Field(default_factory=list)
    costo_estimado: Optional[float] = None


class GuiasDirectorioResponse(BaseModel):
    items: List[GuiaDirectorioItem]
    total: int
    page: int
    page_size: int

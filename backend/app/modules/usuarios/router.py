from decimal import Decimal
from typing import Dict, Optional

from fastapi import APIRouter, Depends, Query, status

from app.core.database import get_db
from app.core.security import get_current_user, require_roles
from app.modules.usuarios import service
from app.modules.usuarios.schemas import (
    ComercioRegistroRequest,
    GuiaRegistroRequest,
    GuiasDirectorioResponse,
    InstitucionRegistroRequest,
    LoginRequest,
    PerfilUpdateRequest,
    PerfilUsuarioResponse,
    RegistroResponse,
    TokenResponse,
    VisitanteRegistroRequest,
)

router = APIRouter(prefix="/api/auth", tags=["Autenticacion y Usuarios"])
usuarios_router = APIRouter(prefix="/api/usuarios", tags=["Directorio de Usuarios"])


@router.get("/zonas")
def listar_zonas(conn=Depends(get_db)):
    return {"zonas": service.obtener_zonas_validas(conn)}


@router.post(
    "/register/visitante",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_visitante(
    payload: VisitanteRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_visitante(conn, payload)


@router.post(
    "/register/guia",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_guia(
    payload: GuiaRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_guia(conn, payload)


@router.post(
    "/register/comercio",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_comercio(
    payload: ComercioRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_comercio(conn, payload)


@router.post(
    "/register/institucion",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_institucion(
    payload: InstitucionRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_institucion(conn, payload)


@router.post("/login", response_model=TokenResponse)
def login(
    payload: LoginRequest,
    conn=Depends(get_db),
):
    return service.autenticar_usuario(conn, payload)


@router.get("/me", response_model=PerfilUsuarioResponse)
def me(
    current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    return service.obtener_perfil_completo(
        conn,
        id_usuario=current_user["id_usuario"],
        rol=current_user["rol"],
    )


@router.put("/me", response_model=PerfilUsuarioResponse)
def update_me(
    payload: PerfilUpdateRequest,
    current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    return service.actualizar_perfil(
        conn,
        id_usuario=current_user["id_usuario"],
        rol=current_user["rol"],
        data=payload,
    )


@router.get("/me/insignias")
def obtener_mis_insignias(
    current_user: Dict[str, str] = Depends(require_roles(["visitante"])),
    conn=Depends(get_db),
):
    return service.obtener_insignias_visitante(
        conn,
        id_usuario=current_user["id_usuario"],
    )


@usuarios_router.get("/catalogos")
def catalogos(
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    return service.obtener_catalogos(conn)


@usuarios_router.get("/guias", response_model=GuiasDirectorioResponse)
def listar_guias(
    search: Optional[str] = Query(default=None),
    municipio: Optional[str] = Query(default=None),
    zona: Optional[str] = Query(default=None),
    idioma: Optional[str] = Query(default=None),
    especialidad: Optional[str] = Query(default=None),
    horas: Optional[Decimal] = Query(default=None, gt=0),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=50),
    sort_by: str = Query(default="nombre"),
    sort_dir: str = Query(default="asc"),
    _current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    return service.listar_guias_directorio(
        conn,
        search=search,
        municipio=municipio,
        zona=zona,
        idioma=idioma,
        especialidad=especialidad,
        horas=horas,
        page=page,
        page_size=page_size,
        sort_by=sort_by,
        sort_dir=sort_dir,
    )
